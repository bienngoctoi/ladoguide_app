import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:ladoguide_app/features/catalog/presentation/bloc/catalog_bloc.dart';
import 'package:ladoguide_app/features/catalog/presentation/bloc/catalog_state.dart';

class _Repository implements CatalogRepository {
  _Repository(this.load);
  final Future<dynamic> Function(Map<String, dynamic>) load;

  @override
  Future<dynamic> articles(Map<String, dynamic> query) => load(query);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'filters and paging retain response metadata and append items',
    () async {
      final queries = <Map<String, dynamic>>[];
      final bloc = CatalogBloc(
        _Repository((query) async {
          queries.add(query);
          return {
            'data': [
              {'id': query['page']},
            ],
            'meta': {'last_page': 2},
          };
        }),
        resource: CatalogResource.articles,
      );
      addTearDown(bloc.close);

      await bloc.request({'search': 'đồi', 'category_id': '3'});
      expect(bloc.state.status, CatalogStatus.success);
      expect(bloc.state.hasMore, isTrue);
      await bloc.request({'search': 'đồi', 'category_id': '3'}, more: true);
      expect(bloc.state.items.map((item) => item['id']), [1, 2]);
      expect(bloc.state.hasMore, isFalse);
      expect(queries.last, {
        'search': 'đồi',
        'category_id': '3',
        'per_page': 12,
        'page': 2,
      });
      await bloc.request({}, more: true);
      expect(queries.length, 2);
    },
  );

  test('failed next page retains results and can retry same page', () async {
    var fail = true;
    final bloc = CatalogBloc(
      _Repository((query) async {
        if (query['page'] == 2 && fail) throw const FormatException('invalid');
        return {
          'data': [
            {'id': query['page']},
          ],
          'meta': {'last_page': 2},
        };
      }),
      resource: CatalogResource.articles,
    );
    addTearDown(bloc.close);

    await bloc.request({});
    await bloc.request({}, more: true);
    expect(bloc.state.status, CatalogStatus.failure);
    expect(bloc.state.page, 1);
    expect(bloc.state.items.single['id'], 1);
    expect(bloc.state.message, isNotEmpty);
    fail = false;
    await bloc.request({}, more: true);
    expect(bloc.state.status, CatalogStatus.success);
    expect(bloc.state.items.length, 2);
  });

  test('new search wins even when older request finishes last', () async {
    final old = Completer<dynamic>();
    final bloc = CatalogBloc(
      _Repository((query) async {
        if (query['search'] == 'old') return old.future;
        return {
          'data': [
            {'id': 'new'},
          ],
        };
      }),
      resource: CatalogResource.articles,
    );
    addTearDown(bloc.close);
    final previous = bloc.request({'search': 'old'});
    await Future<void>.delayed(Duration.zero);
    await bloc.request({'search': 'new'});
    old.complete({
      'data': [
        {'id': 'old'},
      ],
    });
    await previous;
    expect(bloc.state.items.single['id'], 'new');
  });
}
