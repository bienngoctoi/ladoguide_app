import 'dart:async';

abstract class CatalogEvent {
  const CatalogEvent();
}

class CatalogRequested extends CatalogEvent {
  CatalogRequested({required this.query, this.more = false});

  final Map<String, dynamic> query;
  final bool more;
  final Completer<void> completion = Completer<void>();
}

class CatalogAccessDenied extends CatalogEvent {
  const CatalogAccessDenied(this.message);
  final String message;
}

class CatalogFiltersRequested extends CatalogEvent {
  const CatalogFiltersRequested();
}

class CatalogReviewDeleted extends CatalogEvent {
  CatalogReviewDeleted(this.id);
  final String id;
  final Completer<void> completion = Completer<void>();
}
