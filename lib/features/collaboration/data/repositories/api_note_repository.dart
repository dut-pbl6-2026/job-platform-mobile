import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/config/mock_fallback.dart';
import '../../../../core/network/dio_provider.dart';
import '../../domain/models/note_model.dart';
import '../../domain/repositories/note_repository.dart';
import 'api_collaboration_repository.dart';
import 'mock_note_repository.dart';

/// Hiring notes through the API gateway only (Section 1.1). Reads may fall back
/// to the mock repository when mocks are enabled and the failure is transport/5xx;
/// writes always surface the real error.
class ApiNoteRepository implements INoteRepository {
  final Dio _dio;
  final MockNoteRepository _fallback = MockNoteRepository();
  final bool _enableMocks;

  ApiNoteRepository({Dio? dio, bool? enableMockFallback})
    : _dio = dio ?? DioProvider.instance.dio,
      _enableMocks = enableMockFallback ?? kEnableMocks;

  @override
  Future<List<NoteModel>> getNotes(String applicationId) async {
    try {
      final response = await _dio.get(
        '/api/applications/$applicationId/notes',
        queryParameters: {'size': 100},
      );
      final raw = response.data;
      final items = raw is Map<String, dynamic>
          ? (raw['items'] as List<dynamic>? ?? const [])
          : (raw as List<dynamic>? ?? const []);

      return items
          .whereType<Map>()
          .map((item) => NoteModel.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } on DioException catch (e) {
      if (!shouldUseMockFallback(
        enabled: _enableMocks,
        statusCode: e.response?.statusCode,
      )) {
        if (kDebugMode) {
          debugPrint(
            'Fetch notes through Gateway failed (${e.response?.statusCode ?? e.type}).',
          );
        }
        rethrow;
      }
      return _fallback.getNotes(applicationId);
    }
  }

  @override
  Future<NoteModel> addNote(
    String applicationId, {
    required String body,
    String visibility = 'Team',
    String? parentNoteId,
  }) => collaborationCall(() async {
    final response = await _dio.post(
      '/api/applications/$applicationId/notes',
      data: {
        'body': body,
        'visibility': visibility,
        'parentNoteId': parentNoteId,
      },
    );
    return NoteModel.fromJson(Map<String, dynamic>.from(response.data as Map));
  }, fallback: 'Không gửi được ghi chú.');

  @override
  Future<void> updateNote(String applicationId, String noteId, String body) =>
      collaborationCall(
        () => _dio.put(
          '/api/applications/$applicationId/notes/$noteId',
          data: {'body': body},
        ),
        fallback: 'Không lưu được ghi chú.',
      );

  @override
  Future<void> deleteNote(String applicationId, String noteId) =>
      collaborationCall(
        () => _dio.delete('/api/applications/$applicationId/notes/$noteId'),
        fallback: 'Không xóa được ghi chú.',
      );
}
