import 'app_exception.dart';

/// Shared API envelope. The mapper signature is also understood by Retrofit.
class ApiResponse<T> {
  const ApiResponse({
    required this.success,
    this.data,
    this.meta,
    this.message,
    this.errors,
  });

  final bool success;
  final T? data;
  final Map<String, dynamic>? meta;
  final String? message;
  final Map<String, dynamic>? errors;

  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(dynamic raw)? mapper,
  ) {
    final success = json['success'];
    if (success is! bool) {
      throw const FormatException(
        'API response must contain a boolean success.',
      );
    }
    return ApiResponse<T>(
      success: success,
      // Business errors often omit data. Never attempt to map their payload.
      data: success && json['data'] != null
          ? (mapper != null ? mapper(json['data']) : json['data'] as T?)
          : null,
      meta: json['meta'] as Map<String, dynamic>?,
      message: json['message'] as String?,
      errors: json['errors'] as Map<String, dynamic>?,
    );
  }

  T requireData({required String failureMessage}) {
    if (!success) throw AppException(failureMessage);
    final value = data;
    if (value == null) {
      throw const FormatException('Missing API response data.');
    }
    return value;
  }
}

/// An envelope for lists of JSON objects. Validates the collection before
/// Retrofit's item mapper runs, rather than treating malformed data as empty.
class ApiListResponse<T> extends ApiResponse<List<T>> {
  const ApiListResponse({
    required super.success,
    super.data,
    super.meta,
    super.message,
    super.errors,
  });

  factory ApiListResponse.fromJson(
    Map<String, dynamic> json,
    T Function(dynamic raw) mapper,
  ) {
    final response = ApiResponse<List<T>>.fromJson(json, (raw) {
      if (raw is! List) {
        throw const FormatException('API response data must be a list.');
      }
      return raw.map((item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('API list items must be JSON objects.');
        }
        return mapper(item);
      }).toList();
    });
    return ApiListResponse<T>(
      success: response.success,
      data: response.data,
      meta: response.meta,
      message: response.message,
      errors: response.errors,
    );
  }
}
