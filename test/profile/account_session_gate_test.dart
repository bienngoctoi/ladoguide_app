import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ladoguide_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:ladoguide_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:ladoguide_app/features/auth/presentation/widgets/login_bottom_sheet.dart';
import 'package:ladoguide_app/features/profile/presentation/pages/profile_edit_page.dart';
import '../auth/auth_test_support.dart';
import 'account_test_support.dart';
import 'package:ladoguide_app/di/injection.dart';

void main() {
  setUp(() => sl.reset());
  tearDown(() => sl.reset());
  testWidgets(
    'profile from account A cannot be edited after login to account B',
    (tester) async {
      final fixture = await AuthFixture.create(FakeAdapter((_, _) => tokens()));
      registerAccountDependencies(fixture.dio);
      await fixture.bloc.restoreSession();
      await tester.pumpWidget(
        BlocProvider<AuthBloc>.value(
          value: fixture.bloc,
          child: const MaterialApp(
            home: ProfileEditPage(
              profile: {'name': 'Account A', 'username': 'account_a'},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Account A'), findsOneWidget);
      final loggedOut = fixture.bloc.stream.firstWhere(
        (state) => state.status == AuthStatus.unauthenticated,
      );
      fixture.bloc.add(AuthLogoutRequested());
      await loggedOut;
      await tester.pumpAndSettle();
      expect(find.text('Account A'), findsNothing);
      final loggedIn = fixture.bloc.stream.firstWhere(
        (state) => state.status == AuthStatus.authenticated,
      );
      fixture.bloc.add(
        const AuthLoginRequested('account_b@example.com', 'password'),
      );
      await tester.pumpAndSettle();
      await loggedIn;
      await tester.pumpAndSettle();
      expect(find.text('Phiên tài khoản đã thay đổi'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      expect(find.text('Lưu hồ sơ'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'login and registration fit 320px with large text without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final fixture = await AuthFixture.create(
        FakeAdapter((_, _) => unauthorized()),
      );
      await tester.pumpWidget(
        BlocProvider<AuthBloc>.value(
          value: fixture.bloc,
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!,
            ),
            home: const Scaffold(body: LoginBottomSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Chưa có tài khoản? Đăng ký'));
      await tester.tap(find.text('Chưa có tài khoản? Đăng ký'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Họ và tên'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('profile editor fits 320px with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final fixture = await AuthFixture.create(FakeAdapter((_, _) => tokens()));
    registerAccountDependencies(fixture.dio);
    await fixture.bloc.restoreSession();
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: fixture.bloc,
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.5)),
            child: child!,
          ),
          home: const ProfileEditPage(
            profile: {'name': 'Nguyễn Văn Minh', 'username': 'minh_travel'},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Lưu hồ sơ'),
      400,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
