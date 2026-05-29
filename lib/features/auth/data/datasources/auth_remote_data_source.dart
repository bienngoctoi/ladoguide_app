import '../../../../core/services/network_service.dart';
import '../models/auth_token_model.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(this._networkService);

  final NetworkService _networkService;

  Future<AuthTokenModel> login({
    required String email,
    required String password,
  }) async {
    final response = await _networkService.post<AuthTokenModel>(
      '/auth/login',
      body: {
        'email': email,
        'password': password,
      },
      mapper: (raw) => AuthTokenModel.fromJson(raw as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<AuthTokenModel> refreshToken(String refreshToken) async {
    final response = await _networkService.post<AuthTokenModel>(
      '/auth/refresh',
      body: {'refresh_token': refreshToken},
      mapper: (raw) => AuthTokenModel.fromJson(raw as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<void> logout(String refreshToken) async {
    await _networkService.post<dynamic>(
      '/auth/logout',
      body: {'refresh_token': refreshToken},
    );
  }
}
