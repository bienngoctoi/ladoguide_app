import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:ladoguide_app/features/profile/domain/repositories/account_repository.dart';
import 'package:ladoguide_app/features/profile/data/repositories/account_repository_impl.dart';
import 'package:ladoguide_app/features/profile/data/datasources/account_remote_data_source.dart';
import 'package:ladoguide_app/features/profile/presentation/bloc/profile_bloc.dart';
import '../auth/auth_test_support.dart';
import 'package:ladoguide_app/core/services/bottom_sheet_service.dart';
import 'package:ladoguide_app/core/services/navigation_service.dart';
import 'package:ladoguide_app/di/injection.dart';
import 'package:ladoguide_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:ladoguide_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ladoguide_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:ladoguide_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:ladoguide_app/features/profile/presentation/pages/profile_page.dart';

class _Repository implements AuthRepository {
  bool loggedIn = false;
  int logouts = 0;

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
    logouts++;
    loggedIn = false;
  }

  @override
  Future<bool> refreshToken() async => loggedIn;
}

class _LoginSheet extends BottomSheetService {
  _LoginSheet() : super(NavigationService());
  int opens = 0;

  @override
  Future<void> showLoginBottomSheet() async {
    opens++;
  }
}

class _DelayedProfileRepository implements AccountRepository {
  final requests = <Completer<dynamic>>[];
  @override
  Future<dynamic> profile() {
    final completion = Completer<dynamic>();
    requests.add(completion);
    return completion.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TrackedProfileBloc extends ProfileBloc {
  _TrackedProfileBloc(super.repository);
  bool closeRequested = false;
  @override
  Future<void> close() {
    closeRequested = true;
    return super.close();
  }
}

void main() {
  testWidgets(
    'changing session closes profile bloc and discards old response',
    (tester) async {
      await sl.reset();
      addTearDown(sl.reset);
      final repository = _DelayedProfileRepository();
      addTearDown(() {
        for (final completion in repository.requests) {
          if (!completion.isCompleted) completion.complete({'data': {}});
        }
      });
      final profileBlocs = <_TrackedProfileBloc>[];
      sl.registerSingleton<AccountRepository>(repository);
      sl.registerFactory<ProfileBloc>(() {
        final bloc = _TrackedProfileBloc(repository);
        profileBlocs.add(bloc);
        return bloc;
      });
      final auth = AuthBloc(_Repository()..loggedIn = true);
      addTearDown(auth.close);
      await auth.restoreSession();
      await tester.pumpWidget(
        BlocProvider.value(
          value: auth,
          child: const MaterialApp(home: Scaffold(body: ProfilePage())),
        ),
      );
      await tester.pump();
      expect(repository.requests, hasLength(1));
      final loggedOut = auth.stream.firstWhere(
        (state) => state.status == AuthStatus.unauthenticated,
      );
      auth.add(AuthLogoutRequested());
      await loggedOut;
      final loggedIn = auth.stream.firstWhere(
        (state) => state.status == AuthStatus.authenticated,
      );
      auth.add(const AuthLoginRequested('other@example.com', 'password'));
      await loggedIn;
      await tester.pump();
      await tester.pump();
      expect(repository.requests, hasLength(2));
      repository.requests.last.complete({
        'data': {'name': 'Current profile'},
      });
      await tester.pumpAndSettle();
      repository.requests.first.complete({
        'data': {'name': 'Old profile'},
      });
      await tester.pumpAndSettle();
      expect(find.text('Current profile'), findsOneWidget);
      expect(find.text('Old profile'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(profileBlocs.every((bloc) => bloc.closeRequested), isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Profile follows guest, authenticated and logged-out states', (
    tester,
  ) async {
    await sl.reset();
    addTearDown(sl.reset);
    var calls = 0;
    final dio = Dio(BaseOptions(baseUrl: 'https://fixture.invalid/api'));
    dio.httpClientAdapter = FakeAdapter((options, _) {
      calls++;
      return jsonResponse(200, {
        'success': true,
        'data': {'name': 'Minh', 'username': 'minh_travel'},
      });
    });
    addTearDown(() => dio.close(force: true));
    sl.registerSingleton<AccountRepository>(
      AccountRepositoryImpl(AccountRemoteDataSource(dio)),
    );
    sl.registerFactory(() => ProfileBloc(sl<AccountRepository>()));
    final sheet = _LoginSheet();
    sl.registerSingleton<BottomSheetService>(sheet);
    final repository = _Repository();
    final bloc = AuthBloc(repository);
    addTearDown(bloc.close);

    await tester.pumpWidget(
      BlocProvider.value(
        value: bloc,
        child: const MaterialApp(home: Scaffold(body: ProfilePage())),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Đăng nhập để tiếp tục'), findsOneWidget);
    expect(find.text('Đăng xuất'), findsNothing);
    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();
    expect(sheet.opens, 1);

    repository.loggedIn = true;
    await bloc.restoreSession();
    await tester.pumpAndSettle();
    expect(find.text('Minh'), findsOneWidget);
    expect(calls, 1);
    expect(find.text('Đăng nhập để tiếp tục'), findsNothing);
    expect(find.text('Đăng nhập'), findsNothing);
    await tester.tap(find.byTooltip('Đăng xuất'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xác nhận'));
    await tester.pumpAndSettle();
    expect(repository.logouts, 1);
    expect(find.text('Đăng nhập để tiếp tục'), findsOneWidget);
    expect(find.text('Đăng xuất'), findsNothing);
  });
}
