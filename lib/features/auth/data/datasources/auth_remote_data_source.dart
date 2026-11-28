import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';

import '../../../../core/base/api_response.dart';
import '../../../../core/network/auth_event_bus.dart';
import '../models/auth_request.dart';
import '../models/auth_token_model.dart';

part 'auth_remote_data_source.g.dart';

@RestApi()
abstract class AuthRemoteDataSource {
  factory AuthRemoteDataSource(Dio dio, {String? baseUrl}) =
      _AuthRemoteDataSource;

  @POST('/auth/login')
  @Extra({AuthRequestPolicy.skipRecovery: true})
  Future<ApiResponse<AuthTokenModel>> login(@Body() LoginRequest request);

  @POST('/auth/register')
  @Extra({AuthRequestPolicy.skipRecovery: true})
  Future<ApiResponse<AuthTokenModel>> register(@Body() RegisterRequest request);

  @POST('/auth/google')
  @Extra({AuthRequestPolicy.skipRecovery: true})
  Future<ApiResponse<AuthTokenModel>> loginWithGoogle(
    @Body() GoogleLoginRequest request,
  );

  @POST('/auth/refresh')
  @Extra({AuthRequestPolicy.skipRecovery: true})
  Future<ApiResponse<AuthTokenModel>> refreshToken(
    @Body() RefreshTokenRequest request,
  );

  @POST('/auth/logout')
  @Extra({AuthRequestPolicy.skipRecovery: true})
  Future<void> logout(
    @Body() RefreshTokenRequest request, {
    @Header('Authorization') String? authorization,
  });
}
