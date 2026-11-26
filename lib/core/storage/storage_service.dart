
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const _keyAccessToken = 'access_token';
  static const _keyRefreshToken = 'refresh_token';

  final FlutterSecureStorage _secureStorage;
  final SharedPreferences _sharedPreferences;

  StorageService({
    required FlutterSecureStorage secureStorage,
    required SharedPreferences sharedPreferences,
  })  : _secureStorage = secureStorage,
        _sharedPreferences = sharedPreferences;

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _secureStorage.write(key: _keyAccessToken, value: accessToken);
    await _secureStorage.write(key: _keyRefreshToken, value: refreshToken);
  }

  Future<String?> getAccessToken() => _secureStorage.read(key: _keyAccessToken);

  Future<String?> getRefreshToken() => _secureStorage.read(key: _keyRefreshToken);

  Future<void> clearTokens() async {
    await _secureStorage.delete(key: _keyAccessToken);
    await _secureStorage.delete(key: _keyRefreshToken);
  }

  Future<void> setDarkMode(bool isDarkMode) async {
    await _sharedPreferences.setBool('is_dark_mode', isDarkMode);
  }

  bool getDarkMode() => _sharedPreferences.getBool('is_dark_mode') ?? false;
}
