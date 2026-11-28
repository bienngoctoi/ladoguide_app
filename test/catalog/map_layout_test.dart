import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:ladoguide_app/di/injection.dart';
import 'package:ladoguide_app/features/catalog/presentation/pages/map_page.dart';

class OfflineTiles extends TileProvider {
  @override
  ImageProvider getImage(
    TileCoordinates coordinates,
    TileLayer options,
  ) => MemoryImage(
    base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jm1sAAAAASUVORK5CYII=',
    ),
  );
}

class MapApi implements CatalogRepository {
  int areaCalls = 0;
  @override
  Future<dynamic> mapPlaces(Map<String, dynamic> query) async {
    areaCalls++;
    return {'data': []};
  }

  @override
  Future<dynamic> mapClusters(Map<String, dynamic> query) async => {'data': []};
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  tearDown(() async {
    await sl.reset();
  });
  testWidgets(
    'map stays attached after list toggle at narrow width and large text',
    (tester) async {
      final api = MapApi();
      sl.registerSingleton<CatalogRepository>(api);
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!,
          ),
          home: MapPage(
            tileProvider: OfflineTiles(),
            initialPlace: const {
              'id': 7,
              'title': 'Một địa điểm có tên rất dài trên bản đồ',
              'lat': 11.94,
              'lng': 108.45,
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final originalMap = tester.state(find.byType(FlutterMap));
      await tester.tap(find.byTooltip('Hiển thị danh sách dễ đọc'));
      await tester.pumpAndSettle();
      expect(find.byType(FlutterMap, skipOffstage: false), findsOneWidget);
      await tester.tap(find.byTooltip('Hiển thị bản đồ'));
      await tester.pumpAndSettle();
      expect(
        identical(tester.state(find.byType(FlutterMap)), originalMap),
        isTrue,
      );
      await tester.tap(find.text('Tìm trong khu vực này'));
      await tester.pumpAndSettle();
      expect(api.areaCalls, 2);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
