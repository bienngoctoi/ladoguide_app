import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:ladoguide_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ladoguide_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:ladoguide_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:ladoguide_app/features/profile/domain/repositories/account_repository.dart';
import 'package:ladoguide_app/features/trips/domain/repositories/trips_repository.dart';
import 'package:ladoguide_app/features/trips/presentation/bloc/trip_detail_bloc.dart';
import 'package:ladoguide_app/features/trips/presentation/bloc/trip_detail_event.dart';
import 'package:ladoguide_app/features/trips/presentation/bloc/trip_detail_state.dart';

class _AuthRepository implements AuthRepository {
  bool loggedIn = false;
  @override
  Future<void> login({required String email, required String password}) async {
    loggedIn = true;
  }

  @override
  Future<void> logout() async {
    loggedIn = false;
  }

  @override
  Future<bool> isLoggedIn() async => loggedIn;
  @override
  Future<bool> refreshToken() async => loggedIn;
  @override
  Future<void> clearSession() async {
    loggedIn = false;
  }
}

class _AccountRepository extends Fake implements AccountRepository {
  String profileId = 'user-a';
  @override
  Future<dynamic> profile() async => {
    'data': {'id': profileId},
  };
}

class _TripsRepository extends Fake implements TripsRepository {
  final addDaysResult = Completer<void>();
  int addDaysCalls = 0;
  @override
  Future<Map<String, dynamic>> detail(String id) async => {
    'id': id,
    'user_id': 'user-a',
  };
  @override
  Future<void> addDays(String id, List<DateTime> dates) {
    addDaysCalls++;
    return addDaysResult.future;
  }
}

Future<void> _login(AuthBloc auth, String email) async {
  final done = auth.stream.firstWhere(
    (state) => state.status == AuthStatus.authenticated,
  );
  auth.add(AuthLoginRequested(email, 'password'));
  await done;
}

void main() {
  test(
    'logout and account switch revoke cached owner and newly-created privilege',
    () async {
      final auth = AuthBloc(_AuthRepository());
      final account = _AccountRepository();
      final trips = _TripsRepository();
      final bloc = TripDetailBloc(trips, account, auth);
      addTearDown(bloc.close);
      addTearDown(auth.close);

      await _login(auth, 'user-a@example.com');
      final loaded = bloc.stream.firstWhere(
        (state) => state.status == TripDetailStatus.success,
      );
      bloc.add(const TripDetailRequested('trip-1', newlyCreated: true));
      await loaded;
      expect(bloc.state.canEdit, isTrue);
      expect(bloc.state.newlyCreated, isTrue);

      final logoutGeneration = auth.sessionGeneration + 1;
      final signedOut = bloc.stream.firstWhere(
        (state) =>
            state.sessionGeneration == logoutGeneration && !state.sessionActive,
      );
      auth.add(AuthLogoutRequested());
      await signedOut;
      expect(bloc.state.profile, isNull);
      expect(bloc.state.newlyCreated, isFalse);
      expect(bloc.state.canEdit, isFalse);

      account.profileId = 'user-b';
      final loginGeneration = auth.sessionGeneration + 1;
      final switched = bloc.stream.firstWhere(
        (state) =>
            state.status == TripDetailStatus.success &&
            state.sessionGeneration == loginGeneration &&
            state.profile?['id'] == 'user-b',
      );
      await _login(auth, 'user-b@example.com');
      // Auth state changes trigger a new profile read for the active trip.
      await switched;
      expect(bloc.state.profile?['id'], 'user-b');
      expect(bloc.state.newlyCreated, isFalse);
      expect(bloc.state.canEdit, isFalse);
    },
  );

  test(
    'mutation is rejected after logout and a pending response cannot report success',
    () async {
      final auth = AuthBloc(_AuthRepository());
      final account = _AccountRepository();
      final trips = _TripsRepository();
      final bloc = TripDetailBloc(trips, account, auth);
      addTearDown(bloc.close);
      addTearDown(auth.close);

      await _login(auth, 'user-a@example.com');
      final loaded = bloc.stream.firstWhere(
        (state) => state.status == TripDetailStatus.success,
      );
      bloc.add(const TripDetailRequested('trip-1'));
      await loaded;
      expect(bloc.state.canEdit, isTrue);

      bloc.add(TripDaysAdded('trip-1', [DateTime(2030, 1, 1)]));
      await Future<void>.delayed(Duration.zero);
      expect(trips.addDaysCalls, 1);

      final priorSession = bloc.state.sessionGeneration;
      final revoked = bloc.stream.firstWhere(
        (state) =>
            state.sessionGeneration > priorSession && !state.sessionActive,
      );
      auth.add(AuthLogoutRequested());
      await revoked;

      final failed = bloc.stream.firstWhere(
        (state) =>
            state.actionVersion == 1 &&
            state.actionStatus == TripActionStatus.failure,
      );
      trips.addDaysResult.complete();
      await failed;
      expect(bloc.state.actionStatus, TripActionStatus.failure);

      final rejected = bloc.stream.firstWhere(
        (state) =>
            state.actionVersion == 2 &&
            state.actionStatus == TripActionStatus.failure,
      );
      bloc.add(TripDaysAdded('trip-1', [DateTime(2030, 1, 2)]));
      await rejected;
      expect(trips.addDaysCalls, 1);
    },
  );
}
