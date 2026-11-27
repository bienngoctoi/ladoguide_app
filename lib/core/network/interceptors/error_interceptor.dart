import 'package:dio/dio.dart';

import '../auth_event_bus.dart';

class ErrorInterceptor extends Interceptor {
  ErrorInterceptor(this._authEventBus);

  final AuthEventBus _authEventBus;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final options = err.requestOptions;
    if (err.response?.statusCode == 401 &&
        options.extra[AuthRequestPolicy.skipRecovery] != true &&
        options.extra[AuthRequestPolicy.retried] != true &&
        !AuthRequestPolicy.isAuthEndpoint(options)) {
      if (_authEventBus.emitUnauthorized(
        PendingRequest(requestOptions: options, handler: handler, error: err),
      )) {
        return;
      }
    }
    // Preserve status, response, timeout/cancellation type and original error.
    handler.next(err);
  }
}
