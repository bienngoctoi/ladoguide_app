import 'package:equatable/equatable.dart';

enum CatalogStatus { initial, loading, success, failure }

class CatalogState extends Equatable {
  const CatalogState({
    this.status = CatalogStatus.initial,
    this.items = const [],
    this.page = 0,
    this.hasMore = false,
    this.loadingMore = false,
    this.message,
    this.filters = const {},
  });

  final Map<String, List<Map<String, dynamic>>> filters;
  final CatalogStatus status;
  final List<Map<String, dynamic>> items;
  final int page;
  final bool hasMore;
  final bool loadingMore;
  final String? message;

  @override
  List<Object?> get props => [
    status,
    filters,
    items,
    page,
    hasMore,
    loadingMore,
    message,
  ];
}
