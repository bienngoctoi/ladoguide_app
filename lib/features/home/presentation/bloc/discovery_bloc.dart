import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/base/error_message.dart';
import '../../domain/repositories/discovery_repository.dart';
import 'discovery_event.dart';
import 'discovery_state.dart';

class DiscoveryBloc extends Bloc<DiscoveryEvent, DiscoveryState> {
  DiscoveryBloc(this._repository) : super(const DiscoveryState()) {
    on<DiscoveryEvent>(_onRequested);
  }
  final DiscoveryRepository _repository;
  int _generation = 0;

  Future<void> request(DiscoveryEvent event) {
    if (isClosed) return Future<void>.value();
    final completion = stream
        .firstWhere(
          (state) =>
              state.status == DiscoveryStatus.success ||
              state.status == DiscoveryStatus.failure,
        )
        .then<void>((_) {}, onError: (Object _, StackTrace __) {});
    add(event);
    return completion;
  }

  void invalidateSearch() {
    _generation++;
    add(const SearchInputChanged());
  }

  Future<void> _onRequested(
    DiscoveryEvent event,
    Emitter<DiscoveryState> emit,
  ) async {
    final generation = ++_generation;
    if (event is SearchInputChanged) {
      emit(const DiscoveryState());
      return;
    }
    emit(DiscoveryState(status: DiscoveryStatus.loading, data: state.data));
    try {
      final data = await switch (event) {
        FeedRequested e => _repository.featured(e.feed),
        SearchRequested e => _repository.search(e.keyword),
        TopicsRequested _ => _repository.topics(),
        WeatherRequested e => _repository.weather(placeId: e.placeId),
        ServiceStatusRequested e => _repository.serviceStatus(e.probe),
        _ => throw StateError('Unsupported discovery event'),
      };
      if (generation != _generation || emit.isDone) return;
      emit(DiscoveryState(status: DiscoveryStatus.success, data: data));
    } catch (error) {
      if (generation != _generation || emit.isDone) return;
      emit(
        DiscoveryState(
          status: DiscoveryStatus.failure,
          data: state.data,
          message: ErrorMessage.from(error),
        ),
      );
    }
  }
}
