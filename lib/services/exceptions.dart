/// Dilempar saat kota tidak ditemukan oleh sebuah sumber data.
/// Dipakai untuk memicu fallback dari WAQI ke Open-Meteo.
class CityNotFoundException implements Exception {
  final String message;

  const CityNotFoundException([this.message = 'Kota tidak ditemukan.']);

  @override
  String toString() => message;
}
