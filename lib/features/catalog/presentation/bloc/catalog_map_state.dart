import 'package:equatable/equatable.dart';
import 'catalog_map_event.dart';

class CatalogMapState extends Equatable {
  const CatalogMapState({
    this.places,
    this.results = const {},
    this.clusters,
    this.loading = const {},
    this.message,
  });
  final Map<CatalogMapOperation, dynamic> results;
  final dynamic places;
  final dynamic clusters;
  final Set<CatalogMapOperation> loading;
  final String? message;
  bool get loadingPlaces => loading.any(
    (operation) => const {
      CatalogMapOperation.area,
      CatalogMapOperation.nearby,
      CatalogMapOperation.radius,
      CatalogMapOperation.address,
      CatalogMapOperation.resolveUrl,
    }.contains(operation),
  );
  bool get loadingRoute => loading.contains(CatalogMapOperation.route);
  @override
  List<Object?> get props => [places, clusters, loading, message, results];
}
