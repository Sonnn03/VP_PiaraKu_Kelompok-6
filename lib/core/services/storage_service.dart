import 'package:shared_preferences/shared_preferences.dart';

/// Wrapper penyimpanan lokal berbasis [SharedPreferences] (NFR-DAT-01).
class StorageService {
  StorageService(this._prefs);

  final SharedPreferences _prefs;

  static Future<StorageService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService(prefs);
  }

  Future<int?> getInt(String key) async => _prefs.getInt(key);
  Future<bool> setInt(String key, int value) => _prefs.setInt(key, value);

  Future<bool?> getBool(String key) async => _prefs.getBool(key);
  Future<bool> setBool(String key, bool value) => _prefs.setBool(key, value);

  Future<String?> getString(String key) async => _prefs.getString(key);
  Future<bool> setString(String key, String value) =>
      _prefs.setString(key, value);

  Future<bool> remove(String key) => _prefs.remove(key);

  Future<void> write(String storageKey, String jsonEncode) async {}

  Object? read(String storageKey) {}
}