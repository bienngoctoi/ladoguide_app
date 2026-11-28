import '../../../../core/base/api_response.dart';
import '../../../../core/storage/storage_service.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';
import '../models/auth_token_model.dart';
import '../models/auth_request.dart';

class AuthRepositoryImpl implements AuthRepository, AuthEnrollmentRepository {
  AuthRepositoryImpl(this._remoteDataSource, this._storageService);

  final AuthRemoteDataSource _remoteDataSource;
  final StorageService _storageService;
  Future<void> _storageMutation = Future<void>.value();
  int _revision = 0;
  bool _sessionBlocked = false;

  // Serialize writes so a completed logout also removes an earlier in-flight
  // token save. The revision prevents late login/refresh responses reviving it.
  Future<T> _mutateStorage<T>(Future<T> Function() action) {
    final result = _storageMutation.then((_) => action());
    _storageMutation = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace __) {},
    );
    return result;
  }

  @override
  Future<bool> isLoggedIn() async {
    await _storageMutation;
    if (_sessionBlocked) return false;
    final revision = _revision;
    try {
      final access = await _storageService.getAccessToken();
      final refresh = await _storageService.getRefreshToken();
      return revision == _revision &&
          !_sessionBlocked &&
          access != null &&
          access.trim().isNotEmpty &&
          refresh != null &&
          refresh.trim().isNotEmpty;
    } catch (_) {
      _sessionBlocked = true;
      rethrow;
    }
  }

  @override
  Future<void> login({required String email, required String password}) async {
    final revision = ++_revision;
    _sessionBlocked = true;
    await _mutateStorage(_storageService.clearTokens);
    try {
      final response = await _remoteDataSource.login(
        LoginRequest(email: email, password: password),
      );
      final token = response.requireData(failureMessage: 'Đăng nhập thất bại');
      await _saveSession(token, revision);
    } catch (_) {
      if (revision == _revision) await _clearAfterFailure();
      rethrow;
    }
  }

  @override
  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    String? username,
  }) {
    return _authenticate(
      () => _remoteDataSource.register(
        RegisterRequest(
          name: name,
          email: email,
          password: password,
          passwordConfirmation: passwordConfirmation,
          username: username,
        ),
      ),
    );
  }

  @override
  Future<void> loginWithGoogle(String accessToken) {
    return _authenticate(
      () => _remoteDataSource.loginWithGoogle(GoogleLoginRequest(accessToken)),
    );
  }

  Future<void> _authenticate(
    Future<ApiResponse<AuthTokenModel>> Function() request,
  ) async {
    final revision = ++_revision;
    _sessionBlocked = true;
    await _mutateStorage(_storageService.clearTokens);
    try {
      final response = await request();
      final token = response.requireData(
        failureMessage:
            response.message ?? 'Không thể đăng nhập. Vui lòng thử lại.',
      );
      await _saveSession(token, revision);
    } catch (_) {
      if (revision == _revision) await _clearAfterFailure();
      rethrow;
    }
  }

  Future<void> _saveSession(AuthTokenModel token, int revision) {
    return _mutateStorage(() async {
      if (revision != _revision) throw const SessionChangedException();
      await _storageService.saveTokens(
        accessToken: token.accessToken,
        refreshToken: token.refreshToken,
      );
      if (revision != _revision) {
        await _storageService.clearTokens();
        throw const SessionChangedException();
      }
      _sessionBlocked = false;
    });
  }

  Future<void> _clearAfterFailure() async {
    try {
      await clearSession();
    } catch (_) {
      // The session remains blocked even if the device cannot delete storage.
    }
  }

  @override
  Future<bool> refreshToken() async {
    if (_sessionBlocked) return false;
    final revision = _revision;
    try {
      final refresh = await _storageService.getRefreshToken();
      if (refresh == null || refresh.trim().isEmpty) return false;
      final response = await _remoteDataSource.refreshToken(
        RefreshTokenRequest(refresh),
      );
      final token = response.requireData(
        failureMessage: 'Không thể khôi phục phiên đăng nhập',
      );
      await _saveSession(token, revision);
      return true;
    } catch (_) {
      if (revision == _revision) await _clearAfterFailure();
      rethrow;
    }
  }

  @override
  Future<void> clearSession() {
    ++_revision;
    _sessionBlocked = true;
    return _mutateStorage(_storageService.clearTokens);
  }

  @override
  Future<void> logout() async {
    String? refresh;
    String? access;
    try {
      access = await _storageService.getAccessToken();
      refresh = await _storageService.getRefreshToken();
    } catch (_) {
      // Local cleanup must still run when secure storage cannot be read.
    }
    await clearSession();
    if (refresh != null && refresh.isNotEmpty) {
      try {
        await _remoteDataSource.logout(
          RefreshTokenRequest(refresh),
          authorization: access == null ? null : 'Bearer $access',
        );
      } catch (_) {
        // Server revocation is best effort; the local session has ended.
      }
    }
  }
}
