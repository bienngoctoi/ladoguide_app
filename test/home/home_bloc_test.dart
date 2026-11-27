import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/features/home/domain/entities/destination.dart';
import 'package:ladoguide_app/features/home/domain/repositories/home_repository.dart';
import 'package:ladoguide_app/features/home/presentation/bloc/home_bloc.dart';
import 'package:ladoguide_app/features/home/presentation/bloc/home_event.dart';
import 'package:ladoguide_app/features/home/presentation/bloc/home_state.dart';

class _Repository implements HomeRepository {
  Future<List<Destination>> Function() load = () async => [];
  int requests = 0;

  @override
  Future<List<Destination>> getFeaturedDestinations() {
    requests++;
    return load();
  }
}

void main() {
  test(
    'refresh failure preserves previous data and blocks duplicate loads',
    () async {
      final repository = _Repository()
        ..load = () async => [const Destination(id: 1, name: 'Đà Lạt')];
      final bloc = HomeBloc(repository);
      addTearDown(bloc.close);

      final loaded = bloc.stream.firstWhere(
        (s) => s.status == HomeStatus.success,
      );
      bloc.add(HomeRequested());
      await loaded;

      final refresh = Completer<List<Destination>>();
      repository.load = () => refresh.future;
      final loading = bloc.stream.firstWhere(
        (s) => s.status == HomeStatus.loading,
      );
      bloc.add(HomeRequested());
      await loading;
      expect(bloc.state.destinations.single.name, 'Đà Lạt');

      bloc.add(HomeRequested());
      await Future<void>.delayed(Duration.zero);
      expect(repository.requests, 2);

      final failed = bloc.stream.firstWhere(
        (s) => s.status == HomeStatus.failure,
      );
      refresh.completeError(Exception('Offline'));
      await failed;
      expect(bloc.state.destinations.single.name, 'Đà Lạt');
      expect(bloc.state.message, isNotEmpty);
    },
  );

  test(
    'failed initial request can recover to an empty successful response',
    () async {
      final repository = _Repository()
        ..load = () async => throw Exception('Offline');
      final bloc = HomeBloc(repository);
      addTearDown(bloc.close);

      final failed = bloc.stream.firstWhere(
        (s) => s.status == HomeStatus.failure,
      );
      bloc.add(HomeRequested());
      await failed;

      repository.load = () async => [];
      final retried = bloc.stream.firstWhere(
        (s) => s.status == HomeStatus.success,
      );
      bloc.add(HomeRequested());
      await retried;
      expect(bloc.state.destinations, isEmpty);
      expect(bloc.state.message, isNull);
    },
  );
}
