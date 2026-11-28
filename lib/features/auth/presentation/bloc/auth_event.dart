import 'package:equatable/equatable.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

class AuthStarted extends AuthEvent {}

class AuthLoginRequested extends AuthEvent {
  const AuthLoginRequested(this.email, this.password);
  final String email;
  final String password;
  @override
  List<Object?> get props => [email, password];
}

class AuthLogoutRequested extends AuthEvent {}

class AuthRegisterRequested extends AuthEvent {
  const AuthRegisterRequested({
    required this.name,
    required this.email,
    required this.password,
    required this.passwordConfirmation,
    this.username,
  });
  final String name;
  final String email;
  final String password;
  final String passwordConfirmation;
  final String? username;
  @override
  List<Object?> get props => [
    name,
    email,
    password,
    passwordConfirmation,
    username,
  ];
}

class AuthGoogleLoginRequested extends AuthEvent {
  const AuthGoogleLoginRequested(this.accessToken, this.email);
  final String accessToken;
  final String email;
  @override
  List<Object?> get props => [accessToken, email];
}
