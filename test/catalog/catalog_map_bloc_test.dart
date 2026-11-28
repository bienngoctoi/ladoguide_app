import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:ladoguide_app/features/catalog/presentation/bloc/catalog_map_bloc.dart';
import 'package:ladoguide_app/features/catalog/presentation/bloc/catalog_map_event.dart';

class _Repository implements CatalogRepository {
  Future<dynamic> Function(Map<String, dynamic>) load = (_) async => {
    'data': [],
  };
  bool failClusters = false;
  bool failRoute = false;
  @override
  Future<dynamic> mapPlaces(Map<String, dynamic> query) => load(query);
  @override
  Future<dynamic> mapClusters(Map<String, dynamic> query) async {
    if (failClusters) throw const FormatException('clusters unavailable');
    return {'data': []};
  }

  @override
  Future<dynamic> mapRoute(Map<String, dynamic> query) async {
    if (failRoute) throw const FormatException('route unavailable');
    return {
      'data': {
        'coordinates': [
          [108.4, 11.9],
          [108.5, 12.0],
        ],
      },
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('late response cannot replace newer map area results', () async {
    final old = Completer<dynamic>();
    final repository = _Repository()
      ..load = (query) async {
        if (query['north'] == 1) return old.future;
        return {
          'data': [
            {'id': 'new'},
          ],
        };
      };
    final bloc = CatalogMapBloc(repository);
    addTearDown(bloc.close);
    final previous = bloc.request(
      CatalogMapRequested(
        CatalogMapOperation.area,
        query: {'north': 1, 'zoom': 10},
      ),
    );
    await Future<void>.delayed(Duration.zero);
    await bloc.request(
      CatalogMapRequested(
        CatalogMapOperation.area,
        query: {'north': 2, 'zoom': 12},
      ),
    );
    old.complete({
      'data': [
        {'id': 'old'},
      ],
    });
    await previous;
    expect(bloc.state.places['data'].single['id'], 'new');
    expect(bloc.state.loadingPlaces, isFalse);
  });

  test('optional cluster failure preserves usable places', () async {
    final repository = _Repository()
      ..failClusters = true
      ..load = (_) async => {
        'data': [
          {'id': 7},
        ],
      };
    final bloc = CatalogMapBloc(repository);
    addTearDown(bloc.close);
    await bloc.request(
      CatalogMapRequested(CatalogMapOperation.area, query: {'zoom': 10}),
    );
    expect(bloc.state.places['data'].single['id'], 7);
    expect(bloc.state.clusters, isEmpty);
    expect(bloc.state.message, isNull);
  });

  test(
    'route failure clears busy state and successful retry retains data',
    () async {
      final repository = _Repository()..failRoute = true;
      final bloc = CatalogMapBloc(repository);
      addTearDown(bloc.close);
      await expectLater(
        bloc.request(CatalogMapRequested(CatalogMapOperation.route)),
        throwsFormatException,
      );
      expect(bloc.state.loadingRoute, isFalse);
      expect(bloc.state.message, isNotEmpty);
      repository.failRoute = false;
      await bloc.request(CatalogMapRequested(CatalogMapOperation.route));
      expect(bloc.state.message, isNull);
      expect(
        bloc
            .state
            .results[CatalogMapOperation.route]['data']['coordinates']
            .length,
        2,
      );
    },
  );
}
