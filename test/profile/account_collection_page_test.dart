import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'account_test_support.dart';
import 'package:ladoguide_app/di/injection.dart';
import 'package:ladoguide_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ladoguide_app/features/profile/presentation/pages/account_collection_page.dart';
import '../auth/auth_test_support.dart';

void main() {
  setUp(() async => sl.reset());
  tearDown(() async => sl.reset());

  Future<void> mount(WidgetTester tester, AuthFixture fixture) async {
    registerAccountDependencies(fixture.dio);
    await fixture.bloc.restoreSession();
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: fixture.bloc,
        child: const MaterialApp(
          home: AccountCollectionPage(
            collection: 'favorites',
            title: 'Địa điểm đã lưu',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'favorite mutation error preserves item and displays server message',
    (tester) async {
      var reads = 0;
      final fixture = await AuthFixture.create(
        FakeAdapter((options, _) {
          if (options.method == 'DELETE') {
            return jsonResponse(403, {'message': 'Bạn không có quyền xóa.'});
          }
          reads++;
          return jsonResponse(200, {
            'success': true,
            'data': [
              {'id': 12, 'title': 'Hồ Xuân Hương'},
            ],
          });
        }),
      );
      await mount(tester, fixture);
      expect(find.text('Hồ Xuân Hương'), findsOneWidget);
      await tester.ensureVisible(find.text('Bỏ lưu'));
      await tester.tap(find.text('Bỏ lưu'));
      await tester.pumpAndSettle();
      expect(find.text('Bạn không có quyền xóa.'), findsOneWidget);
      expect(find.text('Hồ Xuân Hương'), findsOneWidget);
      expect(reads, 1);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'account pagination and successful removal refresh real collection',
    (tester) async {
      final pages = <int>[];
      var removed = false;
      final fixture = await AuthFixture.create(
        FakeAdapter((options, _) {
          if (options.method == 'DELETE') {
            removed = true;
            return ok();
          }
          final page = options.queryParameters['page'] as int;
          pages.add(page);
          return jsonResponse(200, {
            'success': true,
            'data': {
              'data': removed
                  ? []
                  : [
                      {'id': page, 'title': 'Địa điểm $page'},
                    ],
              'current_page': page,
              'last_page': 2,
            },
          });
        }),
      );
      await mount(tester, fixture);
      await tester.ensureVisible(find.byTooltip('Trang sau'));
      await tester.tap(find.byTooltip('Trang sau'));
      await tester.pumpAndSettle();
      expect(find.text('Địa điểm 2'), findsOneWidget);
      expect(pages, [1, 2]);
      await tester.ensureVisible(find.text('Bỏ lưu'));
      await tester.tap(find.text('Bỏ lưu'));
      await tester.pumpAndSettle();
      expect(pages, [1, 2, 2]);
      expect(find.text('Địa điểm 2'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
