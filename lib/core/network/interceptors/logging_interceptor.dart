import 'dart:convert';
import 'dart:developer';

import 'package:dio/dio.dart';

class LoggingInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    log(
      '[REQ] ${options.method} ${options.uri}\n'
      'headers=${options.headers}\n'
      'query=${options.queryParameters}\n'
      'body=${_safeEncode(options.data)}',
      name: 'Dio',
    );
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    log(
      '[RES] ${response.statusCode} ${response.requestOptions.method} ${response.requestOptions.uri}\n'
      'data=${_safeEncode(response.data)}',
      name: 'Dio',
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    log(
      '[ERR] ${err.response?.statusCode} ${err.requestOptions.method} ${err.requestOptions.uri}\n'
      'message=${err.message}\n'
      'data=${_safeEncode(err.response?.data)}',
      name: 'Dio',
    );
    handler.next(err);
  }

  String _safeEncode(Object? value) {
    if (value == null) return 'null';
    try {
      return const JsonEncoder.withIndent('  ').convert(value);
    } catch (_) {
      return value.toString();
    }
  }
}
