import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:ladoguide_app/core/services/bottom_sheet_service.dart';
import 'package:ladoguide_app/core/services/navigation_service.dart';
import 'package:ladoguide_app/di/injection.dart';
import 'package:ladoguide_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:ladoguide_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ladoguide_app/features/home/domain/entities/destination.dart';
import 'package:ladoguide_app/features/home/domain/repositories/home_repository.dart';
import 'package:ladoguide_app/features/home/presentation/bloc/home_bloc.dart';
import 'package:ladoguide_app/features/home/presentation/pages/home_page.dart';
import 'package:ladoguide_app/features/home/presentation/pages/main_page.dart';

class _HomeRepository implements HomeRepository {
  Future<List<Destination>> Function() load = () async => [];
  int requests = 0;

  @override
  Future<List<Destination>> getFeaturedDestinations() {
    requests++;
    return load();
  }
}

class _AuthRepository implements AuthRepository {
  bool loggedIn = false;

  @override
  Future<bool> isLoggedIn() async => loggedIn;

  @override
  Future<void> clearSession() async {
    loggedIn = false;
  }

  @override
  Future<void> login({required String email, required String password}) async {
    loggedIn = true;
  }

  @override
  Future<void> logout() async {
    loggedIn = false;
  }

  @override
  Future<bool> refreshToken() async => loggedIn;
}

class _LoginSheet extends BottomSheetService {
  _LoginSheet(this.onOpen) : super(NavigationService());

  final Future<void> Function() onOpen;
  int opens = 0;

  @override
  Future<void> showLoginBottomSheet() {
    opens++;
    return onOpen();
  }
}

void main() {
  setUp(() async => sl.reset());
  tearDown(() async => sl.reset());

  testWidgets('error and empty states both allow retry and pull refresh', (
    tester,
  ) async {
    final repository = _HomeRepository()
      ..load = () async => throw Exception('Offline');
    sl.registerFactory(() => HomeBloc(repository));

    await tester.pumpWidget(const MaterialApp(home: HomePage()));
    await tester.pumpAndSettle();
    expect(find.text('Không tải được dữ liệu Home'), findsOneWidget);

    repository.load = () async => [];
    await tester.tap(find.text('Tải lại'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa có dữ liệu điểm đến'), findsOneWidget);
    expect(find.text('Tải lại'), findsOneWidget);

    repository.load = () async => [const Destination(id: 1, name: 'Đà Lạt')];
    await tester.drag(find.byType(ListView), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(repository.requests, 3);
    expect(find.text('Đà Lạt'), findsOneWidget);
    expect(find.text('Chưa có đánh giá'), findsOneWidget);
    expect(find.text('Chưa có thông tin giá'), findsOneWidget);
    expect(find.text('Lịch trình nổi bật'), findsNothing);
    expect(find.text('Cẩm nang du lịch'), findsNothing);
    expect(find.text('4.5'), findsNothing);
  });

  testWidgets('refresh errors keep loaded cards and search text', (
    tester,
  ) async {
    final repository = _HomeRepository()
      ..load = () async => [const Destination(id: 1, name: 'Đà Lạt')];
    sl.registerFactory(() => HomeBloc(repository));

    await tester.pumpWidget(const MaterialApp(home: HomePage()));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Đà');
    await tester.pump();

    repository.load = () async => throw Exception('Offline');
    final completion = tester
        .state<RefreshIndicatorState>(find.byType(RefreshIndicator))
        .show();
    await tester.pumpAndSettle();
    await completion;

    expect(find.text('Đà Lạt'), findsOneWidget);
    expect(find.textContaining('Đang hiển thị dữ liệu đã tải'), findsOneWidget);
    final field = tester.widget<TextFormField>(find.byType(TextFormField));
    expect(field.controller!.text, 'Đà');
  });

  testWidgets('Booking waits for login and selects its real tab', (
    tester,
  ) async {
    final homeRepository = _HomeRepository();
    sl.registerFactory(() => HomeBloc(homeRepository));
    final authRepository = _AuthRepository();
    final authBloc = AuthBloc(authRepository);
    addTearDown(authBloc.close);
    final sheet = _LoginSheet(() async {
      authRepository.loggedIn = true;
      await authBloc.restoreSession();
    });
    sl.registerSingleton<BottomSheetService>(sheet);

    await tester.pumpWidget(
      BlocProvider.value(
        value: authBloc,
        child: const MaterialApp(home: MainPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<GNav>(find.byType(GNav)).selectedIndex, 0);

    await tester.tap(find.byTooltip('Mở Booking'));
    await tester.pumpAndSettle();
    expect(sheet.opens, 1);
    expect(tester.widget<GNav>(find.byType(GNav)).selectedIndex, 2);
    expect(
      find.text(
        'Booking history và tạo booking sẽ triển khai ở bước tiếp theo.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('canceling login keeps Home selected', (tester) async {
    sl.registerFactory(() => HomeBloc(_HomeRepository()));
    final authBloc = AuthBloc(_AuthRepository());
    addTearDown(authBloc.close);
    final sheet = _LoginSheet(() async {});
    sl.registerSingleton<BottomSheetService>(sheet);

    await tester.pumpWidget(
      BlocProvider.value(
        value: authBloc,
        child: const MaterialApp(home: MainPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Mở Booking'));
    await tester.pumpAndSettle();

    expect(sheet.opens, 1);
    expect(tester.widget<GNav>(find.byType(GNav)).selectedIndex, 0);
  });
}
