import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/air_quality.dart';
import 'exceptions.dart';

/// Sumber data cadangan (tanpa token) berbasis model, dipakai saat WAQI
/// tidak punya stasiun untuk kota yang dicari.
class OpenMeteoService {
  static const Duration _timeout = Duration(seconds: 10);

  Future<AirQuality> fetchByCity(String city) async {
    // 1. Geocoding: nama kota -> koordinat
    final geoUri = Uri.parse(
      'https://geocoding-api.open-meteo.com/v1/search'
      '?name=${Uri.encodeComponent(city)}&count=1&language=id&format=json',
    );
    final geo = await _getJson(geoUri);

    final results = geo['results'];
    if (results is! List || results.isEmpty) {
      throw const CityNotFoundException('Kota tidak ditemukan.');
    }
    final place = results.first as Map<String, dynamic>;
    final lat = place['latitude'];
    final lon = place['longitude'];
    if (lat is! num || lon is! num) {
      throw Exception('Respons server tidak valid.');
    }

    final name = place['name'] as String? ?? city;
    final country = place['country'] as String?;
    final displayName =
        (country == null || country.isEmpty) ? name : '$name, $country';

    // 2. Data kualitas udara saat ini
    final aqUri = Uri.parse(
      'https://air-quality-api.open-meteo.com/v1/air-quality'
      '?latitude=$lat&longitude=$lon'
      '&current=us_aqi,pm2_5,pm10&timezone=auto',
    );
    final aq = await _getJson(aqUri);

    final current = aq['current'];
    if (current is! Map<String, dynamic>) {
      throw Exception('Data kualitas udara tidak tersedia untuk kota ini.');
    }

    return AirQuality.fromOpenMeteo(cityName: displayName, current: current);
  }

  // GET + penanganan error umum, mengembalikan JSON object
  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    final http.Response response;
    try {
      response = await http.get(uri).timeout(_timeout);
    } on TimeoutException {
      throw Exception('Permintaan timeout. Coba lagi beberapa saat.');
    } on http.ClientException {
      throw Exception('Tidak ada koneksi internet.');
    }

    if (response.statusCode != 200) {
      throw Exception('Server error (HTTP ${response.statusCode}).');
    }

    try {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } on FormatException {
      throw Exception('Respons server tidak valid.');
    } on TypeError {
      throw Exception('Respons server tidak valid.');
    }
  }
}
