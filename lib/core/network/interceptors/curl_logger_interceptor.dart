import 'dart:convert';
import 'dart:developer';

import 'package:dio/dio.dart';

import 'log_redactor.dart';

/// In lệnh cURL tương đương request (dễ copy debug). Tham khảo tendoo_services.
/// Không mutate `RequestOptions`/FormData — chỉ đọc để in log.
class CurlLoggerInterceptor extends Interceptor {
  CurlLoggerInterceptor({
    this.printOnSuccess = true,
    this.convertFormData = true,
    void Function(String)? logMessage,
  }) : _logMessage = logMessage ?? _defaultLog;

  final bool printOnSuccess;
  final bool convertFormData;
  final void Function(String) _logMessage;

  static void _defaultLog(String message) => log(message, name: 'Dio.cURL');

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _log(err.requestOptions);
    handler.next(err);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (printOnSuccess) {
      _log(response.requestOptions);
    }
    handler.next(response);
  }

  void _log(RequestOptions options) {
    try {
      _logMessage(_cURLRepresentation(options));
    } catch (_) {
      // Raw exception messages may contain credentials from the request.
      _logMessage('Không tạo được cURL');
    }
  }

  String _cURLRepresentation(RequestOptions options) {
    final components = <String>['curl -i'];
    if (options.method.toUpperCase() != 'GET') {
      components.add('-X ${_quote(options.method)}');
    }

    LogRedactor.map(options.headers).forEach((k, v) {
      components.add('-H ${_quote('$k: $v')}');
    });

    final payload = options.data;
    if (payload != null) {
      final safePayload = payload is FormData && !convertFormData
          ? '[multipart body omitted]'
          : LogRedactor.body(payload);
      components.add('-d ${_quote(jsonEncode(safePayload))}');
    }

    components.add(_quote(LogRedactor.uri(options.uri).toString()));

    return components.join(' \\\n');
  }

  // A copied diagnostic must not execute shell substitutions in request data.
  String _quote(String value) => "'${value.replaceAll("'", "'\\''")}'";
}
