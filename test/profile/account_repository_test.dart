import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ladoguide_app/core/base/api_payload.dart';
import 'package:ladoguide_app/features/profile/data/repositories/account_repository_impl.dart';
import 'package:ladoguide_app/features/profile/data/datasources/account_remote_data_source.dart';
import 'package:ladoguide_app/features/profile/domain/entities/account_upload.dart';
import 'package:ladoguide_app/features/profile/data/datasources/account_preferences_local_data_source.dart';
import '../auth/auth_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'profile update keeps multipart images and interests under documented PUT',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://fixture.invalid/api'));
      dio.httpClientAdapter = FakeAdapter((options, _) {
        expect(options.path, '/user/profile');
        expect(options.method, 'PUT');
        expect(options.data, isA<FormData>());
        final data = options.data as FormData;
        expect(Map<String, String>.fromEntries(data.fields)['name'], 'Minh');
        expect(
          data.fields
              .where((entry) => entry.key == 'interests[]')
              .map((entry) => entry.value),
          ['Hiking', 'Coffee'],
        );
        expect(data.files.single.key, 'avatar');
        expect(data.files.single.value.filename, 'avatar.png');
        return ok();
      });
      addTearDown(() => dio.close(force: true));
      final data = AccountUpload.fromMap({'name': 'Minh', 'username': 'minh'});
      data.fields.addAll([
        const MapEntry('interests[]', 'Hiking'),
        const MapEntry('interests[]', 'Coffee'),
      ]);
      data.files.add(
        MapEntry(
          'avatar',
          AccountUploadFile(bytes: [137, 80, 78, 71], filename: 'avatar.png'),
        ),
      );
      await AccountRepositoryImpl(
        AccountRemoteDataSource(dio),
      ).updateProfile(data);
    },
  );
  test(
    'failed favorite removal propagates error and never reports success',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://fixture.invalid/api'));
      dio.httpClientAdapter = FakeAdapter((options, _) {
        expect(options.method, 'DELETE');
        expect(options.path, '/user/favorites/12');
        return jsonResponse(200, {
          'success': false,
          'message': 'Không xóa được địa điểm.',
        });
      });
      addTearDown(() => dio.close(force: true));
      await expectLater(
        AccountRepositoryImpl(AccountRemoteDataSource(dio)).removeFavorite(12),
        throwsA(isA<Exception>()),
      );
    },
  );
  test(
    'collections preserve server pagination and query required page',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://fixture.invalid/api'));
      dio.httpClientAdapter = FakeAdapter((options, _) {
        expect(options.queryParameters, {'page': 2, 'per_page': 20});
        return jsonResponse(200, {
          'success': true,
          'data': {
            'data': [
              {'id': 7, 'title': 'Lake'},
            ],
            'current_page': 2,
            'last_page': 3,
          },
        });
      });
      addTearDown(() => dio.close(force: true));
      final response = await AccountRepositoryImpl(
        AccountRemoteDataSource(dio),
      ).collection('favorites', page: 2);
      expect(ApiPayload.items(response).single['id'], 7);
      expect(response['data']['last_page'], 3);
    },
  );
  test('consent starts disabled and follows persisted choice', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = AccountPreferencesLocalDataSource(
      await SharedPreferences.getInstance(),
    );
    expect(preferences.trackingConsent, isFalse);
    await preferences.setTrackingConsent(true);
    expect(preferences.trackingConsent, isTrue);
    await preferences.setTrackingConsent(false);
    expect(preferences.trackingConsent, isFalse);
  });
}
