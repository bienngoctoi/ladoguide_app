import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/core/base/app_exception.dart';
import 'package:ladoguide_app/features/profile/domain/repositories/account_repository.dart';
import 'package:ladoguide_app/features/profile/presentation/bloc/profile_collection_bloc.dart';
import 'package:ladoguide_app/features/profile/presentation/bloc/profile_collection_state.dart';

class _Repository implements AccountRepository {
  final pending = <Completer<dynamic>>[];
  final pages = <int>[];
  @override
  Future<dynamic> collection(String collection, {int page = 1}) {
    pages.add(page);
    final result = Completer<dynamic>();
    pending.add(result);
    return result.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'paging retains metadata and failure can retry requested page',
    () async {
      final repository = _Repository();
      final bloc = ProfileCollectionBloc(repository);
      addTearDown(bloc.close);
      final loading = bloc.stream.firstWhere(
        (state) => state.status == ProfileCollectionStatus.loading,
      );
      final first = bloc.load('favorites', page: 2);
      await loading;
      repository.pending.last.complete({
        'data': {
          'data': [
            {'id': 12},
          ],
          'last_page': 3,
        },
      });
      await first;
      expect(bloc.state.items.single['id'], 12);
      expect(bloc.state.page, 2);
      expect(bloc.state.hasMore, isTrue);
      final nextLoading = bloc.stream.firstWhere(
        (state) => state.status == ProfileCollectionStatus.loading,
      );
      final failed = bloc.load('favorites', page: 3);
      await nextLoading;
      repository.pending.last.completeError(
        AppException('Chưa tải được trang.'),
      );
      await failed;
      expect(bloc.state.status, ProfileCollectionStatus.failure);
      expect(bloc.state.message, 'Chưa tải được trang.');
      final retryLoading = bloc.stream.firstWhere(
        (state) => state.status == ProfileCollectionStatus.loading,
      );
      final retried = bloc.load('favorites', page: bloc.state.page);
      await retryLoading;
      repository.pending.last.complete({
        'meta': {'last_page': 3},
        'data': [],
      });
      await retried;
      expect(repository.pages, [2, 3, 3]);
      expect(bloc.state.status, ProfileCollectionStatus.success);
      expect(bloc.state.hasMore, isFalse);
    },
  );
  test('late page response cannot overwrite a newer selection', () async {
    final repository = _Repository();
    final bloc = ProfileCollectionBloc(repository);
    addTearDown(bloc.close);
    final firstLoading = bloc.stream.first;
    final first = bloc.load('favorites');
    await firstLoading;
    final secondLoading = bloc.stream.first;
    final second = bloc.load('favorites', page: 2);
    await secondLoading;
    repository.pending.last.complete({
      'data': [
        {'id': 2},
      ],
      'last_page': 2,
    });
    await second;
    repository.pending.first.complete({
      'data': [
        {'id': 1},
      ],
      'last_page': 2,
    });
    await first;
    expect(bloc.state.page, 2);
    expect(bloc.state.items.single['id'], 2);
  });
}
