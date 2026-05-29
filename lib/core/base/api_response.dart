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
    return ApiResponse<T>(
      success: (json['success'] as bool?) ?? false,
      data: mapper != null ? mapper(json['data']) : json['data'] as T?,
      meta: json['meta'] as Map<String, dynamic>?,
      message: json['message'] as String?,
      errors: json['errors'] as Map<String, dynamic>?,
    );
  }
}
