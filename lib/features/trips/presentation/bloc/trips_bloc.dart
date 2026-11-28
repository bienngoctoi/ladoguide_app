import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/base/error_message.dart';
import '../../domain/repositories/trips_repository.dart';
import 'trips_event.dart';
import 'trips_state.dart';

class TripsBloc extends Bloc<TripsEvent, TripsState> {
  TripsBloc(this._repository) : super(const TripsState()) {
    on<TripsRequested>(_onRequested);
    on<TripCreated>(_onCreated);
  }
  final TripsRepository _repository;
  int _generation = 0;
  Future<void> _onRequested(
    TripsRequested event,
    Emitter<TripsState> emit,
  ) async {
    final generation = ++_generation;
    emit(state.copyWith(status: TripsStatus.loading));
    try {
      final trips = await _repository.publicTrips(
        city: event.city,
        days: event.days,
        sort: event.sort,
      );
      if (!emit.isDone && generation == _generation) {
        emit(state.copyWith(status: TripsStatus.success, trips: trips));
      }
    } catch (error) {
      if (!emit.isDone && generation == _generation) {
        emit(
          state.copyWith(
            status: TripsStatus.failure,
            message: ErrorMessage.from(error),
          ),
        );
      }
    }
  }

  Future<void> _onCreated(TripCreated event, Emitter<TripsState> emit) async {
    if (state.creationStatus == TripCreationStatus.loading) return;
    final version = state.creationVersion + 1;
    emit(
      state.copyWith(
        creationStatus: TripCreationStatus.loading,
        creationVersion: version,
      ),
    );
    try {
      final trip = await _repository.create(
        name: event.name,
        description: event.description,
        isPublic: event.isPublic,
      );
      if (!emit.isDone) {
        emit(
          state.copyWith(
            creationStatus: TripCreationStatus.success,
            createdId: (trip['id'] ?? trip['trip_id'])?.toString(),
          ),
        );
      }
    } catch (error) {
      if (!emit.isDone) {
        emit(
          state.copyWith(
            creationStatus: TripCreationStatus.failure,
            creationMessage: ErrorMessage.from(error),
          ),
        );
      }
    }
  }
}
