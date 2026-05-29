import 'dart:async';

import 'package:dio/dio.dart';

class PendingRequest {
  PendingRequest({
    required this.requestOptions,
    required this.handler,
  });

  final RequestOptions requestOptions;
  final ErrorInterceptorHandler handler;
}

class AuthEventBus {
  final _controller = StreamController<PendingRequest>.broadcast();

  Stream<PendingRequest> get onUnauthorized => _controller.stream;

  void emitUnauthorized(PendingRequest request) => _controller.add(request);

  void dispose() => _controller.close();
}
