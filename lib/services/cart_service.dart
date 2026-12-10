
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/flower_product.dart';

class CartItem {
  final FlowerProduct product;
  int quantity;

  CartItem({
    required this.product,
    this.quantity = 1,
  });
}

class CartService extends ChangeNotifier {
  CartService._() {
    _authSubscription =
        FirebaseAuth.instance.authStateChanges().listen(_handleAuthChanged);
  }

  static final CartService instance = CartService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final Map<int, CartItem> _items = {};

  StreamSubscription<User?>? _authSubscription;
  String? _activeUid;
  bool _isLoading = false;

  List<CartItem> get items => List.unmodifiable(_items.values);

  int get itemCount => _items.values.fold(
        0,
        (total, item) => total + item.quantity,
      );

  int get totalPrice => _items.values.fold(
        0,
        (total, item) => total + item.product.price * item.quantity,
      );

  bool get isEmpty => _items.isEmpty;

  bool get isLoading => _isLoading;

  CollectionReference<Map<String, dynamic>> _cartCollection(String uid) {
    return _db.collection('users').doc(uid).collection('cart');
  }

  String _cartDocumentId(FlowerProduct product) {
    return product.documentId ?? 'legacy_${product.id}';
  }

  // Memantau perubahan akun yang sedang login.
  Future<void> _handleAuthChanged(User? user) async {
    final uid = user?.uid;

    if (_activeUid == uid) return;

    _activeUid = uid;
    _items.clear();
    notifyListeners();

    if (uid != null) {
      await loadCart();
    }
  }

  // Mengambil isi keranjang dari Firestore.
  Future<void> loadCart() async {
    final uid = _auth.currentUser?.uid;

    if (uid == null) {
      _items.clear();
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      final snapshot = await _cartCollection(uid).get();

      // Pastikan akun belum berganti ketika proses pengambilan data berlangsung.
      if (_auth.currentUser?.uid != uid) return;

      _items.clear();

      for (final doc in snapshot.docs) {
        final data = doc.data();

        final productData = Map<String, dynamic>.from(data);

        final productDocumentId =
            data['productDocumentId']?.toString() ?? doc.id;

        final product = FlowerProduct.fromMap(
          productData,
          productDocumentId,
        );

        final quantity = (data['quantity'] as num?)?.toInt() ?? 1;

        if (product.id > 0 && quantity > 0) {
          _items[product.id] = CartItem(
            product: product,
            quantity: quantity,
          );
        }
      }
    } catch (e) {
      debugPrint('Gagal memuat keranjang: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Menyimpan satu item keranjang ke Firestore.
  Future<void> _saveItem(CartItem item) async {
    final uid = _auth.currentUser?.uid;

    if (uid == null) return;

    try {
      final product = item.product;
      final documentId = _cartDocumentId(product);

      await _cartCollection(uid).doc(documentId).set({
        ...product.toMap(),
        'productId': product.id,
        'productDocumentId': product.documentId,
        'quantity': item.quantity,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Gagal menyimpan item keranjang: $e');
    }
  }

  // Menambahkan produk ke keranjang.
  void addProduct(FlowerProduct product) {
    if (_items.containsKey(product.id)) {
      _items[product.id]!.quantity++;
    } else {
      _items[product.id] = CartItem(product: product);
    }

    notifyListeners();

    final item = _items[product.id];
    if (item != null) {
      _saveItem(item);
    }
  }

  // Mengurangi jumlah produk.
  void decreaseQuantity(int productId) {
    final item = _items[productId];
    if (item == null) return;

    if (item.quantity > 1) {
      item.quantity--;
      notifyListeners();
      _saveItem(item);
    } else {
      removeProduct(productId);
    }
  }

  // Menambah jumlah produk.
  void increaseQuantity(int productId) {
    final item = _items[productId];
    if (item == null) return;

    item.quantity++;

    notifyListeners();
    _saveItem(item);
  }

  // Menghapus produk dari keranjang.
  void removeProduct(int productId) {
    final item = _items.remove(productId);
    if (item == null) return;

    notifyListeners();

    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    final documentId = _cartDocumentId(item.product);

    _cartCollection(uid).doc(documentId).delete().catchError((e) {
      debugPrint('Gagal menghapus item keranjang: $e');
    });
  }

  // Mengosongkan seluruh keranjang.
  void clear() {
    final uid = _auth.currentUser?.uid;

    _items.clear();
    notifyListeners();

    if (uid == null) return;

    _deleteAllCartItems(uid);
  }

  Future<void> _deleteAllCartItems(String uid) async {
    try {
      final snapshot = await _cartCollection(uid).get();

      if (snapshot.docs.isEmpty) return;

      // Firestore batch maksimal 500 operasi.
      for (var i = 0; i < snapshot.docs.length; i += 450) {
        final batch = _db.batch();
        final end = (i + 450 < snapshot.docs.length)
            ? i + 450
            : snapshot.docs.length;

        for (var j = i; j < end; j++) {
          batch.delete(snapshot.docs[j].reference);
        }

        await batch.commit();
      }
    } catch (e) {
      debugPrint('Gagal mengosongkan keranjang: $e');
    }
  }

  int quantityOf(int productId) {
    return _items[productId]?.quantity ?? 0;
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
