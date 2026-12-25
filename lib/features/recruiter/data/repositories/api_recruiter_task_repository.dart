import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/config/mock_fallback.dart';
import '../../../../core/error/save_failure.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../collaboration/data/repositories/api_collaboration_repository.dart';
import '../../domain/models/recruiter_task.dart';
import '../../domain/repositories/recruiter_task_repository.dart';
import 'mock_recruiter_task_repository.dart';

/// Tasks through the API gateway only (Section 1.1). Reads fall back to the mock
/// repository only when mocks are enabled and the failure is transport/5xx;
/// writes always surface the real error.
class ApiRecruiterTaskRepository implements IRecruiterTaskRepository {
  final Dio _dio;
  final MockRecruiterTaskRepository _fallback = MockRecruiterTaskRepository();
  final bool _enableMocks;

  ApiRecruiterTaskRepository({Dio? dio, bool? enableMockFallback})
    : _dio = dio ?? DioProvider.instance.dio,
      _enableMocks = enableMockFallback ?? kEnableMocks;

  static List<RecruiterTask> _parse(Object? raw) {
    final items = raw is Map ? raw['items'] : raw;
    return [
      if (items is List)
        for (final item in items.whereType<Map>())
          RecruiterTask.fromJson(Map<String, dynamic>.from(item)),
    ];
  }

  @override
  Future<List<RecruiterTask>> getMyTasks({
    String? status,
    bool overdue = false,
  }) async {
    try {
      final response = await _dio.get(
        '/api/tasks/mine',
        queryParameters: {
          'status': ?status,
          if (overdue) 'overdue': true,
          'size': 100,
        },
      );
      return _parse(response.data);
    } on DioException catch (e) {
      if (!shouldUseMockFallback(
        enabled: _enableMocks,
        statusCode: e.response?.statusCode,
      )) {
        if (kDebugMode) {
          debugPrint(
            'Fetch tasks through Gateway failed (${e.response?.statusCode ?? e.type}).',
          );
        }
        throw SaveFailure.fromDio(
          e,
          fallback: 'Không tải được danh sách công việc.',
          messages: collaborationMessages,
        );
      }
      return _fallback.getMyTasks(status: status, overdue: overdue);
    }
  }

  @override
  Future<List<RecruiterTask>> getApplicationTasks(String applicationId) =>
      collaborationCall(
        () async => _parse(
          (await _dio.get(
            '/api/applications/$applicationId/tasks',
            queryParameters: {'size': 100},
          )).data,
        ),
        fallback: 'Không tải được công việc.',
      );

  Future<void> _write(Future<Response<dynamic>> Function() request) =>
      collaborationCall(
        () async => await request(),
        fallback: 'Không cập nhật được công việc.',
        messages: const {409: 'Trạng thái công việc đã thay đổi. Hãy tải lại.'},
      );

  @override
  Future<void> createTask(String applicationId, Map<String, Object?> body) =>
      _write(
        () => _dio.post('/api/applications/$applicationId/tasks', data: body),
      );

  @override
  Future<void> assignTask(String taskId, String userId) => _write(
    () => _dio.post('/api/tasks/$taskId/assign', data: {'userId': userId}),
  );

  @override
  Future<void> changeStatus(String taskId, TaskAction action) =>
      _write(() => _dio.post('/api/tasks/$taskId/${action.name}'));

  @override
  Future<RecruiterTask> completeTask(String taskId) =>
      collaborationCall(() async {
        final response = await _dio.post('/api/tasks/$taskId/complete');
        return RecruiterTask.fromJson(
          Map<String, dynamic>.from(response.data as Map),
        );
      }, fallback: 'Không hoàn thành được công việc.');

  @override
  Future<RecruiterChecklistItem> toggleChecklistItem(String itemId) =>
      collaborationCall(() async {
        final response = await _dio.put('/api/checklist/$itemId/toggle');
        return RecruiterChecklistItem.fromJson(
          Map<String, dynamic>.from(response.data as Map),
        );
      }, fallback: 'Không cập nhật được mục checklist.');
}
