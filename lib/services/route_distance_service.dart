
import 'dart:convert';

import 'package:http/http.dart' as http;

class RouteDistanceService {
  static const String _baseUrl = 'router.project-osrm.org';

  /// Menghitung jarak perjalanan berdasarkan rute jalan raya.
  /// Koordinat menggunakan format latitude dan longitude.
  static Future<double> calculateDistanceKm({
    required double originLatitude,
    required double originLongitude,
    required double destinationLatitude,
    required double destinationLongitude,
  }) async {
    final uri = Uri.https(
      _baseUrl,
      '/route/v1/driving/'
      '$originLongitude,$originLatitude;'
      '$destinationLongitude,$destinationLatitude',
      {
        'overview': 'false',
        'steps': 'false',
        'alternatives': 'false',
      },
    );

    final response = await http
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw Exception('Gagal menghitung rute pengiriman.');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;

    if (data['code'] != 'Ok') {
      throw Exception('Rute perjalanan tidak ditemukan.');
    }

    final routes = data['routes'] as List?;

    if (routes == null || routes.isEmpty) {
      throw Exception('Tidak ada rute perjalanan yang tersedia.');
    }

    final distanceMeters =
        (routes.first['distance'] as num).toDouble();

    if (distanceMeters <= 0) {
      throw Exception('Jarak perjalanan tidak valid.');
    }

    return distanceMeters / 1000;
  }

  /// Tarif Flo Bucket:
  /// Rp5.000 biaya dasar + Rp2.000 setiap kilometer,
  /// dengan pembulatan jarak ke atas.
  static int calculateShippingCost(double distanceKm) {
    if (distanceKm <= 0) {
      throw ArgumentError('Jarak harus lebih besar dari nol.');
    }

    final roundedKm = distanceKm.ceil();

    return 5000 + (roundedKm * 2000);
  }
}
