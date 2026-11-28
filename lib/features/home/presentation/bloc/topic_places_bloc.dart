import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/base/api_payload.dart';
import '../../../../core/base/error_message.dart';
import '../../../../core/base/pagination.dart';
import '../../domain/repositories/discovery_repository.dart';
import 'topic_places_event.dart';
import 'topic_places_state.dart';

class TopicPlacesBloc extends Bloc<TopicPlacesEvent, TopicPlacesState> {
  TopicPlacesBloc(this._repository, {required this.group, required this.topic})
    : super(const TopicPlacesState()) {
    on<TopicPlacesRequested>(_load);
  }
  final DiscoveryRepository _repository;
  final String group;
  final Map<String, dynamic> topic;
  Map<String, dynamic>? _detail;
  int _generation = 0;
  Future<void> _load(
    TopicPlacesRequested event,
    Emitter<TopicPlacesState> emit,
  ) async {
    if (event.next &&
        (state.loadingMore ||
            !state.hasMore ||
            state.status == TopicPlacesStatus.loading)) {
      return;
    }
    final generation = ++_generation;
    final previous = state;
    emit(
      TopicPlacesState(
        status: event.next
            ? TopicPlacesStatus.success
            : TopicPlacesStatus.loading,
        places: previous.places,
        page: previous.page,
        hasMore: previous.hasMore,
        loadingMore: event.next,
      ),
    );
    try {
      final slug = topic['slug']?.toString() ?? '';
      if (_detail == null && slug.isNotEmpty) {
        _detail = ApiPayload.object(await _repository.topic(group, slug));
      }
      final id = _detail?['id'] ?? topic['id'];
      if (id == null) throw const FormatException('Topic needs an id');
      final page = event.next ? previous.page + 1 : 1;
      final raw = await _repository.topicPlaces(group, id, page);
      final values = ApiPayload.items(raw);
      if (generation != _generation || emit.isDone) return;
      emit(
        TopicPlacesState(
          status: TopicPlacesStatus.success,
          places: event.next ? [...previous.places, ...values] : values,
          page: page,
          hasMore: Pagination.hasNext(raw, page, values.length),
        ),
      );
    } catch (error) {
      if (generation != _generation || emit.isDone) return;
      emit(
        TopicPlacesState(
          status: TopicPlacesStatus.failure,
          places: previous.places,
          page: previous.page,
          hasMore: previous.hasMore,
          message: ErrorMessage.from(error),
          failedLoadMore: event.next,
        ),
      );
    }
  }
}
