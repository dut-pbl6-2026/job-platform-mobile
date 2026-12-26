import 'package:dio/dio.dart';

import 'error_mapper.dart';

/// A failed write, ready to show: a Vietnamese [message] plus the server's
/// per-field validation messages, keyed by lower-cased field name.
class SaveFailure implements Exception {
  const SaveFailure(this.message, {this.fields = const {}, this.statusCode});

  final String message;
  final Map<String, String> fields;
  final int? statusCode;

  /// [codes] overrides the copy for the server's `errorCode`, then
  /// [messages] overrides the copy for a status code. A `409` without one shows
  /// the server's `message`; ProblemDetails text is never shown.
  factory SaveFailure.fromDio(
    DioException e, {
    required String fallback,
    Map<int, String> messages = const {},
    Map<String, String> codes = const {},
  }) {
    final status = e.response?.statusCode;
    final data = e.response?.data;
    final fields = <String, String>{};
    if (status == 400 && data is Map && data['errors'] is Map) {
      (data['errors'] as Map).forEach((key, value) {
        final text = value is List ? value.join(' ') : value.toString();
        fields[key.toString().replaceFirst(r'$.', '').toLowerCase()] = text;
      });
    }
    final serverMessage = data is Map ? data['message']?.toString() : null;
    final message =
        codes[data is Map ? data['errorCode'] : null] ??
        messages[status] ??
        switch (status) {
          403 => 'Bạn không có quyền thực hiện thao tác này.',
          404 => 'Mục này không còn tồn tại. Vui lòng tải lại.',
          409 when serverMessage != null => serverMessage,
          429 => rateLimitedMessage,
          null => 'Lỗi kết nối mạng, vui lòng thử lại.',
          _ => fallback,
        };
    return SaveFailure(message, fields: fields, statusCode: status);
  }

  @override
  String toString() => 'SaveFailure($statusCode): $message';
}
