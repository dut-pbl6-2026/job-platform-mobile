import '../models/recruiter_task.dart';

/// Actions of `POST /api/tasks/{id}/{action}`.
enum TaskAction { start, block, cancel, reopen }

/// Recruiter task contract (TASK-01/TASK-02) served by app-svc through the
/// gateway. Writes throw `SaveFailure`.
abstract class IRecruiterTaskRepository {
  /// Tasks assigned to the caller. [status] is a server status name.
  Future<List<RecruiterTask>> getMyTasks({
    String? status,
    bool overdue = false,
  });

  Future<List<RecruiterTask>> getApplicationTasks(String applicationId);

  Future<void> createTask(String applicationId, Map<String, Object?> body);

  Future<void> assignTask(String taskId, String userId);

  Future<void> changeStatus(String taskId, TaskAction action);

  Future<RecruiterTask> completeTask(String taskId);

  Future<RecruiterChecklistItem> toggleChecklistItem(String itemId);
}
