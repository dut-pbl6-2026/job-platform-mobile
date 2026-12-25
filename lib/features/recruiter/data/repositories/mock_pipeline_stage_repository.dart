import '../../domain/models/pipeline_stage.dart';
import '../../domain/repositories/pipeline_stage_repository.dart';

/// Offline demo stages (enabled only with ENABLE_MOCKS).
class MockPipelineStageRepository implements IPipelineStageRepository {
  final Map<String, List<PipelineStageModel>> _stages = {};

  @override
  Future<List<PipelineStageModel>> getStages(String jobId) async =>
      List.unmodifiable(_stages[jobId] ?? const <PipelineStageModel>[]);

  @override
  Future<PipelineStageModel> createStage(
    String jobId,
    String name,
    String kind,
  ) async {
    final list = _stages.putIfAbsent(jobId, () => []);
    final stage = PipelineStageModel(
      id: 'local-${DateTime.now().microsecondsSinceEpoch}',
      jobId: jobId,
      name: name,
      sortOrder: list.length,
      kind: kind,
    );
    list.add(stage);
    return stage;
  }

  @override
  Future<PipelineStageModel> updateStage(
    String stageId, {
    String? name,
    String? kind,
    int? sortOrder,
  }) async {
    for (final list in _stages.values) {
      final index = list.indexWhere((stage) => stage.id == stageId);
      if (index == -1) continue;
      final current = list[index];
      final updated = PipelineStageModel(
        id: current.id,
        jobId: current.jobId,
        name: name ?? current.name,
        sortOrder: sortOrder ?? current.sortOrder,
        kind: kind ?? current.kind,
      );
      list[index] = updated;
      return updated;
    }
    throw StateError('Stage not found');
  }

  @override
  Future<void> deleteStage(String stageId) async {
    for (final list in _stages.values) {
      list.removeWhere((stage) => stage.id == stageId);
    }
  }
}
