class SessionChangedException implements Exception {
  const SessionChangedException();
}

abstract class AuthRepository {
  Future<void> login({required String email, required String password});

  Future<void> logout();

  Future<bool> isLoggedIn();

  Future<bool> refreshToken();

  /// Ends the local session without making an HTTP request.
  Future<void> clearSession();
}

/// Additional enrollment providers without changing existing session consumers.
abstract interface class AuthEnrollmentRepository {
  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    String? username,
  });
  Future<void> loginWithGoogle(String accessToken);
}
