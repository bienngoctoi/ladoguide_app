import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:ladoguide_app/features/catalog/presentation/bloc/catalog_detail_bloc.dart';
import 'package:ladoguide_app/features/catalog/presentation/bloc/catalog_detail_event.dart';
import 'package:ladoguide_app/features/catalog/presentation/bloc/catalog_detail_state.dart';

class _Repository implements CatalogRepository {
  bool failRead = true;
  int writes = 0;
  Future<dynamic> Function(Map<String, dynamic>)? loadFavorites;
  @override
  Future<dynamic> place(String id) async {
    if (failRead) throw const FormatException('malformed');
    return {
      'data': {'id': id},
    };
  }

  @override
  Future<dynamic> favorites(Map<String, dynamic> query) async =>
      loadFavorites == null ? {'data': []} : loadFavorites!(query);
  @override
  Future<dynamic> addFavorite(Map<String, dynamic> data) async {
    writes++;
    return {'success': true};
  }

  @override
  Future<dynamic> removeFavorite(String id) async {
    writes++;
    return {'success': true};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'detail read renders failure and retry replaces it with success',
    () async {
      final repository = _Repository();
      final bloc = CatalogDetailBloc(repository);
      addTearDown(bloc.close);
      await bloc.request(
        CatalogDetailRequested(CatalogDetailResource.place, id: '7'),
      );
      expect(bloc.state.status, CatalogDetailStatus.failure);
      expect(bloc.state.message, isNotEmpty);
      repository.failRead = false;
      await bloc.request(
        CatalogDetailRequested(CatalogDetailResource.place, id: '7'),
      );
      expect(bloc.state.status, CatalogDetailStatus.success);
      expect(bloc.state.message, isNull);
      expect(bloc.state.data['data']['id'], '7');
    },
  );

  test(
    'favorite lookup handles nested place even with a favorite record id',
    () async {
      final repository = _Repository()
        ..loadFavorites = (query) async => {
          'data': [
            {
              'id': 99,
              'place': {'id': 7, 'name': 'Đồi'},
            },
          ],
          'meta': {'last_page': 1},
        };
      final bloc = CatalogDetailBloc(repository);
      addTearDown(bloc.close);
      await bloc.request(CatalogFavoriteRequested('7', 1));
      expect(bloc.state.saved, isTrue);
      expect(bloc.state.savedSession, 1);
    },
  );

  test('session change while resolving favorite prevents mutation', () async {
    final pending = Completer<dynamic>();
    final repository = _Repository()..loadFavorites = (_) => pending.future;
    var session = 1;
    final bloc = CatalogDetailBloc(repository, currentSession: () => session);
    addTearDown(bloc.close);
    final request = bloc.request(CatalogFavoriteToggled('7', session));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.busy, isTrue);
    session = 2;
    pending.complete({'data': []});
    await request;
    expect(repository.writes, 0);
    expect(bloc.state.busy, isFalse);
  });
}
