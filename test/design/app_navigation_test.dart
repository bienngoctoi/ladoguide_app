import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/core/services/location_service.dart';
import 'package:ladoguide_app/core/services/permission_service.dart';
import 'package:ladoguide_app/features/home/data/datasources/discovery_remote_data_source.dart';
import 'package:ladoguide_app/features/home/data/repositories/discovery_repository_impl.dart';
import 'package:ladoguide_app/features/home/domain/repositories/discovery_repository.dart';
import 'package:ladoguide_app/features/home/presentation/bloc/discovery_bloc.dart';
import 'package:ladoguide_app/features/explore/data/datasources/explore_remote_data_source.dart';
import 'package:ladoguide_app/features/explore/data/repositories/explore_repository_impl.dart';
import 'package:ladoguide_app/features/explore/domain/repositories/explore_repository.dart';
import 'package:ladoguide_app/features/explore/presentation/bloc/explore_bloc.dart';
import 'package:ladoguide_app/features/trips/data/datasources/trips_remote_data_source.dart';
import 'package:ladoguide_app/features/trips/data/repositories/trips_repository_impl.dart';
import 'package:ladoguide_app/features/trips/domain/repositories/trips_repository.dart';
import 'package:ladoguide_app/features/trips/presentation/bloc/trips_bloc.dart';
import 'package:ladoguide_app/core/theme/app_theme.dart';
import 'package:ladoguide_app/di/injection.dart';
import 'package:ladoguide_app/features/home/presentation/pages/main_page.dart';
import 'package:ladoguide_app/features/auth/presentation/bloc/auth_bloc.dart';
import '../auth/auth_test_support.dart';

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Geist',
    )..addFont(rootBundle.load('assets/fonts/Geist.ttf'))).load();
  });
  setUp(() => sl.reset());
  tearDown(() => sl.reset());
  for (final width in [320.0, 390.0, 768.0, 1440.0]) {
    testWidgets('Native navigation remains usable at $width', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final fixture = await AuthFixture.create(
        FakeAdapter(
          (options, _) => jsonResponse(200, {'success': true, 'data': []}),
        ),
      );
      sl.registerSingleton<AuthBloc>(fixture.bloc);
      final dio = Dio(BaseOptions(baseUrl: 'https://fixture.invalid/api'))
        ..httpClientAdapter = fixture.adapter;
      addTearDown(() => dio.close(force: true));
      sl.registerSingleton<DiscoveryRepository>(
        DiscoveryRepositoryImpl(
          DiscoveryRemoteDataSource(dio),
          LocationService(),
          PermissionService(),
        ),
      );
      sl.registerFactory(() => DiscoveryBloc(sl<DiscoveryRepository>()));
      sl.registerSingleton<ExploreRepository>(
        ExploreRepositoryImpl(ExploreRemoteDataSource(dio)),
      );
      sl.registerFactory(() => ExploreBloc(sl<ExploreRepository>()));
      sl.registerSingleton<TripsRepository>(
        TripsRepositoryImpl(TripsRemoteDataSource(dio)),
      );
      sl.registerFactory(() => TripsBloc(sl<TripsRepository>()));
      await tester.pumpWidget(
        BlocProvider.value(
          value: fixture.bloc,
          child: MaterialApp(theme: AppTheme.light(), home: const MainPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Khám phá'));
      await tester.pumpAndSettle();
      expect(find.text('Khám phá'), findsWidgets);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Lịch trình'));
      await tester.pumpAndSettle();
      expect(find.text('Hành trình từ cộng đồng'), findsWidgets);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Tài khoản'));
      await tester.pumpAndSettle();
      expect(find.text('Đăng nhập'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
