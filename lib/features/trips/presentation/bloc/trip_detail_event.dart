import 'package:equatable/equatable.dart';
import '../../domain/entities/trip_item_input.dart';

abstract class TripDetailEvent extends Equatable {
  const TripDetailEvent(this.id);
  final String id;
  @override
  List<Object?> get props => [id];
}

class TripDetailRequested extends TripDetailEvent {
  const TripDetailRequested(super.id, {this.newlyCreated = false});
  final bool newlyCreated;
  @override
  List<Object?> get props => [id, newlyCreated];
}

class TripSessionChanged extends TripDetailEvent {
  const TripSessionChanged(
    super.id,
    this.sessionGeneration,
    this.authenticated,
  );
  final int sessionGeneration;
  final bool authenticated;
  @override
  List<Object?> get props => [id, sessionGeneration, authenticated];
}

class TripDaysAdded extends TripDetailEvent {
  const TripDaysAdded(super.id, this.dates);
  final List<DateTime> dates;
  @override
  List<Object?> get props => [id, dates];
}

class TripItemsAdded extends TripDetailEvent {
  const TripItemsAdded(super.id, this.date, this.items);
  final DateTime date;
  final List<TripItemInput> items;
  @override
  List<Object?> get props => [id, date, items];
}

class TripItemDeleted extends TripDetailEvent {
  const TripItemDeleted(super.id, this.itemId);
  final String itemId;
  @override
  List<Object?> get props => [id, itemId];
}

class TripOptimized extends TripDetailEvent {
  const TripOptimized(super.id, {this.route = false});
  final bool route;
  @override
  List<Object?> get props => [id, route];
}

class TripCloned extends TripDetailEvent {
  const TripCloned(super.id);
}

class TripDeleted extends TripDetailEvent {
  const TripDeleted(super.id);
}
