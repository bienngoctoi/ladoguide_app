import 'package:equatable/equatable.dart';

enum TripsStatus { initial, loading, success, failure }

enum TripCreationStatus { initial, loading, success, failure }

class TripsState extends Equatable {
  const TripsState({
    this.status = TripsStatus.initial,
    this.trips = const [],
    this.message,
    this.creationStatus = TripCreationStatus.initial,
    this.creationVersion = 0,
    this.creationMessage,
    this.createdId,
  });
  final TripsStatus status;
  final List<Map<String, dynamic>> trips;
  final String? message;
  final TripCreationStatus creationStatus;
  final int creationVersion;
  final String? creationMessage, createdId;
  TripsState copyWith({
    TripsStatus? status,
    List<Map<String, dynamic>>? trips,
    String? message,
    TripCreationStatus? creationStatus,
    int? creationVersion,
    String? creationMessage,
    String? createdId,
  }) => TripsState(
    status: status ?? this.status,
    trips: trips ?? this.trips,
    message: message,
    creationStatus: creationStatus ?? this.creationStatus,
    creationVersion: creationVersion ?? this.creationVersion,
    creationMessage: creationMessage,
    createdId: createdId,
  );
  @override
  List<Object?> get props => [
    status,
    trips,
    message,
    creationStatus,
    creationVersion,
    creationMessage,
    createdId,
  ];
}
