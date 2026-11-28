import 'package:equatable/equatable.dart';

enum ProfileStatus { initial, loading, success, failure }

class ProfileState extends Equatable {
  const ProfileState({
    this.status = ProfileStatus.initial,
    this.profile = const {},
    this.message,
  });
  final ProfileStatus status;
  final Map<String, dynamic> profile;
  final String? message;

  ProfileState copyWith({
    ProfileStatus? status,
    Map<String, dynamic>? profile,
    String? message,
  }) => ProfileState(
    status: status ?? this.status,
    profile: profile ?? this.profile,
    message: message,
  );

  @override
  List<Object?> get props => [status, profile, message];
}
