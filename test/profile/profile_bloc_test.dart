import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/core/base/app_exception.dart';
import 'package:ladoguide_app/features/profile/domain/repositories/account_repository.dart';
import 'package:ladoguide_app/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:ladoguide_app/features/profile/presentation/bloc/profile_event.dart';
import 'package:ladoguide_app/features/profile/presentation/bloc/profile_state.dart';

class _AccountRepository implements AccountRepository {
  int calls = 0;
  bool fail = false;
  @override
  Future<dynamic> profile() async {
    calls++;
    if (fail) throw AppException('Không tải được hồ sơ.');
    return {
      'success': true,
      'data': {'name': 'Minh', 'username': 'minh_travel'},
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('profile loads through repository and reloads after an edit', () async {
    final repository = _AccountRepository();
    final bloc = ProfileBloc(repository);
    addTearDown(bloc.close);
    final loaded = bloc.stream.firstWhere(
      (state) => state.status == ProfileStatus.success,
    );
    bloc.add(const ProfileRequested());
    expect((await loaded).profile['name'], 'Minh');
    final refreshed = bloc.stream.firstWhere(
      (state) => state.status == ProfileStatus.success,
    );
    bloc.add(const ProfileRequested());
    await refreshed;
    expect(repository.calls, 2);
  });

  test('profile reports server failure and allows retry', () async {
    final repository = _AccountRepository()..fail = true;
    final bloc = ProfileBloc(repository);
    addTearDown(bloc.close);
    final failed = bloc.stream.firstWhere(
      (state) => state.status == ProfileStatus.failure,
    );
    bloc.add(const ProfileRequested());
    expect((await failed).message, 'Không tải được hồ sơ.');
    repository.fail = false;
    final retried = bloc.stream.firstWhere(
      (state) => state.status == ProfileStatus.success,
    );
    bloc.add(const ProfileRequested());
    expect((await retried).profile['username'], 'minh_travel');
  });
}
