import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:ladoguide_app/core/services/bottom_sheet_service.dart';
import 'package:ladoguide_app/di/injection.dart';
import 'package:ladoguide_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ladoguide_app/features/catalog/presentation/helpers/catalog_helpers.dart';
import 'package:ladoguide_app/features/catalog/presentation/pages/map_page.dart';
import 'package:ladoguide_app/features/catalog/presentation/pages/place_detail_page.dart';
import 'package:ladoguide_app/features/catalog/presentation/pages/review_pages.dart';
import '../auth/auth_test_support.dart';

class CatalogApi implements CatalogRepository {
  bool failWrite = true;
  final writes = <(String, dynamic)>[];
  @override
  Future<dynamic> place(String id) async => {
    'data': {'id': 7, 'title': 'Đồi trà', 'description': 'Một nơi yên tĩnh.'},
  };
  @override
  Future<dynamic> favorites(Map<String, dynamic> query) async => {'data': []};
  @override
  Future<dynamic> vibes() async => {'data': []};
  @override
  Future<dynamic> addFavorite(Map<String, dynamic> data) async {
    writes.add(('/user/favorites', data));
    if (failWrite) throw const FormatException('write failed');
    return {'success': true, 'data': {}};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  tearDown(() async {
    await sl.reset();
  });
  test('nested pagination metadata and map geometry retain real data only', () {
    expect(
      hasNextPage(
        {
          'data': {'data': [], 'last_page': 3},
        },
        2,
        12,
      ),
      isTrue,
    );
    expect(
      hasNextPage(
        {
          'data': [],
          'meta': {'last_page': 2},
        },
        2,
        12,
      ),
      isFalse,
    );
    expect(
      placeCoordinates({'lat': '11.94', 'lng': '108.45'})!.latitude,
      11.94,
    );
    expect(placeCoordinates({'lat': 190, 'lng': 108}), isNull);
    final route = routeCoordinates({
      'data': {
        'routes': [
          {
            'geometry': {
              'coordinates': [
                [108.4, 11.9],
                [108.5, 12.0],
              ],
            },
          },
        ],
      },
    });
    expect(route.length, 2);
    expect(route.first.latitude, 11.9);
    expect(route.last.longitude, 108.5);
    expect(
      routeCoordinates({
        'data': {'geometry': 'encoded-but-unsupported'},
      }),
      isEmpty,
    );
    expect(
      mapPlaces({
        'data': {
          'features': [
            {
              'properties': {'id': 3, 'name': 'Hồ'},
              'geometry': {
                'coordinates': [108.5, 12.0],
              },
            },
          ],
        },
      }).single['id'],
      3,
    );
  });

  testWidgets('favorite changes only after server success', (tester) async {
    final fixture = await AuthFixture.create(
      FakeAdapter((_, __) => ok()),
      startCoordinator: false,
    );
    await fixture.bloc.restoreSession();
    final api = CatalogApi();
    sl.registerSingleton<CatalogRepository>(api);
    sl.registerSingleton<AuthBloc>(fixture.bloc);
    sl.registerSingleton<BottomSheetService>(fixture.sheet);
    await tester.pumpWidget(const MaterialApp(home: PlaceDetailPage(id: '7')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu địa điểm'));
    await tester.pumpAndSettle();
    expect(api.writes.single.$1, '/user/favorites');
    expect(api.writes.single.$2['place_id'], 7);
    expect(find.text('Đã lưu địa điểm'), findsNothing);
    api.failWrite = false;
    await tester.tap(find.text('Lưu địa điểm'));
    await tester.pumpAndSettle();
    expect(find.text('Đã lưu địa điểm'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('cancelled login never submits a review', (tester) async {
    final fixture = await AuthFixture.create(
      FakeAdapter((_, __) => ok()),
      startCoordinator: false,
    );
    final api = CatalogApi();
    sl.registerSingleton<CatalogRepository>(api);
    sl.registerSingleton<AuthBloc>(fixture.bloc);
    sl.registerSingleton<BottomSheetService>(fixture.sheet);
    await tester.pumpWidget(
      const MaterialApp(home: ReviewEditorPage(placeId: '7')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Trải nghiệm đáng nhớ.');
    await tester.tap(find.text('Gửi đánh giá'));
    await tester.pumpAndSettle();
    expect(fixture.sheet.calls, 1);
    expect(api.writes, isEmpty);
    expect(find.text('Gửi đánh giá'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
