import 'package:equatable/equatable.dart';

abstract class ExploreEvent extends Equatable {
  const ExploreEvent();
  @override
  List<Object?> get props => [];
}

class ExploreRequested extends ExploreEvent {
  const ExploreRequested(this.query, {this.more = false});
  final Map<String, dynamic> query;
  final bool more;
  @override
  List<Object?> get props => [query, more];
}

class ExploreSuggestionsRequested extends ExploreEvent {
  const ExploreSuggestionsRequested(this.keyword);
  final String keyword;
  @override
  List<Object?> get props => [keyword];
}

class ExploreTaxonomyRequested extends ExploreEvent {
  const ExploreTaxonomyRequested();
}
