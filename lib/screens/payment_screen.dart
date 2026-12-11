
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../services/cart_service.dart';
import '../theme/app_theme.dart';
import '../utils/currency_formatter.dart';

class PaymentScreen extends StatefulWidget {
  final String orderId;

  const PaymentScreen({
    super.key,
    required this.orderId,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  static const String _workerUrl =
      'https://flo-bucket-payment.m-fazli-anan.workers.dev';

  bool _isLoading = true;
  bool _isCreatingPayment = false;

  String? _errorMessage;
  String? _selectedMethod;

  int _subtotal = 0;
  int _shippingCost = 0;
  int _total = 0;

  Map<String, dynamic>? _orderData;

  List<Map<String, dynamic>> _paymentMethods = [];

  final Set<String> _collapsedPaymentGroups = {};

  Map<String, dynamic>? _paymentResult;

  @override
  void initState() {
    super.initState();
    _loadOrderAndPaymentMethods();
  }

  Future<String> _getFirebaseToken() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    await user.reload();

    final refreshedUser = FirebaseAuth.instance.currentUser;

    if (refreshedUser == null) {
      throw Exception('Sesi login tidak ditemukan.');
    }

    if (!refreshedUser.emailVerified) {
      throw Exception(
        'Email kamu belum diverifikasi. Verifikasi email terlebih dahulu.',
      );
    }

    final token = await refreshedUser.getIdToken(true);

    if (token == null || token.isEmpty) {
      throw Exception('Gagal memperoleh token autentikasi.');
    }

    return token;
  }

  Future<void> _loadOrderAndPaymentMethods() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Silakan login terlebih dahulu.');
      }

      final snapshot = await FirebaseFirestore.instance
          .collection('orders')
          .doc(widget.orderId)
          .get();

      if (!snapshot.exists) {
        throw Exception('Pesanan tidak ditemukan.');
      }

      final data = snapshot.data()!;

      if (data['userId'] != user.uid) {
        throw Exception('Kamu tidak memiliki akses ke pesanan ini.');
      }

      final subtotal = (data['subtotal'] as num?)?.toInt() ?? 0;
      final shippingCost =
          (data['shippingCost'] as num?)?.toInt() ?? 0;
      final total = (data['total'] as num?)?.toInt() ?? 0;

      if (total < 10000) {
        throw Exception(
          'Minimal transaksi Duitku adalah Rp10.000.',
        );
      }

      if (total != subtotal + shippingCost) {
        throw Exception(
          'Total pesanan tidak sesuai. Silakan periksa kembali pesanan.',
        );
      }

      _orderData = data;
      _subtotal = subtotal;
      _shippingCost = shippingCost;
      _total = total;

      final paymentStatus =
          (data['paymentStatus'] ?? 'pending').toString().toLowerCase();
      final orderStatus =
          (data['orderStatus'] ?? '').toString().toLowerCase();

      // Pesanan yang sudah dibayar atau dibatalkan tidak boleh membuat
      // transaksi baru. Tetap tampilkan halaman agar statusnya terbaca.
      if (paymentStatus == 'paid' ||
          paymentStatus == 'cancelled' ||
          orderStatus == 'cancelled' ||
          paymentStatus == 'paid_after_cancellation' ||
          paymentStatus == 'payment_review' ||
          (orderStatus == 'processing' && paymentStatus != 'paid')) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _errorMessage = null;
        });
        return;
      }

      // Pulihkan instruksi transaksi yang sudah dibuat sebelumnya.
      // Jadi pelanggan yang kembali dari halaman Duitku tidak perlu
      // memilih metode pembayaran dan membuat transaksi dari awal.
      final savedMethod = data['paymentMethod']?.toString();
      final savedReference = data['duitkuReference']?.toString();
      final hasSavedInstruction =
          data['paymentGateway']?.toString().toLowerCase() == 'duitku' &&
          savedReference != null &&
          savedReference.isNotEmpty &&
          (data['paymentUrl'] != null ||
              data['qrString'] != null ||
              data['vaNumber'] != null ||
              data['paymentCode'] != null ||
              data['appUrl'] != null);

      if (paymentStatus == 'pending' && hasSavedInstruction) {
        if (!mounted) return;
        setState(() {
          _selectedMethod = savedMethod;
          _paymentResult = {
            'success': true,
            'reused': true,
            'orderId': widget.orderId,
            'reference': savedReference,
            'paymentUrl': data['paymentUrl'],
            'qrString': data['qrString'],
            'vaNumber': data['vaNumber'],
            'appUrl': data['appUrl'],
            'paymentCode': data['paymentCode'],
            'paymentAmount': total,
            'paymentMethod': savedMethod,
          };
          _isLoading = false;
          _errorMessage = null;
        });
        return;
      }

      await _fetchPaymentMethods();
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _fetchPaymentMethods() async {
    try {
      final token = await _getFirebaseToken();

      final uri = Uri.parse(
        '$_workerUrl/payment-methods',
      ).replace(
        queryParameters: {
          'amount': _total.toString(),
        },
      );

      final response = await http.get(
        uri,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 30));

      final result = jsonDecode(response.body);

      if (response.statusCode != 200 ||
          result['success'] != true) {
        throw Exception(
          result['message'] ??
              'Gagal mengambil metode pembayaran.',
        );
      }

      final methods = (result['paymentMethods'] as List? ?? [])
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      if (methods.isEmpty) {
        throw Exception(
          'Belum ada metode pembayaran Duitku yang tersedia.',
        );
      }

      if (!mounted) return;

      final savedMethod = _orderData?['paymentMethod']?.toString();
      final savedMethodStillAvailable = savedMethod != null &&
          methods.any(
            (method) => method['paymentMethod']?.toString() == savedMethod,
          );

      setState(() {
        _paymentMethods = methods;
        _selectedMethod = savedMethodStillAvailable
            ? savedMethod
            : methods.first['paymentMethod']?.toString();
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage =
            e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _createPayment() async {
    if (_isCreatingPayment) return;

    final currentStatus =
        (_orderData?['paymentStatus'] ?? 'pending').toString().toLowerCase();
    final currentOrderStatus =
        (_orderData?['orderStatus'] ?? '').toString().toLowerCase();
    if (currentStatus == 'paid' ||
        currentStatus == 'cancelled' ||
        currentStatus == 'paid_after_cancellation' ||
        currentStatus == 'payment_review' ||
        currentOrderStatus == 'cancelled' ||
        (currentOrderStatus == 'processing' && currentStatus != 'paid')) {
      _showMessage('Pesanan ini tidak dapat dibayar kembali.');
      return;
    }

    final selectedMethod = _selectedMethod;

    if (selectedMethod == null || selectedMethod.isEmpty) {
      _showMessage('Pilih metode pembayaran terlebih dahulu.');
      return;
    }

    setState(() => _isCreatingPayment = true);

    try {
      final token = await _getFirebaseToken();

      final response = await http.post(
        Uri.parse('$_workerUrl/create-payment'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'orderId': widget.orderId,
          'paymentMethod': selectedMethod,
        }),
      ).timeout(const Duration(seconds: 45));

      final result = jsonDecode(response.body);

      if (response.statusCode != 200 ||
          result['success'] != true) {
        throw Exception(
          result['message'] ??
              'Gagal membuat transaksi pembayaran.',
        );
      }

      if (!mounted) return;

      setState(() {
        _paymentResult = Map<String, dynamic>.from(result);
      });

      // Keranjang baru dikosongkan setelah transaksi
      // berhasil dibuat oleh Duitku.
      CartService.instance.clear();

      _showMessage('Transaksi pembayaran berhasil dibuat.');
    } catch (e) {
      if (mounted) {
        _showMessage(
          e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCreatingPayment = false);
      }
    }
  }

  Future<void> _openPaymentUrl() async {
    final url = (_paymentResult?['paymentUrl'] ??
            _paymentResult?['appUrl'])
        ?.toString();

    if (url == null || url.isEmpty) {
      _showMessage(
        'Tautan pembayaran tidak tersedia. Periksa instruksi pembayaran.',
      );
      return;
    }

    final uri = Uri.tryParse(url);

    if (uri == null ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      _showMessage('Tautan pembayaran tidak valid.');
      return;
    }

    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened && mounted) {
        _showMessage('Tidak dapat membuka halaman pembayaran.');
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Gagal membuka halaman pembayaran.');
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.text,
        ),
      );
  }

  Widget _summaryRow(
    String label,
    String value, {
    bool bold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: bold ? AppColors.text : AppColors.muted,
                fontSize: 12,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: bold ? AppColors.pinkDark : AppColors.text,
              fontSize: bold ? 16 : 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _orderSummary() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          _summaryRow('Subtotal Produk', formatRupiah(_subtotal)),
          _summaryRow(
            'Biaya Pengiriman',
            _shippingCost == 0
                ? 'Gratis'
                : formatRupiah(_shippingCost),
          ),
          const Divider(
            height: 20,
            color: AppColors.divider,
          ),
          _summaryRow(
            'Total Pembayaran',
            formatRupiah(_total),
            bold: true,
          ),
        ],
      ),
    );
  }

  // Mengelompokkan metode berdasarkan nama/keterangan yang dikirim Duitku.
  // Daftar metode tetap dinamis; tidak ada kanal pembayaran yang dipaksakan.
  String _paymentCategory(Map<String, dynamic> method) {
    final name =
        (method['paymentName'] ?? '').toString().toLowerCase();
    final code =
        (method['paymentMethod'] ?? '').toString().toLowerCase();
    final value = '$name $code';

    if (value.contains('qris') || value.contains('qr')) {
      return 'QRIS';
    }

    if (value.contains('alfamart') ||
        value.contains('indomaret') ||
        value.contains('retail') ||
        value.contains('gerai')) {
      return 'Gerai Retail';
    }

    if (value.contains('dana') ||
        value.contains('ovo') ||
        value.contains('shopeepay') ||
        value.contains('shopee pay') ||
        value.contains('gopay') ||
        value.contains('linkaja') ||
        value.contains('link aja') ||
        value.contains('ewallet') ||
        value.contains('e-wallet') ||
        value.contains('wallet')) {
      return 'E-Wallet';
    }

    if (value.contains('bank') ||
        value.contains('virtual account') ||
        value.contains('va ') ||
        value.contains('bca') ||
        value.contains('bni') ||
        value.contains('bri') ||
        value.contains('mandiri') ||
        value.contains('permata') ||
        value.contains('cimb') ||
        value.contains('danamon') ||
        value.contains('maybank') ||
        value.contains('bsi') ||
        value.contains('btn') ||
        value.contains('atm')) {
      return 'Transfer Bank';
    }

    return 'Metode Lainnya';
  }

  Map<String, List<Map<String, dynamic>>> _groupPaymentMethods() {
    const order = [
      'E-Wallet',
      'Transfer Bank',
      'Gerai Retail',
      'QRIS',
      'Metode Lainnya',
    ];

    final grouped = <String, List<Map<String, dynamic>>>{};

    for (final method in _paymentMethods) {
      final category = _paymentCategory(method);
      grouped.putIfAbsent(category, () => []).add(method);
    }

    return {
      for (final category in order)
        if (grouped.containsKey(category)) category: grouped[category]!,
    };
  }

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'E-Wallet':
        return Icons.account_balance_wallet_rounded;
      case 'Transfer Bank':
        return Icons.account_balance_rounded;
      case 'Gerai Retail':
        return Icons.storefront_rounded;
      case 'QRIS':
        return Icons.qr_code_2_rounded;
      default:
        return Icons.payments_rounded;
    }
  }

  String _categoryDescription(String category) {
    switch (category) {
      case 'E-Wallet':
        return 'Bayar praktis melalui dompet digital';
      case 'Transfer Bank':
        return 'Transfer melalui rekening atau virtual account';
      case 'Gerai Retail':
        return 'Bayar melalui kasir gerai retail';
      case 'QRIS':
        return 'Pindai kode QR melalui aplikasi pembayaran';
      default:
        return 'Pilihan pembayaran lainnya yang tersedia';
    }
  }

  Widget _paymentGroupSection(
    String category,
    List<Map<String, dynamic>> methods,
  ) {
    final expanded = !_collapsedPaymentGroups.contains(category);

    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.divider),
        boxShadow: [
          BoxShadow(
            color: AppColors.roseGold.withValues(alpha: 0.045),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        children: [
          Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                setState(() {
                  if (expanded) {
                    _collapsedPaymentGroups.add(category);
                  } else {
                    _collapsedPaymentGroups.remove(category);
                  }
                });
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.88, end: 1),
                      duration: const Duration(milliseconds: 550),
                      curve: Curves.easeOutBack,
                      builder: (context, scale, child) {
                        return Transform.scale(
                          scale: scale,
                          child: child,
                        );
                      },
                      child: Container(
                        width: 43,
                        height: 43,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.pinkLight,
                              AppColors.roseGold.withValues(alpha: 0.13),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          _categoryIcon(category),
                          color: AppColors.pinkDark,
                          size: 21,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            category,
                            style: const TextStyle(
                              color: AppColors.text,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              letterSpacing: 0.1,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _categoryDescription(category),
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 10,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${methods.length}',
                        style: const TextStyle(
                          color: AppColors.pinkDark,
                          fontWeight: FontWeight.w800,
                          fontSize: 10,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedRotation(
                      turns: expanded ? 0 : -0.25,
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeInOut,
                      child: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: AppColors.muted,
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeInOutCubic,
            alignment: Alignment.topCenter,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    child: Column(
                      children: [
                        Container(
                          height: 1,
                          color: AppColors.divider.withValues(alpha: 0.8),
                        ),
                        const SizedBox(height: 10),
                        ...methods.asMap().entries.map((entry) {
                          return _paymentMethodCard(
                            entry.value,
                            index: entry.key,
                          );
                        }),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  Widget _paymentMethodCard(
    Map<String, dynamic> method, {
    int index = 0,
  }) {
    final code = method['paymentMethod']?.toString() ?? '';
    final name = method['paymentName']?.toString() ?? code;
    final image = method['paymentImage']?.toString() ?? '';
    final fee = (method['totalFee'] as num?)?.toInt() ?? 0;
    final selected = _selectedMethod == code;
    final disabled = _paymentResult != null || _isCreatingPayment;

    return TweenAnimationBuilder<double>(
      key: ValueKey('payment-$code'),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(
        milliseconds: 360 + (index * 65).clamp(0, 260).toInt(),
      ),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 12 * (1 - value)),
            child: child,
          ),
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.only(top: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.pinkLight : AppColors.background,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: selected ? AppColors.pinkDark : AppColors.divider,
            width: selected ? 1.5 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.pinkDark.withValues(alpha: 0.09),
                    blurRadius: 13,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(15),
          child: InkWell(
            onTap: disabled
                ? null
                : () => setState(() => _selectedMethod = code),
            borderRadius: BorderRadius.circular(15),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: 57,
                    height: 45,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: selected
                            ? AppColors.pinkDark.withValues(alpha: 0.18)
                            : AppColors.divider,
                      ),
                    ),
                    child: image.isNotEmpty
                        ? Image.network(
                            image,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => Icon(
                              _categoryIcon(_paymentCategory(method)),
                              color: AppColors.roseGold,
                              size: 22,
                            ),
                          )
                        : Icon(
                            _categoryIcon(_paymentCategory(method)),
                            color: AppColors.roseGold,
                            size: 22,
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          fee > 0
                              ? 'Biaya layanan ${formatRupiah(fee)}'
                              : 'Tanpa biaya tambahan',
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder: (child, animation) {
                      return ScaleTransition(
                        scale: CurvedAnimation(
                          parent: animation,
                          curve: Curves.easeOutBack,
                        ),
                        child: child,
                      );
                    },
                    child: Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      key: ValueKey(selected),
                      color: selected
                          ? AppColors.pinkDark
                          : AppColors.textLight,
                      size: 22,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _paymentInstructions() {
    final result = _paymentResult!;

    final paymentUrl =
        (result['paymentUrl'] ?? result['appUrl'])?.toString();
    final vaNumber = result['vaNumber']?.toString();
    final qrString = result['qrString']?.toString();
    final paymentCode = result['paymentCode']?.toString();
    final reference = result['reference']?.toString();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.check_circle_rounded,
                color: AppColors.green,
              ),
              SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Transaksi Berhasil Dibuat',
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Selesaikan pembayaran melalui instruksi dari Duitku.',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 11,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          if (result['paymentMethod'] != null &&
              result['paymentMethod'].toString().isNotEmpty)
            _instructionValue(
              'Metode Pembayaran',
              result['paymentMethod'].toString(),
            ),
          if (vaNumber != null && vaNumber.isNotEmpty)
            _instructionValue('Nomor Virtual Account', vaNumber),
          if (paymentCode != null && paymentCode.isNotEmpty)
            _instructionValue('Kode Pembayaran', paymentCode),
          if (qrString != null && qrString.isNotEmpty)
            _instructionValue('Kode QR', qrString),
          if (reference != null && reference.isNotEmpty)
            _instructionValue('Referensi Transaksi', reference),
          if (paymentUrl != null && paymentUrl.isNotEmpty) ...[
            const SizedBox(height: 15),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: _openPaymentUrl,
                icon: const Icon(Icons.open_in_new_rounded),
                label: const Text('Buka Halaman Pembayaran'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.pinkDark,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Text(
            'Status pembayaran akan diperbarui setelah Duitku '
            'mengirimkan konfirmasi ke server Flo Bucket.',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 10,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _instructionValue(String label, String value) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 6),
          SelectableText(
            value,
            style: const TextStyle(
              color: AppColors.text,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _paymentStatus() {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .doc(widget.orderId)
          .snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data();
        if (data == null) return const SizedBox.shrink();

        final status =
            (data['paymentStatus'] ?? 'pending').toString().toLowerCase();
        final orderStatus =
            (data['orderStatus'] ?? '').toString().toLowerCase();

        String? message;
        Color color = AppColors.muted;
        IconData icon = Icons.info_outline_rounded;
        Color background = AppColors.background;

        if (status == 'paid') {
          message = 'Pembayaran berhasil dikonfirmasi. Pesanan kamu sedang diproses.';
          color = AppColors.green;
          icon = Icons.verified_rounded;
          background = AppColors.green.withValues(alpha: 0.10);
        } else if (status == 'cancelled' || orderStatus == 'cancelled') {
          message = 'Pesanan ini telah dibatalkan. Instruksi pembayaran tidak berlaku untuk pesanan ini.';
          color = AppColors.error;
          icon = Icons.cancel_outlined;
          background = AppColors.error.withValues(alpha: 0.08);
        } else if (status == 'paid_after_cancellation' ||
            status == 'payment_review') {
          message = 'Pembayaran terdeteksi setelah pesanan dibatalkan dan sedang menunggu pemeriksaan admin. Jangan melakukan pembayaran ulang.';
          color = AppColors.error;
          icon = Icons.warning_amber_rounded;
          background = AppColors.error.withValues(alpha: 0.08);
        } else if (orderStatus == 'processing' && status != 'paid') {
          message = 'Pesanan sedang diproses dan tidak dapat dibayar ulang. Hubungi admin jika status ini tidak sesuai.';
          color = AppColors.pinkDark;
          icon = Icons.local_florist_rounded;
          background = AppColors.pinkLight;
        } else if (status == 'failed') {
          message = 'Pembayaran sebelumnya gagal. Kamu dapat mencoba membuat transaksi baru.';
          color = AppColors.error;
          icon = Icons.error_outline_rounded;
          background = AppColors.error.withValues(alpha: 0.08);
        } else if (status == 'expired') {
          message = 'Batas waktu pembayaran telah berakhir. Silakan buat transaksi pembayaran baru.';
          color = AppColors.error;
          icon = Icons.timer_off_outlined;
          background = AppColors.error.withValues(alpha: 0.08);
        }

        if (message == null) return const SizedBox.shrink();

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 14),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 21),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Pembayaran',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: AppColors.pinkDark,
              ),
            )
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: AppColors.error,
                          size: 42,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.text,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 18),
                        OutlinedButton.icon(
                          onPressed: () {
                            setState(() {
                              _isLoading = true;
                              _errorMessage = null;
                            });
                            _loadOrderAndPaymentMethods();
                          },
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.pinkLight,
                            borderRadius: BorderRadius.circular(17),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.lock_outline_rounded,
                                color: AppColors.pinkDark,
                                size: 25,
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Pembayaran Aman',
                                      style: TextStyle(
                                        color: AppColors.text,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Pilih metode pembayaran yang tersedia '
                                      'melalui Duitku.',
                                      style: TextStyle(
                                        color: AppColors.muted,
                                        fontSize: 11,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        const Text(
                          'Ringkasan Pembayaran',
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _orderSummary(),
                        const SizedBox(height: 24),
                        if (_paymentResult == null &&
                            !['paid', 'cancelled', 'paid_after_cancellation', 'payment_review']
                                .contains((_orderData?['paymentStatus'] ?? 'pending')
                                    .toString().toLowerCase()) &&
                            !['cancelled', 'processing'].contains(
                              (_orderData?['orderStatus'] ?? '')
                                  .toString()
                                  .toLowerCase(),
                            )) ...[
                          const Text(
                            'Pilih Metode Pembayaran',
                            style: TextStyle(
                              color: AppColors.text,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ..._groupPaymentMethods().entries.map(
                            (entry) => _paymentGroupSection(
                              entry.key,
                              entry.value,
                            ),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: FilledButton(
                              onPressed: _isCreatingPayment
                                  ? null
                                  : _createPayment,
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.pinkDark,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                              child: _isCreatingPayment
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      ((_orderData?['paymentStatus'] ?? '')
                                                  .toString()
                                                  .toLowerCase() ==
                                              'failed' ||
                                          (_orderData?['paymentStatus'] ?? '')
                                                  .toString()
                                                  .toLowerCase() ==
                                              'expired')
                                          ? 'Coba Pembayaran Kembali'
                                          : 'Lanjutkan Pembayaran',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                            ),
                          ),
                        ] else
                          _paymentInstructions(),
                        _paymentStatus(),
                        const SizedBox(height: 25),
                        Center(
                          child: Text(
                            'Nomor Pesanan: ${widget.orderId}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}
