import 'package:equatable/equatable.dart';

enum DiscoveryStatus { initial, loading, success, failure }

class DiscoveryState extends Equatable {
  const DiscoveryState({
    this.status = DiscoveryStatus.initial,
    this.data,
    this.message,
  });
  final DiscoveryStatus status;
  final dynamic data;
  final String? message;
  @override
  List<Object?> get props => [status, data, message];
}
