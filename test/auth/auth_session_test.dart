import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/features/auth/data/models/auth_token_model.dart';
import 'package:ladoguide_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:ladoguide_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:ladoguide_app/features/auth/presentation/bloc/auth_state.dart';

import 'auth_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('logout clears local session even when server returns 500', () async {
    final fixture = await AuthFixture.create(
      FakeAdapter((options, _) {
        expect(options.path, '/auth/logout');
        expect(options.headers['Authorization'], 'Bearer expired-access');
        expect(options.data['refresh_token'], 'old-refresh');
        return jsonResponse(500, {'message': 'Unavailable'});
      }),
    );
    await settles(fixture.repository.logout());
    expect(fixture.storage.access, isNull);
    expect(fixture.storage.refresh, isNull);
    expect(await fixture.repository.isLoggedIn(), isFalse);
  });

  test(
    'Bloc logout reaches unauthenticated state when revocation fails',
    () async {
      final fixture = await AuthFixture.create(
        FakeAdapter((_, __) => jsonResponse(500, {'message': 'Unavailable'})),
      );
      await fixture.bloc.restoreSession();
      final loggedOut = fixture.bloc.stream.firstWhere(
        (state) => state.status == AuthStatus.unauthenticated,
      );
      fixture.bloc.add(AuthLogoutRequested());
      await settles(loggedOut);
      await settles(fixture.bloc.close());
      expect(fixture.bloc.state.status, AuthStatus.unauthenticated);
      expect(fixture.storage.access, isNull);
      expect(fixture.storage.refresh, isNull);
    },
  );

  test('logout clears local session when server connection fails', () async {
    final fixture = await AuthFixture.create(
      FakeAdapter((_, __) => throw StateError('Offline')),
    );
    await settles(fixture.repository.logout());
    expect(fixture.storage.access, isNull);
    expect(fixture.storage.refresh, isNull);
    expect(await fixture.repository.isLoggedIn(), isFalse);
  });

  test('late refresh cannot restore tokens after logout', () async {
    final started = Completer<void>();
    final release = Completer<void>();
    final fixture = await AuthFixture.create(
      FakeAdapter((options, _) async {
        if (options.path == '/auth/refresh') {
          started.complete();
          await release.future;
          return tokens();
        }
        return ok();
      }),
    );
    final refreshing = fixture.repository.refreshToken();
    final rejected = expectLater(
      settles(refreshing),
      throwsA(isA<SessionChangedException>()),
    );
    await settles(started.future);
    await settles(fixture.repository.logout());
    release.complete();
    await rejected;
    expect(fixture.storage.access, isNull);
    expect(fixture.storage.refresh, isNull);
    expect(await fixture.repository.isLoggedIn(), isFalse);
  });

  test('late login cannot authenticate Bloc or storage after logout', () async {
    final started = Completer<void>();
    final release = Completer<void>();
    final fixture = await AuthFixture.create(
      FakeAdapter((options, _) async {
        if (options.path == '/auth/login') {
          started.complete();
          await release.future;
          return tokens();
        }
        return ok();
      }),
    );
    fixture.bloc.add(
      const AuthLoginRequested('traveler@example.com', 'password'),
    );
    await settles(started.future);
    final loggedOut = fixture.bloc.stream.firstWhere(
      (state) => state.status == AuthStatus.unauthenticated,
    );
    fixture.bloc.add(AuthLogoutRequested());
    await settles(loggedOut);
    await settles(fixture.repository.clearSession());
    release.complete();
    // close drains active Bloc handlers and lets the late login settle.
    await settles(fixture.bloc.close());
    expect(fixture.bloc.state.status, AuthStatus.unauthenticated);
    expect(fixture.storage.access, isNull);
    expect(fixture.storage.refresh, isNull);
  });

  test(
    'malformed token response never creates an authenticated session',
    () async {
      final fixture = await AuthFixture.create(
        FakeAdapter(
          (_, __) => jsonResponse(200, {
            'success': true,
            'data': {'access_token': ' ', 'refresh_token': 'refresh'},
          }),
        ),
      );
      final failed = fixture.bloc.stream.firstWhere(
        (state) => state.status == AuthStatus.failure,
      );
      fixture.bloc.add(
        const AuthLoginRequested('traveler@example.com', 'password'),
      );
      await settles(failed);
      expect(fixture.storage.access, isNull);
      expect(fixture.storage.refresh, isNull);
      expect(await fixture.repository.isLoggedIn(), isFalse);
    },
  );

  test(
    'business failure is not accepted even when response has tokens',
    () async {
      final fixture = await AuthFixture.create(
        FakeAdapter(
          (_, __) => jsonResponse(200, {
            'success': false,
            'data': {'access_token': 'access', 'refresh_token': 'refresh'},
          }),
        ),
      );
      await expectLater(
        settles(
          fixture.repository.login(
            email: 'traveler@example.com',
            password: 'password',
          ),
        ),
        throwsA(isA<Exception>()),
      );
      expect(await fixture.repository.isLoggedIn(), isFalse);
      expect(fixture.storage.access, isNull);
    },
  );

  test(
    'partial token storage failure rolls back and login stays failed',
    () async {
      final fixture = await AuthFixture.create(
        FakeAdapter((_, __) => tokens()),
      );
      fixture.storage.failSave = true;
      final failed = fixture.bloc.stream.firstWhere(
        (state) => state.status == AuthStatus.failure,
      );
      fixture.bloc.add(
        const AuthLoginRequested('traveler@example.com', 'password'),
      );
      await settles(failed);
      expect(await fixture.repository.isLoggedIn(), isFalse);
      expect(fixture.storage.access, isNull);
      expect(fixture.storage.refresh, isNull);
    },
  );

  test(
    'startup storage read and delete failure leaves unauthenticated state',
    () async {
      final fixture = await AuthFixture.create(FakeAdapter((_, __) => ok()));
      fixture.storage.failRead = true;
      fixture.storage.failClear = true;
      expect(await settles(fixture.bloc.restoreSession()), isFalse);
      expect(fixture.bloc.state.status, AuthStatus.unauthenticated);
      expect(fixture.bloc.state.message, isNotEmpty);
      expect(await fixture.repository.isLoggedIn(), isFalse);
    },
  );

  test(
    'token model rejects missing, blank, non-string tokens and unsupported type',
    () {
      for (final data in <Map<String, dynamic>>[
        {},
        {'access_token': 'access'},
        {'access_token': 'access', 'refresh_token': ''},
        {'access_token': 123, 'refresh_token': 'refresh'},
        {
          'access_token': 'access',
          'refresh_token': 'refresh',
          'token_type': 'Basic',
        },
      ]) {
        expect(() => AuthTokenModel.fromJson(data), throwsFormatException);
      }
      expect(
        AuthTokenModel.fromJson({
          'access_token': 'access',
          'refresh_token': 'refresh',
        }).tokenType,
        'Bearer',
      );
    },
  );

  test(
    'login sends password unchanged and exposes email only after success',
    () async {
      final fixture = await AuthFixture.create(
        FakeAdapter((options, _) {
          expect(options.data['password'], ' secret ');
          return tokens();
        }),
      );
      final authenticated = fixture.bloc.stream.firstWhere(
        (state) => state.status == AuthStatus.authenticated,
      );
      fixture.bloc.add(
        const AuthLoginRequested('traveler@example.com', ' secret '),
      );
      expect((await settles(authenticated)).email, 'traveler@example.com');
    },
  );
}
