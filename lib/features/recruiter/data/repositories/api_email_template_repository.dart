import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/config/mock_fallback.dart';
import '../../../../core/network/dio_provider.dart';
import '../../domain/models/email_template_model.dart';
import '../../domain/repositories/email_template_repository.dart';
import 'mock_email_template_repository.dart';

/// Email templates through the API gateway only (Section 1.1). Reads may fall
/// back to the mock repository when mocks are enabled and the failure is
/// transport/5xx; writes always surface the real error.
class ApiEmailTemplateRepository implements IEmailTemplateRepository {
  final Dio _dio;
  final MockEmailTemplateRepository _fallback = MockEmailTemplateRepository();
  final bool _enableMocks;

  ApiEmailTemplateRepository({Dio? dio, bool? enableMockFallback})
    : _dio = dio ?? DioProvider.instance.dio,
      _enableMocks = enableMockFallback ?? kEnableMocks;

  @override
  Future<List<EmailTemplateModel>> getTemplates() async {
    try {
      final response = await _dio.get('/api/email-templates');
      final raw = response.data;
      final items = raw is List ? raw : const [];
      return items
          .whereType<Map>()
          .map(
            (item) =>
                EmailTemplateModel.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();
    } on DioException catch (e) {
      if (!shouldUseMockFallback(
        enabled: _enableMocks,
        statusCode: e.response?.statusCode,
      )) {
        if (kDebugMode) {
          debugPrint(
            'Fetch email templates through Gateway failed (${e.response?.statusCode ?? e.type}).',
          );
        }
        rethrow;
      }
      return _fallback.getTemplates();
    }
  }

  @override
  Future<EmailTemplateModel> createTemplate({
    required String name,
    required String subject,
    required String body,
  }) async {
    final response = await _dio.post(
      '/api/email-templates',
      data: {'name': name, 'subject': subject, 'body': body},
    );
    return EmailTemplateModel.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  @override
  Future<void> deleteTemplate(String id) async {
    await _dio.delete('/api/email-templates/$id');
  }
}
