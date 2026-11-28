import 'package:equatable/equatable.dart';

enum TripDetailStatus { initial, loading, success, failure }

enum TripActionStatus { initial, loading, success, failure }

class TripDetailState extends Equatable {
  const TripDetailState({
    this.status = TripDetailStatus.initial,
    this.trip = const {},
    this.profile,
    this.message,
    this.actionStatus = TripActionStatus.initial,
    this.actionVersion = 0,
    this.actionMessage,
    this.clonedId,
    this.sessionGeneration = -1,
    this.sessionActive = false,
    this.newlyCreated = false,
  });
  final TripDetailStatus status;
  final Map<String, dynamic> trip;
  final Map<String, dynamic>? profile;
  final String? message;
  final TripActionStatus actionStatus;
  final int actionVersion;
  final String? actionMessage, clonedId;
  final int sessionGeneration;
  final bool sessionActive, newlyCreated;
  bool get canEdit {
    if (!sessionActive) return false;
    if (newlyCreated || trip['can_edit'] == true || trip['is_owner'] == true) {
      return true;
    }
    final owner =
        trip['user_id'] ?? (trip['user'] is Map ? trip['user']['id'] : null);
    final user = profile?['id'];
    return owner != null && user != null && owner.toString() == user.toString();
  }

  TripDetailState copyWith({
    TripDetailStatus? status,
    Map<String, dynamic>? trip,
    Map<String, dynamic>? profile,
    String? message,
    TripActionStatus? actionStatus,
    int? actionVersion,
    String? actionMessage,
    String? clonedId,
    bool clearProfile = false,
    int? sessionGeneration,
    bool? sessionActive,
    bool? newlyCreated,
  }) => TripDetailState(
    status: status ?? this.status,
    trip: trip ?? this.trip,
    profile: clearProfile ? null : profile ?? this.profile,
    message: message,
    actionStatus: actionStatus ?? this.actionStatus,
    actionVersion: actionVersion ?? this.actionVersion,
    actionMessage: actionMessage,
    clonedId: clonedId,
    sessionGeneration: sessionGeneration ?? this.sessionGeneration,
    sessionActive: sessionActive ?? this.sessionActive,
    newlyCreated: newlyCreated ?? this.newlyCreated,
  );
  @override
  List<Object?> get props => [
    status,
    trip,
    profile,
    message,
    actionStatus,
    actionVersion,
    actionMessage,
    clonedId,
    sessionGeneration,
    sessionActive,
    newlyCreated,
  ];
}
