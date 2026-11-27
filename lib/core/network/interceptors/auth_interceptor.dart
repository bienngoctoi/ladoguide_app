import 'package:dio/dio.dart';

import '../../storage/storage_service.dart';
import '../auth_event_bus.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._storageService);

  final StorageService _storageService;

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      // A replay may carry the expired token in its old RequestOptions.
      final logout = Uri.parse(
        options.path,
      ).path.replaceAll(RegExp(r'/+$'), '').endsWith('/auth/logout');
      if (!logout) {
        options.headers.removeWhere(
          (key, _) => key.toLowerCase() == 'authorization',
        );
      }
      if (!AuthRequestPolicy.isAuthEndpoint(options)) {
        final token = await _storageService.getAccessToken();
        if (token != null && token.trim().isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
      }
      handler.next(options);
    } catch (error, stackTrace) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: error,
          stackTrace: stackTrace,
          message: 'Unable to read the stored session.',
        ),
      );
    }
  }
}
