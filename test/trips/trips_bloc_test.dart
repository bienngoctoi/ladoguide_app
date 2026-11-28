import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/features/trips/domain/repositories/trips_repository.dart';
import 'package:ladoguide_app/features/trips/presentation/bloc/trips_bloc.dart';
import 'package:ladoguide_app/features/trips/presentation/bloc/trips_event.dart';
import 'package:ladoguide_app/features/trips/presentation/bloc/trips_state.dart';

class _Repository implements TripsRepository {
  final pending = <String, Completer<List<Map<String, dynamic>>>>{};
  @override
  Future<List<Map<String, dynamic>>> publicTrips({
    String? city,
    int? days,
    String? sort,
  }) => pending
      .putIfAbsent(city ?? '', Completer<List<Map<String, dynamic>>>.new)
      .future;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('latest trip request wins when older request finishes later', () async {
    final repository = _Repository();
    final bloc = TripsBloc(repository);
    addTearDown(bloc.close);
    bloc.add(const TripsRequested(city: 'old'));
    await Future<void>.delayed(Duration.zero);
    bloc.add(const TripsRequested(city: 'new'));
    await Future<void>.delayed(Duration.zero);
    final latest = bloc.stream.firstWhere(
      (state) => state.status == TripsStatus.success,
    );
    repository.pending['new']!.complete([
      {'id': 2},
    ]);
    await latest;
    repository.pending['old']!.complete([
      {'id': 1},
    ]);
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.trips.single['id'], 2);
  });
}
