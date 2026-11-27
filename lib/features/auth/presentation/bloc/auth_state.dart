import 'package:equatable/equatable.dart';

enum AuthStatus { unauthenticated, authenticated, loading, failure }

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.unauthenticated,
    this.message,
    this.email,
  });

  final AuthStatus status;
  final String? message;
  final String? email;

  AuthState copyWith({
    AuthStatus? status,
    String? message,
    String? email,
    bool clearEmail = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      message: message,
      email: clearEmail ? null : email ?? this.email,
    );
  }

  @override
  List<Object?> get props => [status, message, email];
}
