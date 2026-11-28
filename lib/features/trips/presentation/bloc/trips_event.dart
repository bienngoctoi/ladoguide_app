import 'package:equatable/equatable.dart';

abstract class TripsEvent extends Equatable {
  const TripsEvent();
  @override
  List<Object?> get props => [];
}

class TripsRequested extends TripsEvent {
  const TripsRequested({this.city, this.days, this.sort});
  final String? city;
  final int? days;
  final String? sort;
  @override
  List<Object?> get props => [city, days, sort];
}

class TripCreated extends TripsEvent {
  const TripCreated({
    required this.name,
    this.description = '',
    this.isPublic = false,
  });
  final String name, description;
  final bool isPublic;
  @override
  List<Object?> get props => [name, description, isPublic];
}
