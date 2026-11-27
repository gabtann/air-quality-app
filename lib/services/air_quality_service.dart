import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/air_quality.dart';
import 'exceptions.dart';
import 'open_meteo_service.dart';

class AirQualityService {
  // Token dikirim saat run: flutter run --dart-define=WAQI_TOKEN=xxxx
  static const String _token = String.fromEnvironment('WAQI_TOKEN');

  final OpenMeteoService _openMeteo = OpenMeteoService();

  /// WAQI sebagai sumber utama; Open-Meteo hanya jadi fallback kalau
  /// WAQI tidak punya stasiun untuk kota tersebut (atau token kosong).
  Future<AirQuality> fetchByCity(String city) async {
    if (_token.isEmpty) {
      return _openMeteo.fetchByCity(city);
    }
    try {
      return await _fetchFromWaqi(city);
    } on CityNotFoundException {
      // Error lain (timeout, koneksi, token tidak valid) sengaja tidak di-fallback
      return _openMeteo.fetchByCity(city);
    }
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
