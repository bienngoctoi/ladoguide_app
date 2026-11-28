import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/core/base/app_exception.dart';
import 'package:ladoguide_app/features/profile/domain/repositories/account_repository.dart';
import 'package:ladoguide_app/features/profile/presentation/bloc/profile_action_bloc.dart';
import 'package:ladoguide_app/features/profile/presentation/bloc/profile_action_event.dart';
import 'package:ladoguide_app/features/profile/presentation/bloc/profile_action_state.dart';

class _Repository implements AccountRepository {
  int removals = 0;
  bool fail = false;
  Completer<dynamic>? pending;
  @override
  Future<dynamic> removeFavorite(dynamic id) async {
    removals++;
    if (fail) throw AppException('Không xóa được địa điểm.');
    return pending == null ? {'success': true} : pending!.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('mutation failure is exposed to UI and retry succeeds', () async {
    final repository = _Repository()..fail = true;
    final bloc = ProfileActionBloc(repository);
    addTearDown(bloc.close);
    await expectLater(
      bloc.execute(
        const ProfileActionRequested(ProfileAction.removeFavorite, id: 12),
      ),
      throwsA(isA<AppException>()),
    );
    expect(bloc.state.status, ProfileActionStatus.failure);
    expect(bloc.state.message, 'Không xóa được địa điểm.');
    repository.fail = false;
    await bloc.execute(
      const ProfileActionRequested(ProfileAction.removeFavorite, id: 12),
    );
    expect(bloc.state.status, ProfileActionStatus.success);
    expect(bloc.state.message, isNull);
    expect(repository.removals, 2);
  });
  test(
    'duplicate mutation while submitting never makes a second request',
    () async {
      final repository = _Repository()..pending = Completer<dynamic>();
      final bloc = ProfileActionBloc(repository);
      addTearDown(bloc.close);
      final loading = bloc.stream.firstWhere((state) => state.busy);
      final first = bloc.execute(
        const ProfileActionRequested(ProfileAction.removeFavorite, id: 12),
      );
      await loading;
      await expectLater(
        bloc.execute(
          const ProfileActionRequested(ProfileAction.removeFavorite, id: 12),
        ),
        throwsStateError,
      );
      expect(repository.removals, 1);
      repository.pending!.complete({'success': true});
      await first;
      expect(bloc.state.status, ProfileActionStatus.success);
    },
  );
}
