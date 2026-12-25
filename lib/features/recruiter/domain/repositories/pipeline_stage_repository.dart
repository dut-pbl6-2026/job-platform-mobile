import '../models/pipeline_stage.dart';

/// Hiring stages of one job (COLLAB-04) served by app-svc.
abstract class IPipelineStageRepository {
  Future<List<PipelineStageModel>> getStages(String jobId);

  Future<PipelineStageModel> createStage(
    String jobId,
    String name,
    String kind,
  );

  Future<PipelineStageModel> updateStage(
    String stageId, {
    String? name,
    String? kind,
    int? sortOrder,
  });

  Future<void> deleteStage(String stageId);
}
