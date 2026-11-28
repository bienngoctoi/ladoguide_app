import 'package:equatable/equatable.dart';

enum ProfileActionStatus { initial, loading, success, failure }

class ProfileActionState extends Equatable {
  const ProfileActionState({
    this.status = ProfileActionStatus.initial,
    this.message,
  });
  final ProfileActionStatus status;
  final String? message;
  bool get busy => status == ProfileActionStatus.loading;
  @override
  List<Object?> get props => [status, message];
}
