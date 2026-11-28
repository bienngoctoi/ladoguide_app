import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/features/explore/domain/entities/explore_page_result.dart';
import 'package:ladoguide_app/features/explore/domain/repositories/explore_repository.dart';
import 'package:ladoguide_app/features/explore/presentation/bloc/explore_bloc.dart';
import 'package:ladoguide_app/di/injection.dart';
import 'package:ladoguide_app/features/explore/presentation/pages/explore_page.dart';

class ExploreApi implements ExploreRepository {
  final calls = <(String, Map<String, dynamic>)>[];
  Completer<dynamic>? oldResult;
  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async {
    calls.add((path, query ?? {}));
    if (path.startsWith('/taxonomy/')) return {'data': []};
    if (path == '/search/suggestions') {
      return {
        'data': [
          {'title': '${query?['q']} gợi ý'},
        ],
      };
    }
    if (query?['q'] == 'cũ') return oldResult!.future;
    return {
      'data': [
        {
          'id': query?['page'] == 2 ? 2 : 1,
          'title':
              query?['q'] ??
              (query?['page'] == 2
                  ? 'Địa điểm trang hai'
                  : 'Địa điểm trang một'),
        },
      ],
      'meta': {'last_page': 2},
    };
  }

  @override
  Future<ExplorePageResult> search(Map<String, dynamic> query) async {
    final raw = await get('/search/advanced', query: query) as Map;
    return ExplorePageResult(
      places: (raw['data'] as List).cast<Map<String, dynamic>>(),
      hasMore:
          (query['page'] as int) <
          ((raw['meta'] as Map?)?['last_page'] as int? ?? 1),
    );
  }

  @override
  Future<List<Map<String, dynamic>>> suggestions(String keyword) async =>
      ((await get('/search/suggestions', query: {'q': keyword}))['data']
              as List)
          .cast<Map<String, dynamic>>();
  @override
  Future<List<Map<String, dynamic>>> areas() async {
    await get('/taxonomy/areas');
    return [];
  }

  @override
  Future<List<Map<String, dynamic>>> types() async {
    await get('/taxonomy/types');
    return [];
  }

  @override
  Future<List<Map<String, dynamic>>> vibes() async {
    await get('/taxonomy/vibes');
    return [];
  }
}

void main() {
  late ExploreApi api;
  setUp(() async {
    await sl.reset();
    api = ExploreApi();
    sl.registerSingleton<ExploreRepository>(api);
    sl.registerFactory(() => ExploreBloc(sl<ExploreRepository>()));
  });
  tearDown(() async {
    await sl.reset();
  });
  Widget app() => const MaterialApp(home: ExplorePage());

  testWidgets(
    'debounces suggestions and search, keeps controller and respects system inset',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.padding = FakeViewPadding(top: 48);
      tester.view.viewPadding = FakeViewPadding(top: 48);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Khám phá')).dy,
        greaterThanOrEqualTo(48),
      );
      final controller = tester
          .widget<TextField>(find.byType(TextField).first)
          .controller;
      await tester.enterText(find.byType(TextField).first, 'Đà');
      await tester.pump(const Duration(milliseconds: 200));
      await tester.enterText(find.byType(TextField).first, 'Đà Lạt');
      await tester.pump(const Duration(milliseconds: 399));
      expect(api.calls.where((c) => c.$1 == '/search/suggestions'), isEmpty);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pumpAndSettle();
      expect(
        api.calls.where((c) => c.$1 == '/search/suggestions').single.$2['q'],
        'Đà Lạt',
      );
      expect(
        api.calls.where((c) => c.$1 == '/search/advanced').last.$2['q'],
        'Đà Lạt',
      );
      await tester.pumpWidget(app());
      expect(
        identical(
          tester.widget<TextField>(find.byType(TextField).first).controller,
          controller,
        ),
        isTrue,
      );
      expect(controller!.text, 'Đà Lạt');
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('ignores an older search and appends the next real page', (
    tester,
  ) async {
    api.oldResult = Completer<dynamic>();
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'cũ');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    await tester.enterText(find.byType(TextField).first, 'mới');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    api.oldResult!.complete({
      'data': [
        {'id': 9, 'title': 'Kết quả cũ'},
      ],
    });
    await tester.pumpAndSettle();
    expect(find.text('Kết quả cũ'), findsNothing);
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Xem thêm địa điểm'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Xem thêm địa điểm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xem thêm địa điểm'));
    await tester.pumpAndSettle();
    expect(
      api.calls.where((c) => c.$1 == '/search/advanced').last.$2['page'],
      2,
    );
    expect(
      api.calls.where((c) => c.$1 == '/search/advanced').last.$2['q'],
      'mới',
    );
    expect(find.text('Xem thêm địa điểm'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
