import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const _keyAccessToken = 'access_token';
  static const _keyRefreshToken = 'refresh_token';

  final FlutterSecureStorage _secureStorage;
  final SharedPreferences _sharedPreferences;
  bool _tokensBlocked = false;

  StorageService({
    required FlutterSecureStorage secureStorage,
    required SharedPreferences sharedPreferences,
  }) : _secureStorage = secureStorage,
       _sharedPreferences = sharedPreferences;

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _tokensBlocked = true;
    if (accessToken.trim().isEmpty || refreshToken.trim().isEmpty) {
      throw const FormatException('Session tokens must not be empty.');
    }
    try {
      await _secureStorage.write(key: _keyAccessToken, value: accessToken);
      await _secureStorage.write(key: _keyRefreshToken, value: refreshToken);
      _tokensBlocked = false;
    } catch (_) {
      try {
        await clearTokens();
      } catch (_) {
        // Keep reads blocked if secure storage is unavailable.
      }
      rethrow;
    }
  }

  Future<String?> _readToken(String key) async {
    if (_tokensBlocked) return null;
    try {
      return await _secureStorage.read(key: key);
    } catch (_) {
      _tokensBlocked = true;
      rethrow;
    }
  }

  Future<String?> getAccessToken() => _readToken(_keyAccessToken);

  Future<String?> getRefreshToken() => _readToken(_keyRefreshToken);

  Future<void> clearTokens() async {
    _tokensBlocked = true;
    await Future.wait([
      _secureStorage.delete(key: _keyAccessToken),
      _secureStorage.delete(key: _keyRefreshToken),
    ]);
  }

  Future<void> setDarkMode(bool isDarkMode) async {
    await _sharedPreferences.setBool('is_dark_mode', isDarkMode);
  }

  bool getDarkMode() => _sharedPreferences.getBool('is_dark_mode') ?? false;
}
