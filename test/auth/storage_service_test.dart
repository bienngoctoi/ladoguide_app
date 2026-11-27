import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ladoguide_app/core/storage/storage_service.dart';

class FaultySecureStorage extends FlutterSecureStorage {
  final values = <String, String>{
    'access_token': 'old-access',
    'refresh_token': 'old-refresh',
  };
  final deletions = <String>[];
  bool failRefreshWrite = false;
  bool failAccessDelete = false;
  bool failRead = false;

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (failRead) throw StateError('Storage unavailable');
    return values[key];
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (key == 'refresh_token' && failRefreshWrite) {
      throw StateError('Storage write failed');
    }
    if (value != null) values[key] = value;
  }

  @override
  Future<void> delete({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    deletions.add(key);
    if (key == 'access_token' && failAccessDelete) {
      throw StateError('Storage delete failed');
    }
    values.remove(key);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FaultySecureStorage secure;
  late StorageService storage;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    secure = FaultySecureStorage();
    storage = StorageService(
      secureStorage: secure,
      sharedPreferences: await SharedPreferences.getInstance(),
    );
  });

  test('partial save removes both tokens and blocks reads', () async {
    secure.failRefreshWrite = true;
    await expectLater(
      storage.saveTokens(
        accessToken: 'new-access',
        refreshToken: 'new-refresh',
      ),
      throwsStateError,
    );
    expect(secure.values, isEmpty);
    expect(await storage.getAccessToken(), isNull);
    expect(await storage.getRefreshToken(), isNull);
  });

  test(
    'clear tries both deletes and blocks residual access after failure',
    () async {
      secure.failAccessDelete = true;
      await expectLater(storage.clearTokens(), throwsStateError);
      expect(secure.deletions, containsAll(['access_token', 'refresh_token']));
      expect(secure.values.containsKey('refresh_token'), isFalse);
      expect(await storage.getAccessToken(), isNull);
      expect(await storage.getRefreshToken(), isNull);
    },
  );

  test(
    'read failure blocks old tokens until a complete successful save',
    () async {
      secure.failRead = true;
      await expectLater(storage.getAccessToken(), throwsStateError);
      secure.failRead = false;
      expect(await storage.getAccessToken(), isNull);
      await storage.saveTokens(
        accessToken: 'new-access',
        refreshToken: 'new-refresh',
      );
      expect(await storage.getAccessToken(), 'new-access');
      expect(await storage.getRefreshToken(), 'new-refresh');
    },
  );
}
