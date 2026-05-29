import 'package:dio/dio.dart';

import '../../base/app_exception.dart';
import '../auth_event_bus.dart';

class ErrorInterceptor extends Interceptor {
  ErrorInterceptor(this._authEventBus);

  final AuthEventBus _authEventBus;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final statusCode = err.response?.statusCode;
    if (statusCode == 401) {
      _authEventBus.emitUnauthorized(
        PendingRequest(
          requestOptions: err.requestOptions,
          handler: handler,
        ),
      );
      return;
    }

    if (err.type == DioExceptionType.connectionTimeout) {
      handler.reject(
        DioException(
          requestOptions: err.requestOptions,
          error: AppException('Connection timeout'),
        ),
      );
      return;
    }
    handler.next(err);
  }
}
