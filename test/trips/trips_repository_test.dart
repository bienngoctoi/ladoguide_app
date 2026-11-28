import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/core/base/app_exception.dart';
import 'package:ladoguide_app/features/trips/data/datasources/trips_remote_data_source.dart';
import 'package:ladoguide_app/features/trips/data/repositories/trips_repository_impl.dart';
import 'package:ladoguide_app/features/trips/domain/entities/trip_item_input.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.body, {this.status = 200});
  final dynamic body;
  final int status;
  final requests = <RequestOptions>[];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _Adapter adapter;
  TripsRepositoryImpl repository(dynamic body, {int status = 200}) {
    adapter = _Adapter(body, status: status);
    final dio = Dio(BaseOptions(baseUrl: 'https://fixture.invalid/api'))
      ..httpClientAdapter = adapter;
    addTearDown(() => dio.close(force: true));
    return TripsRepositoryImpl(TripsRemoteDataSource(dio));
  }

  test('list preserves filters and nested trip envelopes', () async {
    final trips = await repository({
      'data': {
        'trips': [
          {'id': 8, 'name': 'Cuối tuần'},
        ],
      },
    }).publicTrips(city: ' Đà Lạt ', days: 2, sort: ' popular ');
    expect(trips.single['id'], 8);
    expect(adapter.requests.single.path, '/trips/public');
    expect(adapter.requests.single.queryParameters, {
      'city': 'Đà Lạt',
      'days': 2,
      'sort': 'popular',
    });
  });
  test(
    'create validates before request and normalizes returned trip',
    () async {
      final repo = repository({
        'data': {
          'trip': {'id': 9},
        },
      });
      await expectLater(repo.create(name: ' '), throwsFormatException);
      expect(adapter.requests, isEmpty);
      final trip = await repo.create(name: ' Cuối tuần ', isPublic: true);
      expect(trip['id'], 9);
      expect(adapter.requests.single.data, {
        'name': 'Cuối tuần',
        'is_public': true,
      });
    },
  );
  test('add items keeps local date and validates stop time', () async {
    final repo = repository({'success': true});
    final today = DateTime.now().add(const Duration(days: 2));
    await repo.addItems('9', today, [
      const TripItemInput(locationId: 7, arrivalTime: '09:30'),
    ]);
    expect(adapter.requests.single.path, '/trips/9/items');
    expect(
      (adapter.requests.single.data as Map)['date'],
      '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}',
    );
    await expectLater(
      repo.addItems('9', today, [
        const TripItemInput(locationId: 7, arrivalTime: '29:30'),
      ]),
      throwsFormatException,
    );
    expect(adapter.requests, hasLength(1));
  });
  test('business failures throw and empty delete responses succeed', () async {
    final repo = repository({'success': false, 'message': 'Không có quyền'});
    await expectLater(
      repo.delete('9'),
      throwsA(
        isA<AppException>().having(
          (e) => e.message,
          'message',
          'Không có quyền',
        ),
      ),
    );
    await repository(null, status: 204).deleteItem('9', '5');
    expect(adapter.requests.single.path, '/trips/9/items/5');
    expect(adapter.requests.single.method, 'DELETE');
  });
}
