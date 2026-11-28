import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/core/base/app_exception.dart';
import 'package:ladoguide_app/di/injection.dart';
import 'package:ladoguide_app/features/home/domain/repositories/discovery_repository.dart';
import 'package:ladoguide_app/features/home/presentation/bloc/discovery_bloc.dart';
import 'package:ladoguide_app/features/home/presentation/pages/discovery_pages.dart';
import 'package:ladoguide_app/features/home/presentation/pages/weather_page.dart';

class _Repository extends Fake implements DiscoveryRepository {
  int topicCalls = 0, weatherCalls = 0;
  bool failNextPage = false;
  @override
  Future<dynamic> topicPlaces(String group, dynamic id, int page) async {
    if (page == 2 && failNextPage) throw AppException('Tải thêm thất bại');
    return {
      'data': [
        {'id': page, 'title': 'Điểm $page'},
      ],
      'meta': {'last_page': 2},
    };
  }

  String? searched;
  @override
  Future<dynamic> topics() async {
    topicCalls++;
    return {
      'data': {
        'areas': [
          {'id': 1, 'name': 'Đà Lạt'},
        ],
      },
    };
  }

  @override
  Future<dynamic> search(String keyword) async {
    searched = keyword;
    return {
      'data': {
        'places': [
          {'id': 1, 'title': keyword},
        ],
      },
    };
  }

  @override
  Future<dynamic> weather({String? placeId}) async {
    weatherCalls++;
    if (weatherCalls == 1) throw AppException('Thử lại thời tiết');
    return {
      'data': {'temperature': 22},
    };
  }
}

void main() {
  late _Repository repository;
  setUp(() async {
    await sl.reset();
    repository = _Repository();
    sl.registerSingleton<DiscoveryRepository>(repository);
    sl.registerFactory(() => DiscoveryBloc(repository));
  });
  tearDown(() => sl.reset());

  testWidgets(
    'global search debounces and clears pending loading on empty input',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: GlobalSearchPage()));
      await tester.enterText(find.byType(TextField), 'đồi');
      await tester.pump(const Duration(milliseconds: 399));
      expect(repository.searched, isNull);
      await tester.pump(const Duration(milliseconds: 2));
      await tester.pumpAndSettle();
      expect(repository.searched, 'đồi');
      expect(find.text('đồi'), findsWidgets);
      await tester.enterText(find.byType(TextField), '');
      await tester.pumpAndSettle();
      expect(find.text('Tìm một nơi, một câu chuyện'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    },
  );

  testWidgets(
    'topic directory retains pull to refresh after moving requests into bloc',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: TopicDirectoryPage()));
      await tester.pumpAndSettle();
      expect(find.text('Đà Lạt'), findsOneWidget);
      expect(repository.topicCalls, 1);
      await tester.drag(find.byType(ListView), const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(repository.topicCalls, 2);
    },
  );

  testWidgets('topic page keeps loaded cards when loading more fails', (
    tester,
  ) async {
    repository.failNextPage = true;
    await tester.pumpWidget(
      const MaterialApp(
        home: TopicPlacesPage(
          group: 'areas',
          topic: {'id': 7, 'name': 'Khu vực'},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Điểm 1'), findsOneWidget);
    await tester.tap(find.text('Xem thêm địa điểm'));
    await tester.pumpAndSettle();
    expect(find.text('Điểm 1'), findsOneWidget);
    expect(find.text('Tải thêm thất bại'), findsOneWidget);
    repository.failNextPage = false;
    await tester.ensureVisible(find.text('Thử lại'));
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Điểm 1'), findsOneWidget);
    expect(find.text('Điểm 2'), findsOneWidget);
  });

  testWidgets('weather errors retry through the feature bloc', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: WeatherPage(placeId: '7')));
    await tester.pumpAndSettle();
    expect(find.text('Thử lại thời tiết'), findsOneWidget);
    await tester.tap(find.text('Xem thời tiết'));
    await tester.pumpAndSettle();
    expect(repository.weatherCalls, 2);
    expect(find.text('22'), findsOneWidget);
    expect(find.text('Thử lại thời tiết'), findsNothing);
  });
}
