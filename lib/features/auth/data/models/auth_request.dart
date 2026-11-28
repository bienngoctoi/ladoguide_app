/// JSON request bodies consumed by the generated Retrofit client.
class LoginRequest {
  const LoginRequest({required this.email, required this.password});

  final String email;
  final String password;

  Map<String, dynamic> toJson() => {'email': email, 'password': password};
}

class RefreshTokenRequest {
  const RefreshTokenRequest(this.refreshToken);

  final String refreshToken;

  Map<String, dynamic> toJson() => {'refresh_token': refreshToken};
}

class RegisterRequest {
  const RegisterRequest({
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
  Map<String, dynamic> toJson() => {
    'name': name,
    'email': email,
    'password': password,
    'password_confirmation': passwordConfirmation,
    if (username != null && username!.isNotEmpty) 'username': username,
  };
}

class GoogleLoginRequest {
  const GoogleLoginRequest(this.accessToken);
  final String accessToken;
  Map<String, dynamic> toJson() => {'access_token': accessToken};
}
