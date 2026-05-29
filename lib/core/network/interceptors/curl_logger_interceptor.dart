import 'dart:convert';
import 'dart:developer';

import 'package:dio/dio.dart';

/// In lệnh cURL tương đương request (dễ copy debug). Tham khảo tendoo_services.
/// Không mutate `RequestOptions`/FormData — chỉ đọc để in log.
class CurlLoggerInterceptor extends Interceptor {
  CurlLoggerInterceptor({
    this.printOnSuccess = true,
    this.convertFormData = true,
  });

  final bool printOnSuccess;
  final bool convertFormData;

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
      log(_cURLRepresentation(options), name: 'Dio.cURL');
    } catch (e, st) {
      log(
        'Không tạo được cURL',
        name: 'Dio.cURL',
        error: e,
        stackTrace: st,
      );
    }
  }

  String _cURLRepresentation(RequestOptions options) {
    final components = <String>['curl -i'];
    if (options.method.toUpperCase() != 'GET') {
      components.add('-X ${options.method}');
    }

    options.headers.forEach((k, v) {
      if (k.toLowerCase() != 'cookie') {
        components.add('-H "$k: $v"');
      }
    });

    dynamic payload = options.data;
    if (payload != null) {
      if (payload is FormData && convertFormData) {
        payload = {for (final f in payload.fields) f.key: f.value};
      }
      final data = json.encode(payload).replaceAll('"', '\\"');
      components.add('-d "$data"');
    }

    components.add('"${options.uri}"');

    return components.join(' \\\n');
  }
}
