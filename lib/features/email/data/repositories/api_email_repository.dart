import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/config/mock_fallback.dart';
import '../../../../core/error/save_failure.dart';
import '../../../../core/network/dio_provider.dart';
import '../../domain/models/email_models.dart';
import '../../domain/repositories/email_repository.dart';
import 'mock_email_repository.dart';

/// Inbox through the API gateway only (Section 1.1). Reads may fall back to the
/// mock inbox when mocks are enabled and the failure is transport/5xx; replies
/// and downloads always surface the real error.
class ApiEmailRepository implements IEmailRepository {
  final Dio _dio;
  final MockEmailRepository _fallback = MockEmailRepository();
  final bool _enableMocks;

  ApiEmailRepository({Dio? dio, bool? enableMockFallback})
    : _dio = dio ?? DioProvider.instance.dio,
      _enableMocks = enableMockFallback ?? kEnableMocks;

  static const _base = '/api/notifications/email/threads';

  @override
  Future<EmailThreadPage> getThreads({int page = 1, int size = 20}) async {
    try {
      final response = await _dio.get(
        _base,
        queryParameters: {'page': page, 'size': size},
      );
      return EmailThreadPage.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      if (!shouldUseMockFallback(
        enabled: _enableMocks,
        statusCode: e.response?.statusCode,
      )) {
        if (kDebugMode) {
          debugPrint(
            'Fetch email threads through Gateway failed (${e.response?.statusCode ?? e.type}).',
          );
        }
        rethrow;
      }
      return _fallback.getThreads(page: page, size: size);
    }
  }

  @override
  Future<EmailThreadDetail> getThread(String threadId) async {
    try {
      final response = await _dio.get('$_base/$threadId');
      return EmailThreadDetail.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      if (!shouldUseMockFallback(
        enabled: _enableMocks,
        statusCode: e.response?.statusCode,
      )) {
        rethrow;
      }
      return _fallback.getThread(threadId);
    }
  }

  @override
  Future<void> reply(
    String threadId,
    String text, {
    required String idempotencyKey,
  }) async {
    try {
      await _dio.post(
        '$_base/$threadId/reply',
        data: {'text': text, 'idempotencyKey': idempotencyKey},
      );
    } on DioException catch (e) {
      throw SaveFailure.fromDio(
        e,
        fallback: 'Không gửi được trả lời.',
        messages: const {
          404: 'Bạn không còn tham gia cuộc trao đổi này.',
          409: 'Không có người nhận nào khác trong cuộc trao đổi này.',
          503: 'Dịch vụ email đang tạm ngừng. Nội dung vẫn được giữ lại.',
        },
      );
    }
  }

  @override
  Future<Uint8List> downloadAttachment(
    String threadId,
    String attachmentId,
  ) async {
    try {
      final response = await _dio.get<List<int>>(
        '$_base/$threadId/attachments/$attachmentId',
        options: Options(responseType: ResponseType.bytes),
      );
      return Uint8List.fromList(response.data ?? const []);
    } on DioException catch (e) {
      throw SaveFailure.fromDio(
        e,
        fallback: 'Không tải được tệp đính kèm.',
        messages: const {404: 'Tệp đính kèm đã hết hạn lưu trữ.'},
      );
    }
  }
}
