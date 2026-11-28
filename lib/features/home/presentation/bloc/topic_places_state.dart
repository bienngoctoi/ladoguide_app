import 'package:equatable/equatable.dart';

enum TopicPlacesStatus { initial, loading, success, failure }

class TopicPlacesState extends Equatable {
  const TopicPlacesState({
    this.status = TopicPlacesStatus.initial,
    this.places = const [],
    this.page = 0,
    this.hasMore = false,
    this.loadingMore = false,
    this.message,
    this.failedLoadMore = false,
  });
  final TopicPlacesStatus status;
  final List<Map<String, dynamic>> places;
  final int page;
  final bool hasMore, loadingMore;
  final bool failedLoadMore;
  final String? message;
  @override
  List<Object?> get props => [
    status,
    places,
    page,
    hasMore,
    loadingMore,
    message,
    failedLoadMore,
  ];
}
