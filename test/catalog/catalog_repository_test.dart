import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/core/base/app_exception.dart';
import 'package:ladoguide_app/features/catalog/data/datasources/catalog_remote_data_source.dart';
import 'package:ladoguide_app/features/catalog/data/repositories/catalog_repository_impl.dart';

import '../auth/auth_test_support.dart';

void main() {
  test('Retrofit retains injected Dio headers and pagination query', () async {
    late RequestOptions captured;
    final dio =
        Dio(
            BaseOptions(
              baseUrl: 'https://fixture.invalid/api',
              headers: {'Authorization': 'Bearer fixture'},
            ),
          )
          ..httpClientAdapter = FakeAdapter((options, _) {
            captured = options;
            return jsonResponse(200, {
              'success': true,
              'data': [
                {'id': 9},
              ],
              'meta': {'last_page': 3},
            });
          });
    addTearDown(() => dio.close(force: true));
    final repository = CatalogRepositoryImpl(CatalogRemoteDataSource(dio));
    final response = await repository.articles({'page': 2, 'search': 'đồi'});
    expect(captured.path, '/articles');
    expect(captured.queryParameters, {'page': 2, 'search': 'đồi'});
    expect(captured.headers['Authorization'], 'Bearer fixture');
    expect(response['meta']['last_page'], 3);
  });

  test(
    'business failure cannot be presented as successful favorite save',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://fixture.invalid'))
        ..httpClientAdapter = FakeAdapter(
          (_, __) => jsonResponse(200, {
            'success': false,
            'message': 'Không thể lưu địa điểm.',
          }),
        );
      addTearDown(() => dio.close(force: true));
      final repository = CatalogRepositoryImpl(CatalogRemoteDataSource(dio));
      await expectLater(
        repository.addFavorite({'place_id': 9}),
        throwsA(isA<AppException>()),
      );
    },
  );

  test(
    'slug is one encoded path segment and malformed body is rejected',
    () async {
      late RequestOptions captured;
      final dio = Dio(BaseOptions(baseUrl: 'https://fixture.invalid'))
        ..httpClientAdapter = FakeAdapter((options, _) {
          captured = options;
          return ResponseBody.fromString('unexpected html', 200);
        });
      addTearDown(() => dio.close(force: true));
      final repository = CatalogRepositoryImpl(CatalogRemoteDataSource(dio));
      await expectLater(
        repository.placeBySlug('hồ/đồi?x=1'),
        throwsFormatException,
      );
      expect(
        captured.path,
        '/places/slug/${Uri.encodeComponent('hồ/đồi?x=1')}',
      );
    },
  );
}
