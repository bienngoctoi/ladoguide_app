import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/core/base/app_exception.dart';
import 'package:ladoguide_app/features/home/domain/repositories/discovery_repository.dart';
import 'package:ladoguide_app/features/home/presentation/bloc/discovery_bloc.dart';
import 'package:ladoguide_app/features/home/presentation/bloc/discovery_event.dart';
import 'package:ladoguide_app/features/home/presentation/bloc/discovery_state.dart';
import 'package:ladoguide_app/features/home/presentation/bloc/topic_places_bloc.dart';
import 'package:ladoguide_app/features/home/presentation/bloc/topic_places_event.dart';
import 'package:ladoguide_app/features/home/presentation/bloc/topic_places_state.dart';

class _Repository extends Fake implements DiscoveryRepository {
  final requests = <String, Completer<dynamic>>{};
  bool fail = true;
  @override
  Future<dynamic> search(String keyword) =>
      (requests[keyword] = Completer<dynamic>()).future;
  @override
  Future<dynamic> featured(HomeFeed feed) async {
    if (fail) throw AppException('Mất kết nối');
    return {
      'data': [
        {'id': 1},
      ],
    };
  }

  @override
  Future<dynamic> topicPlaces(String group, dynamic id, int page) async => {
    'data': [
      {'id': page},
    ],
    'meta': {'last_page': 2},
  };
}

void main() {
  test('a superseded search cannot overwrite the latest result', () async {
    final repository = _Repository();
    final bloc = DiscoveryBloc(repository);
    bloc.add(const SearchRequested('old'));
    await Future<void>.delayed(Duration.zero);
    bloc.invalidateSearch();
    bloc.add(const SearchRequested('new'));
    await Future<void>.delayed(Duration.zero);
    final done = bloc.stream.firstWhere(
      (state) => state.status == DiscoveryStatus.success,
    );
    repository.requests['new']!.complete({'keyword': 'new'});
    await done;
    repository.requests['old']!.complete({'keyword': 'old'});
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.data['keyword'], 'new');
    await bloc.close();
  });

  test('a failed feed retries through the same repository contract', () async {
    final repository = _Repository();
    final bloc = DiscoveryBloc(repository);
    var done = bloc.stream.firstWhere(
      (state) => state.status == DiscoveryStatus.failure,
    );
    bloc.add(const FeedRequested(HomeFeed.places));
    expect((await done).message, 'Mất kết nối');
    repository.fail = false;
    done = bloc.stream.firstWhere(
      (state) => state.status == DiscoveryStatus.success,
    );
    bloc.add(const FeedRequested(HomeFeed.places));
    expect((await done).data['data'], hasLength(1));
    await bloc.close();
  });

  test('topic paging appends and refresh replaces the collection', () async {
    final bloc = TopicPlacesBloc(
      _Repository(),
      group: 'areas',
      topic: {'id': 7},
    );
    Future<void> load({bool next = false}) async {
      final done = bloc.stream.firstWhere(
        (state) =>
            state.status == TopicPlacesStatus.success && !state.loadingMore,
      );
      bloc.add(TopicPlacesRequested(next: next));
      await done;
    }

    await load();
    expect(bloc.state.hasMore, isTrue);
    await load(next: true);
    expect(bloc.state.places.map((value) => value['id']), [1, 2]);
    expect(bloc.state.hasMore, isFalse);
    await load();
    expect(bloc.state.places.map((value) => value['id']), [1]);
    await bloc.close();
  });
}
