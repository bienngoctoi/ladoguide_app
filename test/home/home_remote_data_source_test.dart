import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/core/base/app_exception.dart';
import 'package:ladoguide_app/features/home/data/datasources/home_remote_data_source.dart';
import 'package:ladoguide_app/features/home/data/repositories/home_repository_impl.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.body);
  final Map<String, dynamic> body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    expect(options.method, 'GET');
    expect(options.path, '/places/featured');
    expect(
      options.uri.toString(),
      'https://fixture.invalid/api/places/featured',
    );
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

HomeRepositoryImpl repository(Map<String, dynamic> body) {
  final dio = Dio(BaseOptions(baseUrl: 'https://fixture.invalid/api'));
  dio.httpClientAdapter = _Adapter(body);
  addTearDown(() => dio.close(force: true));
  return HomeRepositoryImpl(HomeRemoteDataSource(dio));
}

void main() {
  test(
    'generated client rejects a business failure with empty or absent data',
    () async {
      for (final data in [<dynamic>[], null]) {
        final home = repository({'success': false, 'data': data});
        await expectLater(
          home.getFeaturedDestinations(),
          throwsA(isA<AppException>()),
        );
      }
    },
  );

  test(
    'generated client never converts malformed data into an empty result',
    () async {
      for (final data in [
        null,
        'not a list',
        {'items': []},
        [42],
      ]) {
        final home = repository({'success': true, 'data': data});
        await expectLater(
          home.getFeaturedDestinations(),
          throwsFormatException,
        );
      }
    },
  );

  test(
    'generated client maps featured JSON and preserves optional nulls',
    () async {
      final home = repository({
        'success': true,
        'data': [
          {'id': 1, 'title': 'Đà Lạt'},
        ],
      });
      final destinations = await home.getFeaturedDestinations();
      expect(destinations.single.name, 'Đà Lạt');
      expect(destinations.single.rating, isNull);
    },
  );

  test('an explicitly empty API list is a successful empty result', () async {
    expect(
      await repository({'success': true, 'data': []}).getFeaturedDestinations(),
      isEmpty,
    );
  });
}
