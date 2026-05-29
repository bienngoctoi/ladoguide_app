import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'interceptors/auth_interceptor.dart';
import 'interceptors/curl_logger_interceptor.dart';
import 'interceptors/error_interceptor.dart';
import 'interceptors/logging_interceptor.dart';

/// Giống tendoo_services: [Dio] được inject (dễ test), interceptor theo thứ tự
/// auth → xử lý lỗi/401 → log (chỉ debug).
class DioClient {
  DioClient({
    required this.dio,
    required AuthInterceptor authInterceptor,
    required ErrorInterceptor errorInterceptor,
  }) {
    dio.interceptors.addAll([
      authInterceptor,
      errorInterceptor,
      if (kDebugMode) ...[
        LoggingInterceptor(),
        CurlLoggerInterceptor(),
      ],
    ]);
  }

  final Dio dio;
}
