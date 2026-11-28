import 'package:dio/dio.dart';

/// The only error type the UI needs to know about.
/// [message] is safe to show to the user.
class AppException implements Exception {
  const AppException(this.message, {this.statusCode, this.cause});

  final String message;
  final int? statusCode;
  final Object? cause;

  factory AppException.fromDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return AppException('The server took too long to respond.', cause: e);
      case DioExceptionType.connectionError:
        return AppException(
          'Cannot reach the server. Is the API running?',
          cause: e,
        );
      case DioExceptionType.badResponse:
        final status = e.response?.statusCode;
        final data = e.response?.data;
        final serverMessage =
            data is Map<String, dynamic> && data['message'] is String
            ? data['message'] as String
            : null;
        return AppException(
          switch (status) {
            404 => 'Not found.',
            422 => serverMessage ?? 'The request was invalid.',
            429 => 'Too many requests. Please wait a minute and try again.',
            // Our API sends a user-facing message with 503 (e.g. AI unavailable).
            503 =>
              serverMessage ?? 'Service unavailable. Please try again later.',
            final s? when s >= 500 => 'Server error. Please try again later.',
            _ => serverMessage ?? 'Request failed ($status).',
          },
          statusCode: status,
          cause: e,
        );
      case DioExceptionType.cancel:
        return AppException('The request was cancelled.', cause: e);
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return AppException(
          'Something went wrong. Please try again.',
          cause: e,
        );
    }
  }

  @override
  String toString() => 'AppException($statusCode): $message';
}
