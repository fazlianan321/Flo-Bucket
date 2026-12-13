
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'payment_screen.dart';
import '../services/cart_service.dart';
import '../services/route_distance_service.dart';
import '../theme/app_theme.dart';
import '../utils/currency_formatter.dart';
import '../widgets/flo_map_picker.dart';

class CheckoutScreen extends StatefulWidget {
  final Map<String, dynamic>? customBouquet;

  const CheckoutScreen({
    super.key,
    this.customBouquet,
  });

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  static const String _storeAddress =
      'Jl. Turi Raya, Tj. Senang, Kec. Tj. Senang, '
      'Kota Bandar Lampung, Lampung 35135';

  static const double _storeLatitude = -5.357096727039932;
  static const double _storeLongitude = 105.2775650812426;

  static const int _baseFare = 5000;
  static const int _farePerKm = 2000;

  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _noteController = TextEditingController();

  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _saveAddress = true;

  String _deliveryMethod = 'delivery';
  String _addressType = 'Rumah';

  String? _errorMessage;

  double? _selectedLatitude;
  double? _selectedLongitude;

  double? _shippingDistanceKm;
  int _shippingCost = 0;

  bool _isCalculatingShipping = false;
  String? _shippingError;

  int _shippingRequestId = 0;

  bool get _isPickup => _deliveryMethod == 'pickup';
  bool get _hasCustomBouquet => widget.customBouquet != null;

int get _customBouquetPrice =>
    (widget.customBouquet?['price'] as num?)?.toInt() ?? 0;

int get _currentSubtotal =>
    CartService.instance.totalPrice + _customBouquetPrice;

bool get _hasItems =>
    !CartService.instance.isEmpty || _hasCustomBouquet;

int get _currentItemCount =>
    CartService.instance.itemCount + (_hasCustomBouquet ? 1 : 0);
  int get _currentShippingCost =>
      _isPickup ? 0 : _shippingCost;

  int get _currentTotal =>
    _currentSubtotal + _currentShippingCost;

  @override
  void initState() {
    super.initState();
    _loadCustomerData();
  }

  // ============================================================
  // LOAD CUSTOMER DATA
  // ============================================================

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

      _addressType = data['addressType']?.toString() ?? 'Rumah';

      final latitude = data['latitude'];
      final longitude = data['longitude'];

      if (latitude is num && longitude is num) {
        _selectedLatitude = latitude.toDouble();
        _selectedLongitude = longitude.toDouble();
      }
    } catch (e) {
      _errorMessage = 'Gagal memuat profil pelanggan.';
    }

    if (!mounted) return;

    setState(() => _isLoading = false);

    if (!_isPickup &&
        _selectedLatitude != null &&
        _selectedLongitude != null) {
      _calculateShippingQuote(
        latitude: _selectedLatitude!,
        longitude: _selectedLongitude!,
      );
    }
  }

  // ============================================================
  // MAP LOCATION CALLBACKS
  // ============================================================

  void _onMapLocationChanged(
    String address,
    double latitude,
    double longitude,
  ) {
    if (!mounted) return;

    setState(() {
      if (!_isPickup && address.trim().isNotEmpty) {
        _addressController.text = address;
      }

      _selectedLatitude = latitude;
      _selectedLongitude = longitude;
    });

    if (!_isPickup) {
      _calculateShippingQuote(
        latitude: latitude,
        longitude: longitude,
      );
    }
  }

  void _onMapLocationCleared() {
    if (!mounted) return;

    _shippingRequestId++;

    setState(() {
      _selectedLatitude = null;
      _selectedLongitude = null;

      _shippingDistanceKm = null;
      _shippingCost = 0;

      _isCalculatingShipping = false;
      _shippingError = null;

      if (!_isPickup) {
        _addressController.clear();
      }
    });
  }

  // ============================================================
  // AUTOMATIC SHIPPING CALCULATION
  // ============================================================

  Future<void> _calculateShippingQuote({
    required double latitude,
    required double longitude,
  }) async {
    if (_isPickup) return;

    final requestId = ++_shippingRequestId;

    setState(() {
      _isCalculatingShipping = true;
      _shippingError = null;
      _shippingDistanceKm = null;
      _shippingCost = 0;
    });

    try {
      final distance = await RouteDistanceService.calculateDistanceKm(
        originLatitude: _storeLatitude,
        originLongitude: _storeLongitude,
        destinationLatitude: latitude,
        destinationLongitude: longitude,
      );

      if (!mounted ||
          requestId != _shippingRequestId ||
          _isPickup) {
        return;
      }

      final cost =
          RouteDistanceService.calculateShippingCost(distance);

      setState(() {
        _shippingDistanceKm = distance;
        _shippingCost = cost;
        _shippingError = null;
        _isCalculatingShipping = false;
      });
    } catch (e) {
      if (!mounted || requestId != _shippingRequestId) return;

      setState(() {
        _shippingDistanceKm = null;
        _shippingCost = 0;
        _shippingError =
            'Jarak belum berhasil dihitung. '
            'Periksa koneksi atau pilih ulang lokasi.';
        _isCalculatingShipping = false;
      });
    }
  }

  // ============================================================
  // SUBMIT CHECKOUT
  // ============================================================

  
Future<void> _submitCheckout() async {
  if (_isSubmitting) return;

  if (!_formKey.currentState!.validate()) return;

  final user = FirebaseAuth.instance.currentUser;
  final cart = CartService.instance;

  if (user == null) {
    _showMessage('Silakan login terlebih dahulu.');
    return;
  }

  if (!user.emailVerified) {
    _showMessage(
      'Email belum diverifikasi. Silakan verifikasi email terlebih dahulu.',
    );
    return;
  }

  if (cart.isEmpty && !_hasCustomBouquet) {
  _showMessage('Keranjang kamu masih kosong.');
  return;
}

  if (!_isPickup &&
      _addressController.text.trim().length < 10) {
    _showMessage(
      'Pilih alamat dari pencarian atau tentukan lokasi pada peta.',
    );
    return;
  }

  if (_selectedLatitude == null ||
      _selectedLongitude == null) {
    _showMessage(
      'Tentukan lokasi pada peta terlebih dahulu.',
    );
    return;
  }

  if (!_isPickup && _isCalculatingShipping) {
    _showMessage('Sedang menghitung ongkir. Tunggu sebentar.');
    return;
  }

  if (!_isPickup && _shippingDistanceKm == null) {
    _showMessage(
      _shippingError ??
          'Ongkir belum berhasil dihitung. Silakan pilih ulang lokasi.',
    );
    return;
  }

  setState(() => _isSubmitting = true);

  try {
    final db = FirebaseFirestore.instance;
    final orderRef = db.collection('orders').doc();

    final customerName = _nameController.text.trim();
    final customerPhone = _phoneController.text.trim();

    final deliveryAddress =
        _isPickup ? _storeAddress : _addressController.text.trim();

    final deliveryMethod = _deliveryMethod;
    final shippingCost = _currentShippingCost;

    final distanceKm =
        _isPickup ? 0.0 : _shippingDistanceKm!;

    final latitude =
        _isPickup ? _storeLatitude : _selectedLatitude!;

    final longitude =
        _isPickup ? _storeLongitude : _selectedLongitude!;

    int savedSubtotal = 0;

    await db.runTransaction((transaction) async {
      final productRefs = cart.items.map((item) {
        final documentId =
            item.product.documentId ?? 'legacy_${item.product.id}';

        return db.collection('products').doc(documentId);
      }).toList();

      final productSnapshots =
          <DocumentSnapshot<Map<String, dynamic>>>[];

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

        final isActive =
            productData['isActive'] as bool? ?? true;

        final stock =
            (productData['stock'] as num?)?.toInt() ?? 0;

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
          'productId':
              (productData['id'] as num?)?.toInt() ??
                  item.product.id,
          'productDocumentId': snapshot.id,
          'name': productData['name']?.toString() ??
              item.product.name,
          'image': productData['image']?.toString() ?? '',
          'category': productData['category']?.toString() ?? '',
          'price': currentPrice,
          'quantity': item.quantity,
          'subtotal': itemTotal,
        });
      }

      // ============================================================
// TAMBAHKAN CUSTOM BOUQUET JIKA ADA
// ============================================================

if (_hasCustomBouquet) {
  final custom = widget.customBouquet!;

  final customPrice =
      (custom['price'] as num?)?.toInt() ?? 0;

  if (customPrice <= 0) {
    throw Exception('Harga custom bouquet tidak valid.');
  }

  subtotal += customPrice;

  orderItems.add({
    'productId': null,
    'productDocumentId': null,
    'name': custom['name'] ?? 'Custom Bouquet',
    'image': '',
    'category': 'Custom Bouquet',
    'price': customPrice,
    'quantity': 1,
    'subtotal': customPrice,
    'isCustomBouquet': true,
    'customDetails': {
  'flowerQuantities': custom['flowerQuantities'] ?? {},
  'wrapper': custom['wrapper'] ?? '',
  'ribbon': custom['ribbon'] ?? '',
  'accessory': custom['accessory'] ?? '',
},
  });
}

savedSubtotal = subtotal;

final total = subtotal + shippingCost;

      if (total < 10000) {
        throw Exception(
          'Minimal transaksi Duitku adalah Rp10.000.',
        );
      }

      transaction.set(orderRef, {
        'userId': user.uid,
        'orderNumber': orderRef.id,

        'customerName': customerName,
        'customerEmail': user.email ?? '',
        'phone': customerPhone,
        'note': _noteController.text.trim(),

        'deliveryMethod': deliveryMethod,

        'address': deliveryAddress,
        'addressType': _isPickup ? 'Toko' : _addressType,

        'pickupAddress': _isPickup ? _storeAddress : null,
        'deliveryAddress': _isPickup ? null : deliveryAddress,

        'latitude': latitude,
        'longitude': longitude,

        'storeLatitude': _storeLatitude,
        'storeLongitude': _storeLongitude,

        'items': orderItems,
        'subtotal': subtotal,

        'shippingCost': shippingCost,
        'shippingCostStatus':
            _isPickup ? 'free' : 'calculated',

        'distanceKm': distanceKm,

        'shippingTariff': {
          'baseFare': _baseFare,
          'perKm': _farePerKm,
          'roundedDistanceKm': distanceKm.ceil(),
          'calculationMethod': 'road_route',
          'provider': 'OSRM',
        },

        'total': total,

        'orderStatus': 'pending',
        'paymentStatus': 'pending',
        'paymentMethod': null,
        'paymentGateway': null,

        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });

    // Simpan profil pelanggan jika diminta.
    if (_saveAddress) {
      try {
        final profileData = <String, dynamic>{
          'name': customerName,
          'phone': customerPhone,
          'updatedAt': FieldValue.serverTimestamp(),
        };

        if (!_isPickup) {
          profileData['address'] = deliveryAddress;
          profileData['addressType'] = _addressType;
          profileData['latitude'] = latitude;
          profileData['longitude'] = longitude;
        }

        await db
            .collection('users')
            .doc(user.uid)
            .set(profileData, SetOptions(merge: true));
      } catch (_) {
        // Pesanan tidak dibatalkan jika profil gagal disimpan.
      }
    }

    // Ambil total aktual dari dokumen pesanan.
    final savedOrder = await orderRef.get();
    final savedData = savedOrder.data() ?? {};

    final savedTotal =
        (savedData['total'] as num?)?.toInt() ?? 0;

    if (savedTotal != savedSubtotal + shippingCost) {
      throw Exception('Total pesanan tidak valid.');
    }

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => PaymentScreen(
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

  Future<int> _getOrderTotal(
    FirebaseFirestore db,
    DocumentReference<Map<String, dynamic>> orderRef,
  ) async {
    final snapshot = await orderRef.get();
    final data = snapshot.data() ?? {};
    return (data['total'] as num?)?.toInt() ?? 0;
  }

  // ============================================================
  // HELPER
  // ============================================================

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
    _shippingRequestId++;

    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _noteController.dispose();

    super.dispose();
  }

  // ============================================================
  // BUILD
  // ============================================================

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
                      style: const TextStyle(
                        color: AppColors.text,
                      ),
                    ),
                  ),
                )
              : AnimatedBuilder(
                  animation: cart,
                  builder: (context, _) {
                    if (!_hasItems) {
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
                                      'Metode Penerimaan',
                                      'Pilih cara menerima pesananmu.',
                                    ),
                                    const SizedBox(height: 15),

                                    Row(
                                      children: [
                                        Expanded(
                                          child: _methodCard(
                                            method: 'pickup',
                                            title: 'Pick Up',
                                            subtitle:
                                                'Ambil langsung di toko',
                                            icon: Icons.storefront_rounded,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: _methodCard(
                                            method: 'delivery',
                                            title: 'Delivery',
                                            subtitle:
                                                'Antar ke alamatmu',
                                            icon:
                                                Icons.local_shipping_rounded,
                                          ),
                                        ),
                                      ],
                                    ),

                                    const SizedBox(height: 25),

                                    if (_isPickup) ...[
                                      _sectionTitle(
                                        'Lokasi Pengambilan',
                                        'Lokasi toko Flo Bucket ditampilkan '
                                            'pada peta.',
                                      ),
                                      const SizedBox(height: 14),

                                      _pickupLocationCard(),

                                      const SizedBox(height: 15),

                                      _mapCard(
                                        fixedLocation: true,
                                        initialAddress: _storeAddress,
                                      ),
                                    ] else ...[
                                      _sectionTitle(
                                        'Informasi Pengiriman',
                                        'Masukkan kontak dan tentukan '
                                            'lokasi tujuan pengiriman.',
                                      ),
                                      const SizedBox(height: 18),

                                      _inputField(
                                        controller: _phoneController,
                                        label: 'Nomor Telepon Penerima',
                                        hint: 'Contoh: 081234567890',
                                        icon: Icons.phone_outlined,
                                        keyboardType:
                                            TextInputType.phone,
                                        validator: (value) {
                                          final phone =
                                              value?.trim() ?? '';

                                          if (phone.length < 9 ||
                                              phone.length > 15) {
                                            return 'Masukkan nomor telepon yang valid.';
                                          }

                                          return null;
                                        },
                                      ),

                                      const SizedBox(height: 18),

                                      _sectionTitle(
                                        'Alamat dan Titik Pengiriman',
                                        'Cari alamat melalui kolom pencarian '
                                            'atau geser peta untuk menentukan '
                                            'lokasi pengantaran.',
                                      ),
                                      const SizedBox(height: 12),

                                      _mapCard(
                                        fixedLocation: false,
                                        initialAddress:
                                            _addressController.text.trim(),
                                        initialLatitude:
                                            _selectedLatitude,
                                        initialLongitude:
                                            _selectedLongitude,
                                      ),

                                      const SizedBox(height: 18),

                                      _sectionTitle(
                                        'Jenis Alamat',
                                        'Pilih jenis alamat tujuan.',
                                      ),
                                      const SizedBox(height: 12),

                                      Row(
                                        children: [
                                          Expanded(
                                            child: _addressTypeCard(
                                              'Rumah',
                                              Icons.home_rounded,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: _addressTypeCard(
                                              'Kantor',
                                              Icons.business_rounded,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],

                                    const SizedBox(height: 25),

                                    _sectionTitle(
                                      'Informasi Penerima',
                                      'Nama penerima pesanan.',
                                    ),
                                    const SizedBox(height: 16),

                                    _inputField(
                                      controller: _nameController,
                                      label: 'Nama Penerima',
                                      hint: 'Masukkan nama lengkap',
                                      icon:
                                          Icons.person_outline_rounded,
                                      validator: (value) {
                                        if (value == null ||
                                            value.trim().isEmpty) {
                                          return 'Nama penerima wajib diisi.';
                                        }
                                        return null;
                                      },
                                    ),

                                    if (_isPickup) ...[
                                      const SizedBox(height: 15),

                                      _inputField(
                                        controller: _phoneController,
                                        label: 'Nomor Telepon',
                                        hint: 'Contoh: 081234567890',
                                        icon: Icons.phone_outlined,
                                        keyboardType:
                                            TextInputType.phone,
                                        validator: (value) {
                                          final phone =
                                              value?.trim() ?? '';

                                          if (phone.length < 9 ||
                                              phone.length > 15) {
                                            return 'Masukkan nomor telepon yang valid.';
                                          }

                                          return null;
                                        },
                                      ),
                                    ],

                                    const SizedBox(height: 15),

                                    _inputField(
                                      controller: _noteController,
                                      label: 'Catatan Pesanan',
                                      hint:
                                          'Catatan tambahan (opsional)',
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
                                      '$_currentItemCount item dalam pesanan',
                                    ),
                                    const SizedBox(height: 14),

                                    
...cart.items.map((item) {
  return Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: AppColors.divider,
      ),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.product.name,
                style: const TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${item.quantity} × '
                '${formatRupiah(item.product.price)}',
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
            item.product.price * item.quantity,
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

// ============================================================
// CUSTOM BOUQUET
// ============================================================

if (_hasCustomBouquet)
  Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: AppColors.pinkLight.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: AppColors.divider,
      ),
    ),
    child: Row(
      children: [
        Container(
          width: 45,
          height: 45,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.local_florist_rounded,
            color: AppColors.pinkDark,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Custom Bouquet',
                style: TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                (widget.customBouquet!['flowers'] as List).join(', '),
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
        Text(
          formatRupiah(_customBouquetPrice),
          style: const TextStyle(
            color: AppColors.pinkDark,
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
        ),
      ],
    ),
  ),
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

  // ============================================================
  // MAP CARD
  // ============================================================

  Widget _mapCard({
    required bool fixedLocation,
    required String initialAddress,
    double? initialLatitude,
    double? initialLongitude,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                fixedLocation
                    ? Icons.lock_rounded
                    : Icons.location_searching_rounded,
                color: AppColors.pinkDark,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  fixedLocation
                      ? 'Lokasi toko Flo Bucket'
                      : 'Pilih lokasi pengantaran',
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (fixedLocation)
                const Text(
                  'Terkunci',
                  style: TextStyle(
                    color: AppColors.green,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: FloMapPicker(
              key: ValueKey(_deliveryMethod),
              initialAddress: initialAddress,
              fixedLocation: fixedLocation,
              initialLatitude: fixedLocation
                  ? _storeLatitude
                  : initialLatitude,
              initialLongitude: fixedLocation
                  ? _storeLongitude
                  : initialLongitude,
              onLocationChanged: _onMapLocationChanged,
              onLocationCleared: _onMapLocationCleared,
            ),
          ),

          const SizedBox(height: 10),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: AppColors.roseGold,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  fixedLocation
                      ? 'Pin lokasi toko tidak dapat digeser.'
                      : 'Geser peta sampai pin berada tepat di lokasi '
                          'pengantaran. Alamat akan diperbarui otomatis.',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // ADDRESS TYPE CARD
  // ============================================================

  Widget _addressTypeCard(String type, IconData icon) {
    final selected = _addressType == type;

    return InkWell(
      onTap: () {
        setState(() => _addressType = type);
      },
      borderRadius: BorderRadius.circular(15),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          color: selected ? AppColors.pinkLight : Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: selected
                ? AppColors.pinkDark
                : AppColors.divider,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color:
                  selected ? AppColors.pinkDark : AppColors.roseGold,
              size: 23,
            ),
            const SizedBox(height: 7),
            Text(
              type,
              style: TextStyle(
                color: selected ? AppColors.pinkDark : AppColors.text,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // DELIVERY METHOD CARD
  // ============================================================

  Widget _methodCard({
    required String method,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final selected = _deliveryMethod == method;

    return InkWell(
      onTap: _isSubmitting
          ? null
          : () {
              if (_deliveryMethod == method) return;

              _shippingRequestId++;

              setState(() {
                _deliveryMethod = method;

                _shippingDistanceKm = null;
                _shippingCost = 0;
                _shippingError = null;
                _isCalculatingShipping = false;

                if (method == 'pickup') {
                  _selectedLatitude = _storeLatitude;
                  _selectedLongitude = _storeLongitude;
                } else {
                  _selectedLatitude = null;
                  _selectedLongitude = null;
                }
              });
            },
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: selected ? AppColors.pinkLight : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? AppColors.pinkDark
                : AppColors.divider,
            width: selected ? 1.5 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color:
                        AppColors.pinkDark.withValues(alpha: 0.07),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  color:
                      selected ? AppColors.pinkDark : AppColors.roseGold,
                  size: 25,
                ),
                const Spacer(),
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: selected
                      ? AppColors.pinkDark
                      : AppColors.textLight,
                  size: 20,
                ),
              ],
            ),
            const SizedBox(height: 13),
            Text(
              title,
              style: const TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              subtitle,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 10,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 9),
            Text(
              method == 'pickup' ? 'Gratis' : 'Ongkir otomatis',
              style: TextStyle(
                color:
                    selected ? AppColors.pinkDark : AppColors.green,
                fontWeight: FontWeight.w800,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // PICKUP LOCATION CARD
  // ============================================================

  Widget _pickupLocationCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.pinkLight,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.storefront_rounded,
                  color: AppColors.pinkDark,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Flo Bucket Store',
                      style: TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Lokasi pengambilan pesanan',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.check_circle_rounded,
                color: AppColors.green,
              ),
            ],
          ),
          const SizedBox(height: 15),
          const Divider(color: AppColors.divider),
          const SizedBox(height: 10),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.location_on_outlined,
                color: AppColors.roseGold,
                size: 20,
              ),
              SizedBox(width: 9),
              Expanded(
                child: Text(
                  _storeAddress,
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 12,
                    height: 1.6,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: AppColors.pinkLight.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.pinkDark,
                  size: 17,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Pesanan dapat diambil langsung di lokasi '
                    'Flo Bucket. Tidak ada biaya pengiriman.',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 11,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CHECKOUT BOTTOM
  // ============================================================

  Widget _checkoutBottom(CartService cart) {
    final canSubmit = !_isSubmitting &&
        (_isPickup ||
            (!_isCalculatingShipping &&
                _shippingDistanceKm != null &&
                _shippingError == null));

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
                    'Metode Penerimaan',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ),
                Text(
                  _isPickup ? 'Pick Up' : 'Delivery',
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),

            // SUBTOTAL PRODUK
Row(
  children: [
    const Expanded(
      child: Text(
        'Subtotal Produk',
        style: TextStyle(
          color: AppColors.muted,
          fontSize: 12,
        ),
      ),
    ),
    Text(
      formatRupiah(_currentSubtotal),
      style: const TextStyle(
        color: AppColors.text,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
    ),
  ],
),

const SizedBox(height: 9),

// BIAYA PENGIRIMAN
Row(
  children: [
    const Expanded(
      child: Text(
        'Biaya Pengiriman',
        style: TextStyle(
          color: AppColors.muted,
          fontSize: 12,
        ),
      ),
    ),
                if (_isPickup)
                  const Text(
                    'Gratis',
                    style: TextStyle(
                      color: AppColors.green,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  )
                else if (_isCalculatingShipping)
                  const SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.pinkDark,
                    ),
                  )
                else if (_shippingError != null)
                  const Text(
                    'Belum tersedia',
                    style: TextStyle(
                      color: AppColors.error,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  )
                else if (_shippingDistanceKm != null)
                  Text(
                    formatRupiah(_shippingCost),
                    style: const TextStyle(
                      color: AppColors.pinkDark,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  )
                else
                  const Text(
                    'Pilih lokasi',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),

            if (!_isPickup && _shippingDistanceKm != null) ...[
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'Jarak rute: '
                  '${_shippingDistanceKm!.toStringAsFixed(2)} km',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                  ),
                ),
              ),
            ],

            if (!_isPickup && _shippingError != null) ...[
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  _shippingError!,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: AppColors.error,
                    fontSize: 10,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 12),
            const Divider(color: AppColors.divider),
            const SizedBox(height: 8),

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
                  formatRupiah(_currentTotal),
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
                onPressed: canSubmit ? _submitCheckout : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.pinkDark,
                  disabledBackgroundColor: AppColors.textLight,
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

  // ============================================================
  // SECTION TITLE
  // ============================================================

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

  // ============================================================
  // INPUT FIELD
  // ============================================================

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
              borderSide:
                  const BorderSide(color: AppColors.divider),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide:
                  const BorderSide(color: AppColors.divider),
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

// ================================================================
// ORDER CREATED SCREEN
// ================================================================

class _OrderCreatedScreen extends StatelessWidget {
  final String orderId;
  final String deliveryMethod;
  final double distanceKm;
  final int shippingCost;
  final int total;

  const _OrderCreatedScreen({
    required this.orderId,
    required this.deliveryMethod,
    required this.distanceKm,
    required this.shippingCost,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final isPickup = deliveryMethod == 'pickup';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 112,
                  height: 112,
                  decoration: const BoxDecoration(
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
                Text(
                  isPickup
                      ? 'Pesananmu tercatat dengan metode Pick Up. '
                          'Silakan ambil pesanan di toko Flo Bucket.'
                      : 'Pesananmu tercatat dengan metode Delivery. '
                          'Ongkir dihitung otomatis berdasarkan jarak rute.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.muted,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 20),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Column(
                    children: [
                      _summaryRow(
                        'Metode',
                        isPickup ? 'Pick Up' : 'Delivery',
                      ),
                      if (!isPickup) ...[
                        const SizedBox(height: 10),
                        _summaryRow(
                          'Jarak rute',
                          '${distanceKm.toStringAsFixed(2)} km',
                        ),
                      ],
                      const SizedBox(height: 10),
                      _summaryRow(
                        'Ongkir',
                        formatRupiah(shippingCost),
                      ),
                      const Divider(
                        height: 24,
                        color: AppColors.divider,
                      ),
                      _summaryRow(
                        'Total',
                        formatRupiah(total),
                        bold: true,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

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
      ),
    );
  }

  static Widget _summaryRow(
    String label,
    String value, {
    bool bold = false,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: bold ? AppColors.text : AppColors.muted,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
              fontSize: 12,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: bold ? AppColors.pinkDark : AppColors.text,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
            fontSize: bold ? 15 : 12,
          ),
        ),
      ],
    );
  }
}
