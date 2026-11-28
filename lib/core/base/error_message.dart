import 'package:dio/dio.dart';
import 'app_exception.dart';

/// User-facing network and validation messages shared by presentation blocs.
class ErrorMessage {
  static String from(Object error) {
    if (error is AppException) return error.message;
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map) {
        final errors = data['errors'];
        if (errors is Map && errors.isNotEmpty) {
          return errors.values
              .map((e) => e is List ? e.join(' ') : '$e')
              .join('\n');
        }
        if (data['message'] is String) return data['message'] as String;
      }
      if (error.response?.statusCode == 401) {
        return 'Vui lòng đăng nhập để tiếp tục.';
      }
      if (error.response?.statusCode == 403) {
        return 'Bạn không có quyền thực hiện thao tác này.';
      }
      if (error.response?.statusCode == 404) {
        return 'Nội dung này không còn tồn tại.';
      }
      if (error.response?.statusCode == 429) {
        return 'Bạn thao tác quá nhanh. Vui lòng thử lại sau.';
      }
      return 'Không kết nối được máy chủ. Kiểm tra mạng và thử lại.';
    }
    if (error is FormatException) {
      return 'Dữ liệu chưa đúng định dạng. Vui lòng thử lại.';
    }
    return 'Chưa thực hiện được thao tác. Vui lòng thử lại.';
  }
}
