import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:ladoguide_app/features/auth/presentation/bloc/auth_state.dart';
import 'auth_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'registration sends confirmed password unchanged and creates session',
    () async {
      final fixture = await AuthFixture.create(
        FakeAdapter((options, _) {
          expect(options.path, '/auth/register');
          expect(options.extra['skipAuthRecovery'], isTrue);
          expect(options.data, {
            'name': 'Minh',
            'email': 'minh@example.com',
            'password': '  secret-password  ',
            'password_confirmation': '  secret-password  ',
            'username': 'minh_travel',
          });
          return tokens();
        }),
      );
      final authenticated = fixture.bloc.stream.firstWhere(
        (state) => state.status == AuthStatus.authenticated,
      );
      fixture.bloc.add(
        const AuthRegisterRequested(
          name: 'Minh',
          email: 'minh@example.com',
          password: '  secret-password  ',
          passwordConfirmation: '  secret-password  ',
          username: 'minh_travel',
        ),
      );
      expect((await settles(authenticated)).email, 'minh@example.com');
      expect(await fixture.repository.isLoggedIn(), isTrue);
    },
  );
  test(
    'Google exchanges OAuth access_token, never an ID token, for app session',
    () async {
      final fixture = await AuthFixture.create(
        FakeAdapter((options, _) {
          expect(options.path, '/auth/google');
          expect(options.data, {'access_token': 'oauth-access'});
          expect(options.extra['skipAuthRecovery'], isTrue);
          return tokens();
        }),
      );
      final authenticated = fixture.bloc.stream.firstWhere(
        (state) => state.status == AuthStatus.authenticated,
      );
      fixture.bloc.add(
        const AuthGoogleLoginRequested('oauth-access', 'minh@example.com'),
      );
      await settles(authenticated);
      expect(fixture.storage.access, 'new-access');
    },
  );
  test(
    'registration validation401 fails promptly without reopening login',
    () async {
      final fixture = await AuthFixture.create(
        FakeAdapter((_, _) => unauthorized()),
      );
      final failed = fixture.bloc.stream.firstWhere(
        (state) => state.status == AuthStatus.failure,
      );
      fixture.bloc.add(
        const AuthRegisterRequested(
          name: 'Minh',
          email: 'minh@example.com',
          password: 'password',
          passwordConfirmation: 'password',
        ),
      );
      await settles(failed);
      expect(fixture.sheet.calls, 0);
      expect(fixture.storage.access, isNull);
    },
  );
  test('late registration cannot restore session after logout', () async {
    final started = Completer<void>();
    final release = Completer<void>();
    final fixture = await AuthFixture.create(
      FakeAdapter((options, _) async {
        if (options.path == '/auth/register') {
          started.complete();
          await release.future;
          return tokens();
        }
        return ok();
      }),
    );
    fixture.bloc.add(
      const AuthRegisterRequested(
        name: 'Minh',
        email: 'minh@example.com',
        password: 'password',
        passwordConfirmation: 'password',
      ),
    );
    await settles(started.future);
    final loggedOut = fixture.bloc.stream.firstWhere(
      (state) => state.status == AuthStatus.unauthenticated,
    );
    fixture.bloc.add(AuthLogoutRequested());
    await settles(loggedOut);
    await settles(fixture.repository.clearSession());
    release.complete();
    await settles(fixture.bloc.close());
    expect(fixture.bloc.state.status, AuthStatus.unauthenticated);
    expect(fixture.storage.access, isNull);
  });
}
