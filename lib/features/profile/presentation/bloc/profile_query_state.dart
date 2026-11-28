import 'package:equatable/equatable.dart';

enum ProfileQueryStatus { initial, loading, success, failure }

class ProfileQueryState extends Equatable {
  const ProfileQueryState({
    this.status = ProfileQueryStatus.initial,
    this.data,
    this.message,
  });

  final ProfileQueryStatus status;
  final dynamic data;
  final String? message;

  @override
  List<Object?> get props => [status, data, message];
}
