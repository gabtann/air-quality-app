import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/air_quality.dart';
import 'exceptions.dart';

/// Hasil geocoding: nama kota (sudah terkoreksi), negara, dan koordinat.
class GeoPlace {
  final String name;
  final String? country;
  final double lat;
  final double lon;

  const GeoPlace({
    required this.name,
    required this.country,
    required this.lat,
    required this.lon,
  });
}

/// Sumber data cadangan (tanpa token) berbasis model, dipakai saat WAQI
/// tidak punya stasiun untuk kota yang dicari.
class OpenMeteoService {
  static const Duration _timeout = Duration(seconds: 10);

  /// Geocoding + data udara sekaligus.
  Future<AirQuality> fetchByCity(String city) async {
    final place = await geocode(city);
    return fetchByCoordinates(place);
  }

  /// Nama kota -> nama terkoreksi + koordinat.
  /// Melempar [CityNotFoundException] kalau tidak ada hasil.
  Future<GeoPlace> geocode(String city) async {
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

    final countryRaw = place['country'] as String?;
    return GeoPlace(
      name: place['name'] as String? ?? city,
      country: (countryRaw == null || countryRaw.isEmpty) ? null : countryRaw,
      lat: lat.toDouble(),
      lon: lon.toDouble(),
    );
  }

  /// Data kualitas udara saat ini untuk koordinat hasil [geocode].
  Future<AirQuality> fetchByCoordinates(GeoPlace place) async {
    final aqUri = Uri.parse(
      'https://air-quality-api.open-meteo.com/v1/air-quality'
      '?latitude=${place.lat}&longitude=${place.lon}'
      '&current=us_aqi,pm2_5,pm10,us_aqi_pm2_5,us_aqi_pm10,us_aqi_ozone,'
      'us_aqi_nitrogen_dioxide,us_aqi_sulphur_dioxide,us_aqi_carbon_monoxide'
      '&timezone=auto',
    );
    final aq = await _getJson(aqUri);

    final current = aq['current'];
    if (current is! Map<String, dynamic>) {
      throw Exception('Data kualitas udara tidak tersedia untuk kota ini.');
    }

    return AirQuality.fromOpenMeteo(
      cityName: place.name, // sudah terkoreksi oleh geocoding
      locationDetail: place.country,
      current: current,
    );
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
