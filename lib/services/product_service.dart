
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

import '../data/flower_data.dart';
import '../models/flower_product.dart';

class ProductService {
  ProductService._();
  static final ProductService instance = ProductService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ============================================================
  // CLOUDINARY CONFIGURATION
  // ============================================================

  static const String _cloudinaryCloudName = 'voggxwrm';
  static const String _cloudinaryUploadPreset = 'flo_bucket_upload';

  CollectionReference<Map<String, dynamic>> get _products =>
      _db.collection('products');

  // ============================================================
  // WATCH PRODUCTS
  // ============================================================

  Stream<List<FlowerProduct>> watchActiveProducts() {
    return _products.where('isActive', isEqualTo: true).snapshots().map(
          (snapshot) => snapshot.docs
              .map((doc) => FlowerProduct.fromMap(doc.data(), doc.id))
              .toList()
            ..sort((a, b) => a.id.compareTo(b.id)),
        );
  }

  Stream<List<FlowerProduct>> watchAllProducts() {
    return _products.snapshots().map(
          (snapshot) => snapshot.docs
              .map((doc) => FlowerProduct.fromMap(doc.data(), doc.id))
              .toList()
            ..sort((a, b) => a.id.compareTo(b.id)),
        );
  }

  // ============================================================
  // GENERATE PRODUCT ID
  // ============================================================

  Future<int> _nextId() async {
    final snapshot = await _products.get();
    var highest = 0;

    for (final doc in snapshot.docs) {
      final id = (doc.data()['id'] as num?)?.toInt() ?? 0;
      if (id > highest) highest = id;
    }

    return highest + 1;
  }

  // ============================================================
  // CREATE PRODUCT
  // ============================================================

  Future<void> createProduct(FlowerProduct product) async {
    final id = await _nextId();
    final doc = _products.doc();

    await doc.set({
      ...product.toMap(),
      'id': id,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ============================================================
  // UPDATE PRODUCT
  // ============================================================

  Future<void> updateProduct(FlowerProduct product) async {
    final docId = product.documentId;

    if (docId == null || docId.isEmpty) {
      throw StateError('ID dokumen produk tidak ditemukan.');
    }

    await _products.doc(docId).update({
      ...product.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ============================================================
  // DELETE PRODUCT
  // ============================================================

  Future<void> deleteProduct(FlowerProduct product) async {
    final docId = product.documentId;

    if (docId == null || docId.isEmpty) {
      throw StateError('ID dokumen produk tidak ditemukan.');
    }

    await _products.doc(docId).delete();
  }

  // ============================================================
  // UPLOAD PRODUCT IMAGE TO CLOUDINARY
  // ============================================================

  Future<String> uploadProductImage(
    Uint8List bytes,
    String fileName,
  ) async {
    if (bytes.isEmpty) {
      throw Exception('File gambar kosong.');
    }

    final safeName = fileName.replaceAll(
      RegExp(r'[^a-zA-Z0-9._-]'),
      '_',
    );

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/'
      '$_cloudinaryCloudName/image/upload',
    );

    try {
      final request = http.MultipartRequest('POST', uri);

      request.fields['upload_preset'] = _cloudinaryUploadPreset;
      request.fields['folder'] = 'flo_bucket/products';

      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: safeName,
        ),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final imageUrl = responseData['secure_url'];

        if (imageUrl == null || imageUrl.toString().isEmpty) {
          throw Exception('URL gambar dari Cloudinary tidak ditemukan.');
        }

        return imageUrl.toString();
      }

      final errorMessage =
          responseData['error']?['message']?.toString() ??
          'Upload gambar gagal.';

      throw Exception(
        'Cloudinary error (${response.statusCode}): $errorMessage',
      );
    } catch (e) {
      throw Exception('Gagal mengunggah gambar: $e');
    }
  }

  // ============================================================
  // LEGACY PRODUCTS SEEDING
  // ============================================================

  Future<void> seedLegacyProductsIfEmpty() async {
    final existing = await _products.limit(1).get();

    if (existing.docs.isNotEmpty) return;

    final batch = _db.batch();

    for (final product in flowerProducts) {
      final ref = _products.doc('legacy_${product.id}');

      batch.set(ref, {
        ...product.toMap(),
        'stock': 20,
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
  }
}
