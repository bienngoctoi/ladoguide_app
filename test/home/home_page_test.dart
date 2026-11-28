import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/features/home/data/datasources/discovery_remote_data_source.dart';
import 'package:ladoguide_app/features/home/data/repositories/discovery_repository_impl.dart';
import 'package:ladoguide_app/features/home/domain/repositories/discovery_repository.dart';
import 'package:ladoguide_app/features/home/presentation/bloc/discovery_bloc.dart';
import 'package:ladoguide_app/core/services/location_service.dart';
import 'package:ladoguide_app/core/services/permission_service.dart';
import 'package:ladoguide_app/core/theme/app_theme.dart';
import 'package:ladoguide_app/di/injection.dart';
import 'package:ladoguide_app/features/home/presentation/pages/home_page.dart';

class _Adapter implements HttpClientAdapter {
  bool offline = false;
  int calls = 0;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
    calls++;
    if (offline) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    }
    return ResponseBody.fromString(
      jsonEncode({'success': true, 'data': []}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  setUpAll(() async {
    final loader = FontLoader('Geist')
      ..addFont(rootBundle.load('assets/fonts/Geist.ttf'));
    await loader.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  setUp(() => sl.reset());
  tearDown(() => sl.reset());
  testWidgets('Home failed feed can retry without hiding navigation or hero', (
    tester,
  ) async {
    final adapter = _Adapter()..offline = true;
    sl.registerSingleton(
      DiscoveryRemoteDataSource(
        Dio(BaseOptions(baseUrl: 'https://fixture.invalid/api'))
          ..httpClientAdapter = adapter,
      ),
    );
    sl.registerSingleton<DiscoveryRepository>(
      DiscoveryRepositoryImpl(
        sl<DiscoveryRemoteDataSource>(),
        LocationService(),
        PermissionService(),
      ),
    );
    sl.registerFactory(() => DiscoveryBloc(sl<DiscoveryRepository>()));
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const HomePage()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Địa điểm & lịch trình\nở Lâm Đồng.'), findsOneWidget);
    final feed = find.text('Thử lại').first;
    for (var i = 0; i < 8 && tester.getCenter(feed).dy > 550; i++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
      await tester.pumpAndSettle();
    }
    adapter.offline = false;
    await tester.tap(find.text('Thử lại').first);
    await tester.pumpAndSettle();
    expect(find.text('Chưa có nội dung'), findsWidgets);
    expect(adapter.calls, greaterThanOrEqualTo(3));
    expect(tester.takeException(), isNull);
  });
  for (final width in [320.0, 390.0, 768.0, 1440.0]) {
    testWidgets('Home fits $width and respects large text', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, width >= 1000 ? 900 : 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      sl.registerSingleton(
        DiscoveryRemoteDataSource(
          Dio(BaseOptions(baseUrl: 'https://fixture.invalid/api'))
            ..httpClientAdapter = _Adapter(),
        ),
      );
      sl.registerSingleton<DiscoveryRepository>(
        DiscoveryRepositoryImpl(
          sl<DiscoveryRemoteDataSource>(),
          LocationService(),
          PermissionService(),
        ),
      );
      sl.registerFactory(() => DiscoveryBloc(sl<DiscoveryRepository>()));
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(width == 320 ? 1.5 : 1)),
            child: child!,
          ),
          home: RepaintBoundary(key: key, child: const HomePage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      if (width != 320) {
        await tester.runAsync(() async {
          final image =
              await (key.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage();
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(
            'docs/qa/home-${width.toInt()}.png',
          ).writeAsBytes(data!.buffer.asUint8List());
          image.dispose();
        });
      }
    });
  }
}
