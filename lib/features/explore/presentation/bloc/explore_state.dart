import 'package:equatable/equatable.dart';

enum ExploreStatus { initial, loading, success, failure }

class ExploreState extends Equatable {
  const ExploreState({
    this.status = ExploreStatus.initial,
    this.places = const [],
    this.suggestions = const [],
    this.areas = const [],
    this.types = const [],
    this.vibes = const [],
    this.page = 1,
    this.loadingMore = false,
    this.hasMore = false,
    this.message,
    this.suggestionError,
    this.taxonomyError,
  });
  final ExploreStatus status;
  final List<Map<String, dynamic>> places, suggestions, areas, types, vibes;
  final int page;
  final bool loadingMore, hasMore;
  final String? message, suggestionError, taxonomyError;
  ExploreState copyWith({
    ExploreStatus? status,
    List<Map<String, dynamic>>? places,
    List<Map<String, dynamic>>? suggestions,
    List<Map<String, dynamic>>? areas,
    List<Map<String, dynamic>>? types,
    List<Map<String, dynamic>>? vibes,
    int? page,
    bool? loadingMore,
    bool? hasMore,
    String? message,
    String? suggestionError,
    String? taxonomyError,
    bool clearMessage = false,
    bool clearSuggestionError = false,
    bool clearTaxonomyError = false,
  }) => ExploreState(
    status: status ?? this.status,
    places: places ?? this.places,
    suggestions: suggestions ?? this.suggestions,
    areas: areas ?? this.areas,
    types: types ?? this.types,
    vibes: vibes ?? this.vibes,
    page: page ?? this.page,
    loadingMore: loadingMore ?? this.loadingMore,
    hasMore: hasMore ?? this.hasMore,
    message: clearMessage ? null : message ?? this.message,
    suggestionError: clearSuggestionError
        ? null
        : suggestionError ?? this.suggestionError,
    taxonomyError: clearTaxonomyError
        ? null
        : taxonomyError ?? this.taxonomyError,
  );
  @override
  List<Object?> get props => [
    status,
    places,
    suggestions,
    areas,
    types,
    vibes,
    page,
    loadingMore,
    hasMore,
    message,
    suggestionError,
    taxonomyError,
  ];
}
