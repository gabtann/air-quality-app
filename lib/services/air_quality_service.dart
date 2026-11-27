import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/air_quality.dart';
import '../utils/text_utils.dart';
import 'exceptions.dart';
import 'open_meteo_service.dart';

class AirQualityService {
  // Token dikirim saat run: flutter run --dart-define=WAQI_TOKEN=xxxx
  static const String _token = String.fromEnvironment('WAQI_TOKEN');

  final OpenMeteoService _openMeteo = OpenMeteoService();

  /// Alur: WAQI (query asli) -> geocoding Open-Meteo -> WAQI lagi dengan nama
  /// terkoreksi (kalau beda) -> data Open-Meteo dari koordinat yang sama.
  /// Hanya [CityNotFoundException] yang memicu langkah berikutnya; error lain
  /// (timeout, koneksi, token tidak valid) sengaja langsung dilempar.
  Future<AirQuality> fetchByCity(String city) async {
    if (_token.isEmpty) {
      return _openMeteo.fetchByCity(city);
    }

    final query = city.trim();

    // 1. WAQI dengan query asli. Judul = nama ketikan user, bukan nama stasiun.
    try {
      final result = await _fetchFromWaqi(query);
      return result.copyWith(cityName: toTitleCase(query));
    } on CityNotFoundException {
      // lanjut ke geocoding
    }

    // 2. Geocoding sekali: nama terkoreksi + koordinat
    final place = await _openMeteo.geocode(query);

    // 3. Kalau nama terkoreksi beda dari query, coba WAQI sekali lagi
    if (place.name.trim().toLowerCase() != query.toLowerCase()) {
      try {
        final result = await _fetchFromWaqi(place.name);
        return result.copyWith(cityName: place.name);
      } on CityNotFoundException {
        // lanjut ke Open-Meteo
      }
    }

    // 4. Open-Meteo pakai koordinat dari langkah 2 (tanpa geocoding ulang)
    return _openMeteo.fetchByCoordinates(place);
  }

  Future<AirQuality> _fetchFromWaqi(String city) async {
    final uri = Uri.parse(
      'https://api.waqi.info/feed/${Uri.encodeComponent(city)}/?token=$_token',
    );

    final http.Response response;
    try {
      response = await http.get(uri).timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw Exception('Permintaan timeout. Coba lagi beberapa saat.');
    } on http.ClientException {
      throw Exception('Tidak ada koneksi internet.');
    }

    if (response.statusCode != 200) {
      throw Exception('Server error (HTTP ${response.statusCode}).');
    }

    final Map<String, dynamic> body;
    try {
      body = jsonDecode(response.body) as Map<String, dynamic>;
    } on FormatException {
      throw Exception('Respons server tidak valid.');
    }

    if (body['status'] != 'ok') {
      // Saat error, "data" bisa berupa string atau map berisi "message"
      final data = body['data'];
      final msg = data is String
          ? data
          : (data is Map ? data['message']?.toString() ?? '' : '');
      if (msg.contains('Unknown station')) {
        throw const CityNotFoundException('Kota tidak ditemukan.');
      }
      if (msg.contains('Invalid key')) {
        throw Exception('Token WAQI tidak valid.');
      }
      throw Exception(msg.isEmpty ? 'Gagal mengambil data.' : 'Gagal: $msg');
    }

    return AirQuality.fromJson(body['data'] as Map<String, dynamic>);
  }
}
