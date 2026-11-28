import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/base/error_message.dart';
import '../../domain/repositories/catalog_repository.dart';
import 'catalog_map_event.dart';
import 'catalog_map_state.dart';

/// Owns map network requests and the displayed area results. Camera, GPS and
/// controls remain widget-local because they are presentation interactions.
class CatalogMapBloc extends Bloc<CatalogMapEvent, CatalogMapState> {
  CatalogMapBloc(this._repository, {dynamic initialPlaces})
    : super(CatalogMapState(places: initialPlaces)) {
    on<CatalogMapRequested>(_onRequested);
  }
  final CatalogRepository _repository;
  int _areaGeneration = 0;
  final _operationGeneration = <CatalogMapOperation, int>{};

  Future<dynamic> request(CatalogMapRequested event) {
    if (isClosed) return Future<dynamic>.value();
    add(event);
    return event.completion.future;
  }

  Future<void> _onRequested(
    CatalogMapRequested event,
    Emitter<CatalogMapState> emit,
  ) async {
    final operationGeneration =
        (_operationGeneration[event.operation] ?? 0) + 1;
    _operationGeneration[event.operation] = operationGeneration;
    final changesPlaces = const {
      CatalogMapOperation.area,
      CatalogMapOperation.nearby,
      CatalogMapOperation.radius,
    }.contains(event.operation);
    final generation = changesPlaces ? ++_areaGeneration : _areaGeneration;
    emit(
      CatalogMapState(
        results: state.results,
        places: state.places,
        clusters: state.clusters,
        loading: {...state.loading, event.operation},
      ),
    );
    try {
      dynamic clusters;
      final query = Map<String, dynamic>.of(event.query);
      final zoom = query.remove('zoom');
      final data = await switch (event.operation) {
        CatalogMapOperation.area => _repository.mapPlaces(query),
        CatalogMapOperation.nearby => _repository.nearbyPlaces(query),
        CatalogMapOperation.radius => _repository.mapRadius(query),
        CatalogMapOperation.place => _repository.mapPlace(event.id!),
        CatalogMapOperation.address => _repository.geocodeAddress(query),
        CatalogMapOperation.resolveUrl => _repository.resolveGoogleMaps(query),
        CatalogMapOperation.reverse => _repository.reverseGeocode(query),
        CatalogMapOperation.route => _repository.mapRoute(query),
      };
      if (event.operation == CatalogMapOperation.area &&
          generation == _areaGeneration) {
        try {
          clusters = await _repository.mapClusters({...query, 'zoom': zoom});
        } catch (_) {
          // Places remain usable when optional cluster data is unavailable.
          clusters = <dynamic>[];
        }
      }
      if (!emit.isDone) {
        final update = changesPlaces && generation == _areaGeneration;
        final current =
            operationGeneration == _operationGeneration[event.operation];
        emit(
          CatalogMapState(
            results: current
                ? {...state.results, event.operation: data}
                : state.results,
            places: update ? data : state.places,
            clusters: update ? clusters ?? <dynamic>[] : state.clusters,
            loading: current
                ? ({...state.loading}..remove(event.operation))
                : state.loading,
            message: state.message,
          ),
        );
      }
      event.completion.complete(data);
    } catch (error, stack) {
      if (!emit.isDone) {
        final current =
            operationGeneration == _operationGeneration[event.operation];
        emit(
          CatalogMapState(
            results: state.results,
            places: state.places,
            clusters: state.clusters,
            loading: current
                ? ({...state.loading}..remove(event.operation))
                : state.loading,
            message:
                !current || (changesPlaces && generation != _areaGeneration)
                ? state.message
                : ErrorMessage.from(error),
          ),
        );
      }
      event.completion.completeError(error, stack);
    }
  }
}
