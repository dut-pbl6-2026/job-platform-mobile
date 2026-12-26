import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/config/mock_fallback.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../collaboration/data/repositories/api_collaboration_repository.dart';
import '../../domain/models/interview_model.dart';
import '../../domain/repositories/interview_repository.dart';
import 'mock_interview_repository.dart';

/// Interviews through the API gateway only (Section 1.1). Reads may fall back to
/// mock data only when mocks are enabled and the failure is transport/5xx.
class ApiInterviewRepository implements IInterviewRepository {
  final Dio _dio;
  final MockInterviewRepository _fallback = MockInterviewRepository();
  final bool _enableMocks;

  ApiInterviewRepository({Dio? dio, bool? enableMockFallback})
    : _dio = dio ?? DioProvider.instance.dio,
      _enableMocks = enableMockFallback ?? kEnableMocks;

  @override
  Future<List<InterviewModel>> getInterviews() async {
    try {
      final response = await _dio.get('/api/interviews');
      final raw = response.data;
      final items = raw is Map<String, dynamic>
          ? (raw['items'] as List<dynamic>? ?? const [])
          : (raw as List<dynamic>? ?? const []);

      return items
          .whereType<Map>()
          .map(
            (item) => InterviewModel.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();
    } on DioException catch (e) {
      if (!shouldUseMockFallback(
        enabled: _enableMocks,
        statusCode: e.response?.statusCode,
      )) {
        if (kDebugMode) {
          debugPrint(
            'Fetch interviews through Gateway failed (${e.response?.statusCode ?? e.type}).',
          );
        }
        rethrow;
      }
      return _fallback.getInterviews();
    }
  }

  @override
  Future<String> getIcs(String interviewId) async {
    final response = await _dio.get<String>(
      '/api/interviews/$interviewId/ics',
      options: Options(responseType: ResponseType.plain),
    );
    return response.data ?? '';
  }

  Future<T> _call<T>(Future<T> Function() request, String fallback) =>
      collaborationCall(
        request,
        fallback: fallback,
        messages: const {
          409: 'Lịch phỏng vấn không còn thay đổi được. Hãy tải lại.',
        },
        codes: const {
          'INTERVIEW_ALREADY_SCHEDULED':
              'Ứng viên đã có lịch phỏng vấn vào giờ này. Hãy chọn giờ khác.',
          'APPLICATION_NOT_INTERVIEWABLE':
              'Hồ sơ này đã có kết quả nên không thể mời phỏng vấn.',
        },
      );

  static bool _inviteSent(Response<dynamic> response) {
    final data = response.data;
    return data is Map && data['inviteSent'] == true;
  }

  @override
  Future<bool> schedule(
    String applicationId,
    InterviewSchedule schedule, {
    required String idempotencyKey,
  }) => _call(
    () async => _inviteSent(
      await _dio.post(
        '/api/interviews',
        data: {
          'applicationId': applicationId,
          'startsAtUtc': schedule.startsAt.toUtc().toIso8601String(),
          'durationMinutes': schedule.durationMinutes,
          'mode': schedule.mode,
          'location': schedule.location,
          'notes': schedule.notes,
          'sendInvite': schedule.sendInvite,
        },
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      ),
    ),
    'Không đặt được lịch phỏng vấn.',
  );

  @override
  Future<bool> reschedule(String interviewId, InterviewSchedule schedule) =>
      _call(
        () async => _inviteSent(
          await _dio.put(
            '/api/interviews/$interviewId',
            data: {
              'startsAtUtc': schedule.startsAt.toUtc().toIso8601String(),
              'durationMinutes': schedule.durationMinutes,
              'sendUpdate': schedule.sendInvite,
            },
          ),
        ),
        'Không đổi được lịch phỏng vấn.',
      );

  @override
  Future<bool> cancel(String interviewId) => _call(
    () async => _inviteSent(
      await _dio.post(
        '/api/interviews/$interviewId/cancel',
        data: {'sendUpdate': true},
      ),
    ),
    'Không hủy được lịch phỏng vấn.',
  );

  @override
  Future<List<InterviewFeedback>> getFeedback(String interviewId) => _call(
    () async {
      final response = await _dio.get('/api/interviews/$interviewId/feedback');
      return [
        for (final item in (response.data as List).whereType<Map>())
          InterviewFeedback.fromJson(Map<String, dynamic>.from(item)),
      ];
    },
    'Không tải được phiếu đánh giá.',
  );

  @override
  Future<void> saveFeedback(
    String interviewId, {
    required List<CompetencyScore> competencies,
    required String recommendation,
    String? notes,
  }) => _call(
    () async => await _dio.put(
      '/api/interviews/$interviewId/feedback',
      data: {
        'competencies': [
          for (final c in competencies) {'name': c.name, 'score': c.score},
        ],
        'recommendation': recommendation,
        'notes': notes,
      },
    ),
    'Không lưu được phiếu đánh giá.',
  );
}
