import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ladoguide_app/core/network/datasources/tracking_remote_data_source.dart';
import 'package:ladoguide_app/core/services/tracking_service.dart';
import '../auth/auth_test_support.dart';

void main() {
  test(
    'analytics does not send without consent and uses documented fields when enabled',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final bodies = <Map<String, dynamic>>[];
      final adapter = FakeAdapter((o, a) {
        bodies.add(Map<String, dynamic>.from(o.data));
        return ok();
      });
      final service = TrackingService(
        TrackingRemoteDataSource(
          Dio(BaseOptions(baseUrl: 'https://fixture.invalid'))
            ..httpClientAdapter = adapter,
        ),
        prefs,
      );
      await service.track('view_location', placeId: '7');
      expect(bodies, isEmpty);
      await prefs.setBool('tracking_consent', true);
      await service.track('view_location', placeId: '7');
      expect(bodies.single['event'], 'view_location');
      expect(bodies.single['location_id'], 7);
      expect(bodies.single['timestamp'], isA<int>());
      await prefs.setBool('tracking_consent', false);
      await service.track('search');
      expect(bodies, hasLength(1));
    },
  );
}
