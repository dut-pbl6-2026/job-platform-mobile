import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/config/mock_fallback.dart';
import '../../../../core/network/dio_provider.dart';
import '../../domain/models/pipeline_stage.dart';
import '../../domain/repositories/pipeline_stage_repository.dart';
import 'mock_pipeline_stage_repository.dart';

/// Hiring stages through the API gateway only (Section 1.1). Reads may fall
/// back to the mock repository when mocks are enabled and the failure is
/// transport/5xx; writes always surface the real error.
class ApiPipelineStageRepository implements IPipelineStageRepository {
  final Dio _dio;
  final MockPipelineStageRepository _fallback = MockPipelineStageRepository();
  final bool _enableMocks;

  ApiPipelineStageRepository({Dio? dio, bool? enableMockFallback})
    : _dio = dio ?? DioProvider.instance.dio,
      _enableMocks = enableMockFallback ?? kEnableMocks;

  @override
  Future<List<PipelineStageModel>> getStages(String jobId) async {
    try {
      final response = await _dio.get('/api/jobs/$jobId/pipeline-stages');
      final raw = response.data;
      final items = raw is List ? raw : const [];
      return items
          .whereType<Map>()
          .map(
            (item) =>
                PipelineStageModel.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();
    } on DioException catch (e) {
      if (!shouldUseMockFallback(
        enabled: _enableMocks,
        statusCode: e.response?.statusCode,
      )) {
        if (kDebugMode) {
          debugPrint(
            'Fetch pipeline stages through Gateway failed (${e.response?.statusCode ?? e.type}).',
          );
        }
        rethrow;
      }
      return _fallback.getStages(jobId);
    }
  }

  @override
  Future<PipelineStageModel> createStage(
    String jobId,
    String name,
    String kind,
  ) async {
    final response = await _dio.post(
      '/api/jobs/$jobId/pipeline-stages',
      data: {'name': name, 'kind': kind},
    );
    return PipelineStageModel.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  @override
  Future<PipelineStageModel> updateStage(
    String stageId, {
    String? name,
    String? kind,
    int? sortOrder,
  }) async {
    final response = await _dio.put(
      '/api/pipeline-stages/$stageId',
      data: {'name': name, 'kind': kind, 'sortOrder': sortOrder},
    );
    return PipelineStageModel.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  @override
  Future<void> deleteStage(String stageId) async {
    await _dio.delete('/api/pipeline-stages/$stageId');
  }
}
