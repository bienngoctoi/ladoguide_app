import '../../../../core/storage/storage_service.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._remoteDataSource, this._storageService);

  final AuthRemoteDataSource _remoteDataSource;
  final StorageService _storageService;

  @override
  Future<bool> isLoggedIn() async {
    final token = await _storageService.getAccessToken();
    return token != null && token.isNotEmpty;
  }

  @override
  Future<void> login({
    required String email,
    required String password,
  }) async {
    final token = await _remoteDataSource.login(email: email, password: password);
    await _storageService.saveTokens(
      accessToken: token.accessToken,
      refreshToken: token.refreshToken,
    );
  }

  Future<bool> refreshToken() async {
    final refreshToken = await _storageService.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) return false;
    final token = await _remoteDataSource.refreshToken(refreshToken);
    await _storageService.saveTokens(
      accessToken: token.accessToken,
      refreshToken: token.refreshToken,
    );
    return true;
  }

  @override
  Future<void> logout() async {
    final refreshToken = await _storageService.getRefreshToken();
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _remoteDataSource.logout(refreshToken);
    }
    await _storageService.clearTokens();
  }
}
