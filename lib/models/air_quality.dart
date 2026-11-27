/// Model data kualitas udara dari respons WAQI (field "data").
class AirQuality {
  final String cityName;
  final int? aqi;
  final String? dominantPollutant;
  final double? pm25;
  final double? pm10;
  final String? updatedAt;

  /// Asal data: 'WAQI' atau 'Open-Meteo'
  final String source;

  /// Satuan PM: 'indeks' (WAQI) atau 'µg/m³' (Open-Meteo)
  final String pmUnit;

  /// Keterangan lokasi kecil: "Stasiun ..." (WAQI) atau negara (Open-Meteo)
  final String? locationDetail;

  const AirQuality({
    required this.cityName,
    this.locationDetail,
    this.aqi,
    this.dominantPollutant,
    this.pm25,
    this.pm10,
    this.updatedAt,
    required this.source,
    required this.pmUnit,
  });

  factory AirQuality.fromJson(Map<String, dynamic> data) {
    final iaqi = data['iaqi'] as Map<String, dynamic>?;
    final city = data['city'] as Map<String, dynamic>?;
    final time = data['time'] as Map<String, dynamic>?;

    final stationName = city?['name'] as String?;

    return AirQuality(
      // Nama kota bersih diisi service dari query user (copyWith);
      // di sini cadangannya nama stasiun
      cityName: stationName ?? 'Tidak diketahui',
      locationDetail: stationName == null ? null : 'Stasiun $stationName',
      aqi: _parseInt(data['aqi']),
      // Ejaan "dominentpol" memang begitu di API WAQI
      dominantPollutant: data['dominentpol'] as String?,
      pm25: _parseDouble(iaqi?['pm25']?['v']),
      pm10: _parseDouble(iaqi?['pm10']?['v']),
      updatedAt: time?['s'] as String?,
      source: 'WAQI',
      pmUnit: 'indeks',
    );
  }

  /// Dari respons Open-Meteo (objek "current"). Nilai PM dalam µg/m³.
  factory AirQuality.fromOpenMeteo({
    required String cityName,
    String? locationDetail,
    required Map<String, dynamic> current,
  }) {
    final time = current['time'] as String?;
    return AirQuality(
      cityName: cityName,
      locationDetail: locationDetail,
      aqi: _parseInt(current['us_aqi']),
      dominantPollutant: _dominantFromOpenMeteo(current),
      pm25: _parseDouble(current['pm2_5']),
      pm10: _parseDouble(current['pm10']),
      updatedAt: time?.replaceFirst('T', ' '),
      source: 'Open-Meteo',
      pmUnit: 'µg/m³',
    );
  }

  // Polutan dengan sub-indeks AQI tertinggi; null kalau semua kosong
  static String? _dominantFromOpenMeteo(Map<String, dynamic> current) {
    const keys = {
      'us_aqi_pm2_5': 'pm25',
      'us_aqi_pm10': 'pm10',
      'us_aqi_ozone': 'o3',
      'us_aqi_nitrogen_dioxide': 'no2',
      'us_aqi_sulphur_dioxide': 'so2',
      'us_aqi_carbon_monoxide': 'co',
    };
    String? best;
    double bestValue = double.negativeInfinity;
    keys.forEach((apiKey, code) {
      final v = _parseDouble(current[apiKey]);
      if (v != null && v > bestValue) {
        bestValue = v;
        best = code;
      }
    });
    return best;
  }

  /// Salinan dengan nama kota dan/atau keterangan lokasi yang diganti.
  AirQuality copyWith({String? cityName, String? locationDetail}) {
    return AirQuality(
      cityName: cityName ?? this.cityName,
      locationDetail: locationDetail ?? this.locationDetail,
      aqi: aqi,
      dominantPollutant: dominantPollutant,
      pm25: pm25,
      pm10: pm10,
      updatedAt: updatedAt,
      source: source,
      pmUnit: pmUnit,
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

  /// Nama polutan dominan yang enak dibaca.
  String get dominantPollutantLabel {
    switch (dominantPollutant) {
      case null:
        return '-';
      case 'pm25':
        return 'PM2.5';
      case 'pm10':
        return 'PM10';
      case 'o3':
        return 'O₃';
      case 'no2':
        return 'NO₂';
      case 'so2':
        return 'SO₂';
      case 'co':
        return 'CO';
      default:
        return dominantPollutant!;
    }
  }

  /// Saran singkat sesuai kategori AQI.
  String get healthAdvice {
    final v = aqi;
    if (v == null) return 'Data AQI belum tersedia untuk lokasi ini.';
    if (v <= 50) return 'Udara bersih. Waktu yang pas buat jalan sore.';
    if (v <= 100) {
      return 'Masih aman buat kebanyakan orang. Yang sensitif jangan terlalu lama di luar.';
    }
    if (v <= 150) {
      return 'Kalau kamu sensitif, kurangi aktivitas berat di luar ruangan.';
    }
    if (v <= 200) {
      return 'Kurangi aktivitas di luar dan pakai masker kalau harus keluar.';
    }
    if (v <= 300) {
      return 'Sebaiknya di dalam ruangan dulu, tutup jendela, dan skip olahraga di luar.';
    }
    return 'Kondisi darurat. Jangan keluar kalau tidak mendesak, dan pakai masker N95 bila terpaksa.';
  }

  /// Sumber tunggal skala AQI: batas atas, nama, dan warna ARGB per kategori.
  /// Dipakai oleh getter di bawah, AqiScaleBar, dan legenda di UI.
  static const List<({int max, String name, int color})> levels = [
    (max: 50, name: 'Baik', color: 0xFF4CAF50), // hijau
    (max: 100, name: 'Sedang', color: 0xFFFFEB3B), // kuning
    (max: 150, name: 'Tidak Sehat bagi Kelompok Sensitif', color: 0xFFFF9800), // oranye
    (max: 200, name: 'Tidak Sehat', color: 0xFFF44336), // merah
    (max: 300, name: 'Sangat Tidak Sehat', color: 0xFF9C27B0), // ungu
    (max: 500, name: 'Berbahaya', color: 0xFF7E0023), // maroon
  ];

  static const int _unknownColor = 0xFF9E9E9E; // abu-abu

  static ({int max, String name, int color}) _levelFor(int v) {
    for (final level in levels) {
      if (v <= level.max) return level;
    }
    return levels.last; // > 500 tetap Berbahaya
  }

  /// Warna ARGB untuk nilai AQI tertentu (abu-abu kalau null).
  static int colorValueFor(int? aqi) =>
      aqi == null ? _unknownColor : _levelFor(aqi).color;

  /// Kategori berdasarkan skala AQI standar.
  String get category => aqi == null ? 'Tidak diketahui' : _levelFor(aqi!).name;

  /// Warna ARGB sesuai kategori.
  int get colorValue => colorValueFor(aqi);
}
