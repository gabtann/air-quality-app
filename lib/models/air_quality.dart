/// Model data kualitas udara dari respons WAQI (field "data").
class AirQuality {
  final String cityName;
  final int? aqi;
  final String? dominantPollutant;
  final double? pm25;
  final double? pm10;
  final String? updatedAt;

  const AirQuality({
    required this.cityName,
    this.aqi,
    this.dominantPollutant,
    this.pm25,
    this.pm10,
    this.updatedAt,
  });

  factory AirQuality.fromJson(Map<String, dynamic> data) {
    final iaqi = data['iaqi'] as Map<String, dynamic>?;
    final city = data['city'] as Map<String, dynamic>?;
    final time = data['time'] as Map<String, dynamic>?;

    return AirQuality(
      cityName: (city?['name'] as String?) ?? 'Tidak diketahui',
      aqi: _parseInt(data['aqi']),
      // Ejaan "dominentpol" memang begitu di API WAQI
      dominantPollutant: data['dominentpol'] as String?,
      pm25: _parseDouble(iaqi?['pm25']?['v']),
      pm10: _parseDouble(iaqi?['pm10']?['v']),
      updatedAt: time?['s'] as String?,
    );
  }

  // aqi bisa int atau string "-" → null kalau bukan angka
  static int? _parseInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v);
    return null;
  }

  static double? _parseDouble(dynamic v) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  /// Kategori berdasarkan skala AQI standar.
  String get category {
    final v = aqi;
    if (v == null) return 'Tidak diketahui';
    if (v <= 50) return 'Baik';
    if (v <= 100) return 'Sedang';
    if (v <= 150) return 'Tidak Sehat bagi Kelompok Sensitif';
    if (v <= 200) return 'Tidak Sehat';
    if (v <= 300) return 'Sangat Tidak Sehat';
    return 'Berbahaya';
  }

  /// Warna ARGB sesuai kategori.
  int get colorValue {
    final v = aqi;
    if (v == null) return 0xFF9E9E9E; // abu-abu
    if (v <= 50) return 0xFF4CAF50; // hijau
    if (v <= 100) return 0xFFFFEB3B; // kuning
    if (v <= 150) return 0xFFFF9800; // oranye
    if (v <= 200) return 0xFFF44336; // merah
    if (v <= 300) return 0xFF9C27B0; // ungu
    return 0xFF7E0023; // maroon
  }
}
