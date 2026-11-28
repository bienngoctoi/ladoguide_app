import 'dart:async';

import 'package:dio/dio.dart';

/// Shared request metadata, also used by replayed and authentication requests.
abstract final class AuthRequestPolicy {
  static const skipRecovery = 'skipAuthRecovery';
  static const retried = 'authRetried';

  static bool isAuthEndpoint(RequestOptions options) {
    final path = Uri.parse(options.path).path.replaceAll(RegExp(r'/+$'), '');
    return const [
      '/auth/login',
      '/auth/register',
      '/auth/google',
      '/auth/refresh',
      '/auth/logout',
    ].any((endpoint) => path.endsWith(endpoint));
  }
}

class PendingRequest {
  PendingRequest({
    required this.requestOptions,
    required this.handler,
    this.error,
  });

  final RequestOptions requestOptions;
  final ErrorInterceptorHandler handler;
  final DioException? error;
}

class AuthEventBus {
  // Deliver to the coordinator before disposal can cancel a queued event.
  final _controller = StreamController<PendingRequest>.broadcast(sync: true);

  Stream<PendingRequest> get onUnauthorized => _controller.stream;

  bool emitUnauthorized(PendingRequest request) {
    if (_controller.isClosed || !_controller.hasListener) return false;
    _controller.add(request);
    return true;
  }

  void dispose() => _controller.close();
}
