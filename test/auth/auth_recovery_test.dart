import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/core/network/auth_event_bus.dart';
import 'package:ladoguide_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:ladoguide_app/features/auth/presentation/bloc/auth_state.dart';

import 'auth_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('concurrent 401s share refresh and every request completes', () async {
    final started = Completer<void>();
    final release = Completer<void>();
    final fixture = await AuthFixture.create(
      FakeAdapter((options, attempt) async {
        if (options.path == '/auth/refresh') {
          started.complete();
          await release.future;
          return tokens();
        }
        return options.headers['Authorization'] == 'Bearer new-access'
            ? ok()
            : unauthorized();
      }),
    );
    final second401 = fixture.bus.onUnauthorized.firstWhere(
      (request) => request.requestOptions.path == '/second',
    );
    final first = fixture.network.get<dynamic>('/first');
    await settles(started.future);
    final second = fixture.network.get<dynamic>('/second');
    await settles(second401);
    release.complete();
    final responses = await settles(Future.wait([first, second]));
    expect(responses.every((response) => response.success), isTrue);
    expect(fixture.adapter.counts, {
      '/first': 2,
      '/second': 2,
      '/auth/refresh': 1,
    });
    expect(fixture.bloc.state.status, AuthStatus.authenticated);
  });

  test('late response from expired token reuses completed recovery', () async {
    final releaseOldResponse = Completer<void>();
    final oldStarted = Completer<void>();
    final fixture = await AuthFixture.create(
      FakeAdapter((options, attempt) async {
        if (options.path == '/auth/refresh') return tokens();
        if (options.path == '/late' && attempt == 1) {
          oldStarted.complete();
          await releaseOldResponse.future;
          return unauthorized();
        }
        return options.headers['Authorization'] == 'Bearer new-access'
            ? ok()
            : unauthorized();
      }),
    );
    final late = fixture.network.get<dynamic>('/late');
    await settles(oldStarted.future);
    expect(
      (await settles(fixture.network.get<dynamic>('/first'))).success,
      isTrue,
    );
    releaseOldResponse.complete();
    expect((await settles(late)).success, isTrue);
    expect(fixture.adapter.counts['/auth/refresh'], 1);
  });

  test(
    'refresh 401 clears session, opens login once and rejects after dismissal',
    () async {
      final fixture = await AuthFixture.create(
        FakeAdapter((_, __) => unauthorized()),
      );
      await fixture.bloc.restoreSession();
      fixture.sheet.onShow = () async {
        expect(fixture.bloc.state.status, AuthStatus.unauthenticated);
        expect(fixture.storage.access, isNull);
      };
      await expectLater(
        settles(fixture.network.get<dynamic>('/protected')),
        throwsA(
          isA<DioException>().having(
            (error) => error.response?.statusCode,
            'status',
            401,
          ),
        ),
      );
      expect(fixture.sheet.calls, 1);
      expect(fixture.adapter.counts, {'/protected': 1, '/auth/refresh': 1});
      expect(fixture.bloc.state.status, AuthStatus.unauthenticated);
    },
  );

  test('concurrent requests share cancelled login and all reject', () async {
    final open = Completer<void>();
    final dismiss = Completer<void>();
    final fixture = await AuthFixture.create(
      FakeAdapter((_, __) => unauthorized()),
    );
    fixture.storage.refresh = null;
    fixture.sheet.onShow = () async {
      open.complete();
      await dismiss.future;
    };
    final first = fixture.network.get<dynamic>('/first');
    final firstError = expectLater(
      settles(first),
      throwsA(isA<DioException>()),
    );
    await settles(open.future);
    final observed = fixture.bus.onUnauthorized.firstWhere(
      (request) => request.requestOptions.path == '/second',
    );
    final second = fixture.network.get<dynamic>('/second');
    final secondError = expectLater(
      settles(second),
      throwsA(isA<DioException>()),
    );
    await settles(observed);
    dismiss.complete();
    await Future.wait([firstError, secondError]);
    expect(fixture.sheet.calls, 1);
    expect(fixture.adapter.counts, {'/first': 1, '/second': 1});
  });

  test(
    'reauthentication clears stale state before using a new login',
    () async {
      final fixture = await AuthFixture.create(
        FakeAdapter((options, _) {
          if (options.path == '/auth/login') return tokens();
          return options.headers['Authorization'] == 'Bearer new-access'
              ? ok()
              : unauthorized();
        }),
      );
      await fixture.bloc.restoreSession();
      fixture.storage.refresh = null;
      fixture.sheet.onShow = () async {
        expect(fixture.bloc.state.status, AuthStatus.unauthenticated);
        await fixture.repository.login(
          email: 'traveler@example.com',
          password: 'password',
        );
        await fixture.bloc.restoreSession();
      };
      expect(
        (await settles(fixture.network.get<dynamic>('/protected'))).success,
        isTrue,
      );
      expect(fixture.sheet.calls, 1);
      expect(fixture.adapter.counts, {'/protected': 2, '/auth/login': 1});
    },
  );

  test(
    'retry 401 rejects once and invalidates instead of starting nested recovery',
    () async {
      final fixture = await AuthFixture.create(
        FakeAdapter(
          (options, _) =>
              options.path == '/auth/refresh' ? tokens() : unauthorized(),
        ),
      );
      await fixture.bloc.restoreSession();
      await expectLater(
        settles(fixture.network.get<dynamic>('/protected')),
        throwsA(
          isA<DioException>().having(
            (error) => error.response?.statusCode,
            'status',
            401,
          ),
        ),
      );
      expect(fixture.adapter.counts, {'/protected': 2, '/auth/refresh': 1});
      expect(fixture.sheet.calls, 0);
      expect(fixture.storage.access, isNull);
      expect(fixture.bloc.state.status, AuthStatus.unauthenticated);
    },
  );

  test(
    'an old replay 401 cannot invalidate a newer successful login',
    () async {
      final replayStarted = Completer<void>();
      final releaseReplay = Completer<void>();
      final fixture = await AuthFixture.create(
        FakeAdapter((options, attempt) async {
          if (options.path == '/auth/refresh') return tokens();
          if (options.path == '/auth/login') {
            return tokens(access: 'fresh-login-access');
          }
          if (options.path == '/protected' && attempt == 2) {
            expect(options.headers['Authorization'], 'Bearer new-access');
            replayStarted.complete();
            await releaseReplay.future;
          }
          return unauthorized();
        }),
      );
      final request = fixture.network.get<dynamic>('/protected');
      final rejected = expectLater(
        settles(request),
        throwsA(isA<DioException>()),
      );
      await settles(replayStarted.future);
      final loggedIn = fixture.bloc.stream.firstWhere(
        (state) =>
            state.status == AuthStatus.authenticated &&
            state.email == 'new@example.com',
      );
      fixture.bloc.add(
        const AuthLoginRequested('new@example.com', 'new-password'),
      );
      await settles(loggedIn);
      releaseReplay.complete();
      await rejected;
      expect(fixture.storage.access, 'fresh-login-access');
      expect(fixture.bloc.state.status, AuthStatus.authenticated);
      expect(fixture.bloc.state.email, 'new@example.com');
      expect(fixture.sheet.calls, 0);
    },
  );

  test(
    'auth endpoints bypass 401 recovery and omit the previous bearer',
    () async {
      final fixture = await AuthFixture.create(
        FakeAdapter((options, _) {
          expect(options.headers.containsKey('Authorization'), isFalse);
          return unauthorized();
        }),
      );
      await expectLater(
        settles(
          fixture.repository.login(
            email: 'traveler@example.com',
            password: 'wrong',
          ),
        ),
        throwsA(isA<DioException>()),
      );
      expect(fixture.adapter.counts, {'/auth/login': 1});
      expect(fixture.sheet.calls, 0);
    },
  );

  test(
    '401 completes normally when no recovery coordinator is listening',
    () async {
      final fixture = await AuthFixture.create(
        FakeAdapter((_, __) => unauthorized()),
        startCoordinator: false,
      );
      await expectLater(
        settles(fixture.network.get<dynamic>('/protected')),
        throwsA(isA<DioException>()),
      );
    },
  );

  test(
    'storage read failure rejects through Dio instead of hanging onRequest',
    () async {
      final fixture = await AuthFixture.create(FakeAdapter((_, __) => ok()));
      fixture.storage.failRead = true;
      await expectLater(
        settles(fixture.network.get<dynamic>('/protected')),
        throwsA(
          isA<DioException>().having(
            (error) => error.error,
            'cause',
            isA<StateError>(),
          ),
        ),
      );
      expect(fixture.adapter.counts, isEmpty);
    },
  );

  test('timeout keeps Dio type and request information', () async {
    final fixture = await AuthFixture.create(
      FakeAdapter(
        (options, _) => throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionTimeout,
        ),
      ),
    );
    await expectLater(
      settles(fixture.network.get<dynamic>('/protected')),
      throwsA(
        isA<DioException>().having(
          (error) => error.type,
          'type',
          DioExceptionType.connectionTimeout,
        ),
      ),
    );
  });

  test('request marked skipRecovery does not refresh', () async {
    final fixture = await AuthFixture.create(
      FakeAdapter((_, __) => unauthorized()),
    );
    await expectLater(
      settles(
        fixture.network.get<dynamic>(
          '/protected',
          options: Options(extra: {AuthRequestPolicy.skipRecovery: true}),
        ),
      ),
      throwsA(isA<DioException>()),
    );
    expect(fixture.adapter.counts, {'/protected': 1});
  });
  test(
    'cancellation settles a request while shared recovery is waiting',
    () async {
      final open = Completer<void>();
      final dismiss = Completer<void>();
      final fixture = await AuthFixture.create(
        FakeAdapter((_, __) => unauthorized()),
      );
      fixture.storage.refresh = null;
      fixture.sheet.onShow = () async {
        open.complete();
        await dismiss.future;
      };
      final token = CancelToken();
      // Use Dio directly to pass its cancellation token through the same pipeline.
      final request = fixture.dio.get<dynamic>(
        '/protected',
        cancelToken: token,
      );
      final rejected = expectLater(
        settles(request),
        throwsA(
          isA<DioException>().having(
            (error) => error.type,
            'type',
            DioExceptionType.cancel,
          ),
        ),
      );
      await settles(open.future);
      token.cancel('User navigated away');
      await rejected;
      dismiss.complete();
    },
  );

  test('disposal completes a 401 delivered in the same turn', () async {
    final fixture = await AuthFixture.create(
      FakeAdapter((_, __) => unauthorized()),
    );
    final subscription = fixture.bus.onUnauthorized.listen(
      (_) => fixture.coordinator.dispose(),
    );
    await expectLater(
      settles(fixture.network.get<dynamic>('/protected')),
      throwsA(isA<DioException>()),
    );
    await subscription.cancel();
  });

  test(
    'logout during refresh rejects original request without reopening login',
    () async {
      final started = Completer<void>();
      final release = Completer<void>();
      final fixture = await AuthFixture.create(
        FakeAdapter((options, _) async {
          if (options.path == '/auth/refresh') {
            started.complete();
            await release.future;
            return tokens();
          }
          if (options.path == '/auth/logout') return ok();
          return unauthorized();
        }),
      );
      await fixture.bloc.restoreSession();
      final request = fixture.network.get<dynamic>('/protected');
      final rejected = expectLater(
        settles(request),
        throwsA(isA<DioException>()),
      );
      await settles(started.future);
      await fixture.repository.logout();
      release.complete();
      await rejected;
      expect(await fixture.repository.isLoggedIn(), isFalse);
      expect(fixture.sheet.calls, 0);
    },
  );
}
