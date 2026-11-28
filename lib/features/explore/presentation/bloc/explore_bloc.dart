import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/base/error_message.dart';
import '../../domain/repositories/explore_repository.dart';
import 'explore_event.dart';
import 'explore_state.dart';

class ExploreBloc extends Bloc<ExploreEvent, ExploreState> {
  ExploreBloc(this._repository) : super(const ExploreState()) {
    on<ExploreRequested>(_onRequested);
    on<ExploreSuggestionsRequested>(_onSuggestionsRequested);
    on<ExploreTaxonomyRequested>(_onTaxonomyRequested);
  }
  final ExploreRepository _repository;
  int _generation = 0, _suggestionGeneration = 0;

  // Invalidates pending requests as soon as a new keyword is typed, before debounce.
  void invalidateSearch() {
    _generation++;
    _suggestionGeneration++;
  }

  Future<void> _onRequested(
    ExploreRequested event,
    Emitter<ExploreState> emit,
  ) async {
    if (event.more &&
        (state.loadingMore ||
            !state.hasMore ||
            state.status == ExploreStatus.loading)) {
      return;
    }
    final generation = event.more ? _generation : ++_generation;
    emit(
      state.copyWith(
        status: event.more ? state.status : ExploreStatus.loading,
        loadingMore: event.more,
        clearMessage: true,
      ),
    );
    try {
      final result = await _repository.search(event.query);
      if (emit.isDone || generation != _generation) return;
      emit(
        state.copyWith(
          status: ExploreStatus.success,
          places: event.more
              ? [...state.places, ...result.places]
              : result.places,
          page: event.query['page'] as int? ?? 1,
          hasMore: result.hasMore,
          loadingMore: false,
          clearMessage: true,
        ),
      );
    } catch (error) {
      if (!emit.isDone && generation == _generation) {
        emit(
          state.copyWith(
            status: ExploreStatus.failure,
            loadingMore: false,
            message: ErrorMessage.from(error),
          ),
        );
      }
    }
  }

  Future<void> _onSuggestionsRequested(
    ExploreSuggestionsRequested event,
    Emitter<ExploreState> emit,
  ) async {
    final generation = ++_suggestionGeneration;
    emit(state.copyWith(suggestions: [], clearSuggestionError: true));
    if (event.keyword.trim().length < 2) return;
    try {
      final suggestions = await _repository.suggestions(event.keyword);
      if (!emit.isDone && generation == _suggestionGeneration) {
        emit(
          state.copyWith(suggestions: suggestions, clearSuggestionError: true),
        );
      }
    } catch (error) {
      if (!emit.isDone && generation == _suggestionGeneration) {
        emit(state.copyWith(suggestionError: ErrorMessage.from(error)));
      }
    }
  }

  Future<void> _onTaxonomyRequested(
    ExploreTaxonomyRequested event,
    Emitter<ExploreState> emit,
  ) async {
    try {
      final values = await Future.wait([
        _repository.areas(),
        _repository.types(),
        _repository.vibes(),
      ]);
      if (!emit.isDone) {
        emit(
          state.copyWith(
            areas: values[0],
            types: values[1],
            vibes: values[2],
            clearTaxonomyError: true,
          ),
        );
      }
    } catch (error) {
      if (!emit.isDone) {
        emit(state.copyWith(taxonomyError: ErrorMessage.from(error)));
      }
    }
  }
}
