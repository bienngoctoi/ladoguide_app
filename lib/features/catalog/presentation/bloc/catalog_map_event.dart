import 'dart:async';

enum CatalogMapOperation {
  area,
  nearby,
  radius,
  place,
  address,
  resolveUrl,
  reverse,
  route,
}

abstract class CatalogMapEvent {}

class CatalogMapRequested extends CatalogMapEvent {
  CatalogMapRequested(this.operation, {this.query = const {}, this.id});
  final CatalogMapOperation operation;
  final Map<String, dynamic> query;
  final String? id;
  final Completer<dynamic> completion = Completer<dynamic>();
}
