
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/cart_service.dart';
import '../theme/app_theme.dart';
import '../utils/currency_formatter.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _noteController = TextEditingController();

  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _saveAddress = true;

  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadCustomerData();
  }

  Future<void> _loadCustomerData() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        if (mounted) {
          setState(() {
            _errorMessage = 'Silakan login terlebih dahulu.';
            _isLoading = false;
          });
        }
        return;
      }

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final data = doc.data() ?? {};

      _nameController.text =
          data['name']?.toString() ?? user.displayName ?? '';

      _phoneController.text = data['phone']?.toString() ?? '';
      _addressController.text = data['address']?.toString() ?? '';
    } catch (e) {
      _errorMessage = 'Gagal memuat profil pelanggan.';
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _submitCheckout() async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;
    final cart = CartService.instance;

    if (user == null) {
      _showMessage('Silakan login terlebih dahulu.');
      return;
    }

    if (cart.isEmpty) {
      _showMessage('Keranjang kamu masih kosong.');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final db = FirebaseFirestore.instance;

      final orderRef = db.collection('orders').doc();

      await db.runTransaction((transaction) async {
        final productRefs = cart.items.map((item) {
          final documentId =
              item.product.documentId ?? 'legacy_${item.product.id}';

          return db.collection('products').doc(documentId);
        }).toList();

        final productSnapshots = <DocumentSnapshot<Map<String, dynamic>>>[];

        // Baca seluruh produk terlebih dahulu sebelum menulis pesanan.
        for (final ref in productRefs) {
          productSnapshots.add(await transaction.get(ref));
        }

        int subtotal = 0;
        final orderItems = <Map<String, dynamic>>[];

        for (var i = 0; i < cart.items.length; i++) {
          final item = cart.items[i];
          final snapshot = productSnapshots[i];

          if (!snapshot.exists) {
            throw Exception(
              'Produk ${item.product.name} tidak ditemukan.',
            );
          }

          final productData = snapshot.data()!;
          final isActive = productData['isActive'] as bool? ?? true;
          final stock = (productData['stock'] as num?)?.toInt() ?? 0;
          final currentPrice =
              (productData['price'] as num?)?.toInt() ?? 0;

          if (!isActive) {
            throw Exception(
              'Produk ${item.product.name} sudah tidak tersedia.',
            );
          }

          if (stock < item.quantity) {
            throw Exception(
              'Stok ${item.product.name} tidak mencukupi. '
              'Stok tersedia: $stock.',
            );
          }

          if (currentPrice <= 0) {
            throw Exception('Harga produk tidak valid.');
          }

          final itemTotal = currentPrice * item.quantity;
          subtotal += itemTotal;

          orderItems.add({
            'productId': snapshot.id,
            'name': productData['name']?.toString() ?? item.product.name,
            'image': productData['image']?.toString() ?? '',
            'category': productData['category']?.toString() ?? '',
            'price': currentPrice,
            'quantity': item.quantity,
            'subtotal': itemTotal,
          });
        }

        transaction.set(orderRef, {
          'userId': user.uid,
          'orderNumber': orderRef.id,
          'customerName': _nameController.text.trim(),
          'customerEmail': user.email ?? '',
          'phone': _phoneController.text.trim(),
          'address': _addressController.text.trim(),
          'note': _noteController.text.trim(),
          'items': orderItems,
          'subtotal': subtotal,
          'shippingCost': 0,
          'total': subtotal,
          'orderStatus': 'pending',
          'paymentStatus': 'pending',
          'paymentMethod': null,
          'paymentGateway': null,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      if (_saveAddress) {
        await db.collection('users').doc(user.uid).update({
          'name': _nameController.text.trim(),
          'phone': _phoneController.text.trim(),
          'address': _addressController.text.trim(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      cart.clear();

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => _OrderCreatedScreen(
            orderId: orderRef.id,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        _showMessage(
          e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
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

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cart = CartService.instance;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Checkout',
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
                    child: Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.text),
                    ),
                  ),
                )
              : AnimatedBuilder(
                  animation: cart,
                  builder: (context, _) {
                    if (cart.isEmpty) {
                      return const Center(
                        child: Text('Keranjang kamu masih kosong.'),
                      );
                    }

                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: 760,
                        ),
                        child: Column(
                          children: [
                            Expanded(
                              child: Form(
                                key: _formKey,
                                child: ListView(
                                  padding: const EdgeInsets.all(20),
                                  children: [
                                    _sectionTitle(
                                      'Informasi Penerima',
                                      'Pastikan data pengiriman sudah benar.',
                                    ),
                                    const SizedBox(height: 18),
                                    _inputField(
                                      controller: _nameController,
                                      label: 'Nama Penerima',
                                      hint: 'Masukkan nama lengkap',
                                      icon: Icons.person_outline_rounded,
                                      validator: (value) {
                                        if (value == null ||
                                            value.trim().isEmpty) {
                                          return 'Nama penerima wajib diisi.';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 15),
                                    _inputField(
                                      controller: _phoneController,
                                      label: 'Nomor Telepon',
                                      hint: 'Contoh: 081234567890',
                                      icon: Icons.phone_outlined,
                                      keyboardType: TextInputType.phone,
                                      validator: (value) {
                                        final phone = value?.trim() ?? '';
                                        if (phone.length < 9 ||
                                            phone.length > 15) {
                                          return 'Masukkan nomor telepon yang valid.';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 15),
                                    _inputField(
                                      controller: _addressController,
                                      label: 'Alamat Lengkap',
                                      hint: 'Jalan, nomor rumah, kecamatan, kota...',
                                      icon: Icons.location_on_outlined,
                                      maxLines: 3,
                                      validator: (value) {
                                        if (value == null ||
                                            value.trim().length < 10) {
                                          return 'Masukkan alamat lengkap.';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 15),
                                    _inputField(
                                      controller: _noteController,
                                      label: 'Catatan Pesanan',
                                      hint: 'Catatan tambahan (opsional)',
                                      icon: Icons.edit_note_rounded,
                                      maxLines: 2,
                                    ),
                                    const SizedBox(height: 12),
                                    CheckboxListTile(
                                      value: _saveAddress,
                                      onChanged: (value) {
                                        setState(() {
                                          _saveAddress = value ?? false;
                                        });
                                      },
                                      activeColor: AppColors.pinkDark,
                                      contentPadding: EdgeInsets.zero,
                                      title: const Text(
                                        'Simpan data untuk pembelian berikutnya',
                                        style: TextStyle(
                                          color: AppColors.text,
                                          fontSize: 12,
                                        ),
                                      ),
                                      controlAffinity:
                                          ListTileControlAffinity.leading,
                                    ),
                                    const SizedBox(height: 25),
                                    _sectionTitle(
                                      'Ringkasan Pesanan',
                                      '${cart.itemCount} item dalam keranjang',
                                    ),
                                    const SizedBox(height: 14),
                                    ...cart.items.map((item) {
                                      return Container(
                                        margin:
                                            const EdgeInsets.only(bottom: 10),
                                        padding: const EdgeInsets.all(13),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          border: Border.all(
                                            color: AppColors.divider,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    item.product.name,
                                                    style: const TextStyle(
                                                      color: AppColors.text,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontSize: 13,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 5),
                                                  Text(
                                                    '${item.quantity} × ${formatRupiah(item.product.price)}',
                                                    style: const TextStyle(
                                                      color: AppColors.muted,
                                                      fontSize: 11,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Text(
                                              formatRupiah(
                                                item.product.price *
                                                    item.quantity,
                                              ),
                                              style: const TextStyle(
                                                color: AppColors.pinkDark,
                                                fontWeight: FontWeight.w800,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                  ],
                                ),
                              ),
                            ),
                            _checkoutBottom(cart),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }

  Widget _checkoutBottom(CartService cart) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.text.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Total Pembayaran',
                    style: TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  formatRupiah(cart.totalPrice),
                  style: const TextStyle(
                    color: AppColors.pinkDark,
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: _isSubmitting ? null : _submitCheckout,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.pinkDark,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Buat Pesanan',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.text,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          validator: validator,
          style: const TextStyle(
            color: AppColors.text,
            fontSize: 13,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              color: AppColors.textLight,
              fontSize: 12,
            ),
            prefixIcon: Icon(
              icon,
              color: AppColors.roseGold,
              size: 20,
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 15,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(color: AppColors.divider),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(color: AppColors.divider),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(
                color: AppColors.pinkDark,
                width: 1.3,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _OrderCreatedScreen extends StatelessWidget {
  final String orderId;

  const _OrderCreatedScreen({
    required this.orderId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  color: AppColors.pinkLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 58,
                  color: AppColors.pinkDark,
                ),
              ),
              const SizedBox(height: 25),
              const Text(
                'Pesanan Berhasil Dibuat!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Pesananmu sudah tercatat. '
                'Status pembayaran masih menunggu proses pembayaran.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.muted,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 18),
              SelectableText(
                'Nomor pesanan: $orderId',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.pinkDark,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(context).popUntil(
                      (route) => route.isFirst,
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.pinkDark,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: const Text('Kembali ke Flo Bucket'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
