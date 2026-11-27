import 'dart:developer';

import 'package:dio/dio.dart';

import 'log_redactor.dart';

class LoggingInterceptor extends Interceptor {
  LoggingInterceptor({void Function(String)? logMessage})
    : _logMessage = logMessage ?? _defaultLog;

  final void Function(String) _logMessage;

  static void _defaultLog(String message) => log(message, name: 'Dio');

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    _logMessage(
      '[REQ] ${options.method} ${LogRedactor.uri(options.uri)}\n'
      'headers=${LogRedactor.map(options.headers)}\n'
      'query=${LogRedactor.map(options.queryParameters)}\n'
      'body=${LogRedactor.encode(options.data)}',
    );
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    _logMessage(
      '[RES] ${response.statusCode} ${response.requestOptions.method} ${LogRedactor.uri(response.requestOptions.uri)}\n'
      'data=${LogRedactor.encode(response.data)}',
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _logMessage(
      '[ERR] ${err.response?.statusCode} ${err.requestOptions.method} ${LogRedactor.uri(err.requestOptions.uri)}\n'
      'type=${err.type.name}\n'
      'data=${LogRedactor.encode(err.response?.data)}',
    );
    handler.next(err);
  }
}
