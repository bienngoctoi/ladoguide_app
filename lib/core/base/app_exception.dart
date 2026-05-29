class AppException implements Exception {
  AppException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'AppException(statusCode: $statusCode, message: $message)';
}

class UnauthorizedException extends AppException {
  UnauthorizedException([super.message = 'Unauthorized']) : super(statusCode: 401);
}
