import '../../domain/models/collaboration_models.dart';
import '../../domain/repositories/collaboration_repository.dart';

/// Offline demo collaboration data (mock recruiter mode only).
class MockCollaborationRepository implements ICollaborationRepository {
  @override
  Future<List<CompanyMember>> getDirectory() async => const [
    CompanyMember(
      userId: 'u-lan',
      fullName: 'Trần Thị Lan',
      email: 'lan@example.test',
    ),
  ];

  @override
  Future<List<HiringTeam>> getTeams(String jobId) async => const [];
  @override
  Future<void> createTeam(String jobId, String name) async {}
  @override
  Future<void> renameTeam(String teamId, String name) async {}
  @override
  Future<void> deleteTeam(String teamId) async {}
  @override
  Future<void> addMember(String teamId, String userId, String role) async {}
  @override
  Future<void> changeMemberRole(
    String teamId,
    String userId,
    String role,
  ) async {}
  @override
  Future<void> removeMember(String teamId, String userId) async {}

  final Set<String> _assigned = {};

  @override
  Future<List<String>> getAssignees(String applicationId) async =>
      _assigned.toList();
  @override
  Future<void> assign(String applicationId, String userId) async =>
      _assigned.add(userId);
  @override
  Future<void> unassign(String applicationId, String userId) async =>
      _assigned.remove(userId);

  @override
  Future<ApplicationDetail> getApplication(String applicationId) async =>
      ApplicationDetail(id: applicationId);

  @override
  Future<void> moveStage(
    String applicationId,
    String stageId,
    String? expectedStageId,
  ) async {}

  @override
  Future<ActivityPage> getActivity({
    String? jobId,
    String? applicationId,
    int page = 0,
  }) async => const ActivityPage(items: [], total: 0);
}
