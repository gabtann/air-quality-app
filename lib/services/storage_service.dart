import 'package:shared_preferences/shared_preferences.dart';

import '../utils/text_utils.dart';

class StorageService {
  static const String _lastCityKey = 'last_city';

  Future<void> saveLastCity(String city) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastCityKey, city);
  }

  Future<String?> getLastCity() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_lastCityKey);
  }

  static const String _recentCitiesKey = 'recent_cities';
  static const int _maxRecent = 5;

  Future<List<String>> getRecentCities() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_recentCitiesKey) ?? <String>[];
  }

  /// Simpan kota ke riwayat: terbaru di depan, tanpa duplikat
  /// (case-insensitive), maksimal 5.
  Future<void> addRecentCity(String city) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_recentCitiesKey) ?? <String>[];
    final name = toTitleCase(city);
    list.removeWhere((c) => c.toLowerCase() == name.toLowerCase());
    list.insert(0, name);
    await prefs.setStringList(_recentCitiesKey, list.take(_maxRecent).toList());
  }
}
