import '../models/collaboration_models.dart';

/// Hiring teams, assignments, stage moves and activity (COLLAB-01..05).
/// Every method throws `SaveFailure`.
abstract class ICollaborationRepository {
  Future<List<CompanyMember>> getDirectory();

  Future<List<HiringTeam>> getTeams(String jobId);
  Future<void> createTeam(String jobId, String name);
  Future<void> renameTeam(String teamId, String name);
  Future<void> deleteTeam(String teamId);
  Future<void> addMember(String teamId, String userId, String role);
  Future<void> changeMemberRole(String teamId, String userId, String role);
  Future<void> removeMember(String teamId, String userId);

  /// User ids assigned to the application.
  Future<List<String>> getAssignees(String applicationId);
  Future<void> assign(String applicationId, String userId);
  Future<void> unassign(String applicationId, String userId);

  Future<ApplicationDetail> getApplication(String applicationId);

  /// [expectedStageId] is the stage the move starts from; a stale one is `409`.
  Future<void> moveStage(
    String applicationId,
    String stageId,
    String? expectedStageId,
  );

  /// Exactly one of [jobId] and [applicationId]. Pages are 0-based.
  Future<ActivityPage> getActivity({
    String? jobId,
    String? applicationId,
    int page = 0,
  });
}
