import 'package:equatable/equatable.dart';

import '../../data/models/destination_model.dart';

enum HomeStatus { initial, loading, success, failure }

class HomeState extends Equatable {
  const HomeState({
    this.status = HomeStatus.initial,
    this.destinations = const [],
    this.message,
  });

  final HomeStatus status;
  final List<DestinationModel> destinations;
  final String? message;

  HomeState copyWith({
    HomeStatus? status,
    List<DestinationModel>? destinations,
    String? message,
  }) {
    return HomeState(
      status: status ?? this.status,
      destinations: destinations ?? this.destinations,
      message: message,
    );
  }

  @override
  List<Object?> get props => [status, destinations, message];
}
