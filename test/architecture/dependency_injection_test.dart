import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ladoguide_app/core/network/datasources/tracking_remote_data_source.dart';
import 'package:ladoguide_app/core/network/dio_client.dart';
import 'package:ladoguide_app/di/injection.dart';
import 'package:ladoguide_app/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:ladoguide_app/features/auth/data/models/auth_request.dart';
import 'package:ladoguide_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ladoguide_app/features/catalog/data/datasources/catalog_remote_data_source.dart';
import 'package:ladoguide_app/features/explore/data/datasources/explore_remote_data_source.dart';
import 'package:ladoguide_app/features/explore/presentation/bloc/explore_bloc.dart';
import 'package:ladoguide_app/features/home/data/datasources/home_remote_data_source.dart';
import 'package:ladoguide_app/features/home/data/datasources/discovery_remote_data_source.dart';
import 'package:ladoguide_app/features/home/presentation/bloc/discovery_bloc.dart';
import 'package:ladoguide_app/features/profile/data/datasources/account_remote_data_source.dart';
import 'package:ladoguide_app/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:ladoguide_app/features/trips/data/datasources/trips_remote_data_source.dart';
import 'package:ladoguide_app/features/trips/presentation/bloc/trips_bloc.dart';
import 'package:ladoguide_app/features/trips/presentation/bloc/trip_detail_bloc.dart';
import '../auth/auth_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    await sl.reset();
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
          (call) async => call.method == 'read' ? 'fixture-token' : null,
        );
    await configureDependencies();
  });
  tearDown(() async {
    await sl.reset();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
          null,
        );
  });

  test(
    'every remote client uses the configured shared Dio and interceptors',
    () async {
      final paths = <String>[];
      final dio = sl<DioClient>().dio;
      expect(identical(dio, sl<Dio>()), isTrue);
      dio.httpClientAdapter = FakeAdapter((options, _) {
        paths.add(options.path);
        expect(options.headers['X-Dependency-Test'], 'shared');
        if (options.path == '/auth/login') return tokens();
        return jsonResponse(200, {'success': true, 'data': []});
      });
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            options.headers['X-Dependency-Test'] = 'shared';
            handler.next(options);
          },
        ),
      );
      await sl<AuthRemoteDataSource>().login(
        const LoginRequest(email: 'test@example.com', password: 'password'),
      );
      await sl<HomeRemoteDataSource>().getFeaturedDestinations();
      await sl<DiscoveryRemoteDataSource>().topics();
      await sl<AccountRemoteDataSource>().profile();
      await sl<CatalogRemoteDataSource>().categories();
      await sl<ExploreRemoteDataSource>().areas();
      await sl<TripsRemoteDataSource>().detail('7');
      await sl<TrackingRemoteDataSource>().track({'event': 'search'});
      expect(paths, hasLength(8));
    },
  );

  test(
    'screen blocs have independent ownership while auth is shared',
    () async {
      expect(identical(sl<AuthBloc>(), sl<AuthBloc>()), isTrue);
      final blocs = [
        sl<DiscoveryBloc>(),
        sl<DiscoveryBloc>(),
        sl<ExploreBloc>(),
        sl<TripsBloc>(),
        sl<TripDetailBloc>(),
        sl<ProfileBloc>(),
      ];
      expect(identical(blocs[0], blocs[1]), isFalse);
      for (final bloc in blocs) {
        await bloc.close();
      }
    },
  );
}
