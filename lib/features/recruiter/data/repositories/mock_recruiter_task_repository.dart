import '../../domain/models/recruiter_task.dart';
import '../../domain/repositories/recruiter_task_repository.dart';

/// Offline demo data for the task screen (enabled only with ENABLE_MOCKS).
class MockRecruiterTaskRepository implements IRecruiterTaskRepository {
  final List<RecruiterTask> _tasks = [
    RecruiterTask(
      id: 'task-001',
      title: 'Chuẩn bị phỏng vấn vòng 1',
      priority: 'High',
      dueAt: DateTime.now().add(const Duration(hours: 6)),
      checklist: const [
        RecruiterChecklistItem(
          id: 'item-001',
          label: 'Xác nhận lịch với ứng viên',
        ),
        RecruiterChecklistItem(id: 'item-002', label: 'Gửi thư mời kèm .ics'),
        RecruiterChecklistItem(
          id: 'item-003',
          label: 'Chuẩn bị câu hỏi kỹ thuật',
          isDone: true,
        ),
      ],
    ),
    RecruiterTask(
      id: 'task-002',
      title: 'Duyệt hồ sơ ứng viên Backend',
      priority: 'Normal',
      dueAt: DateTime.now().subtract(const Duration(hours: 2)),
      isOverdue: true,
      checklist: const [
        RecruiterChecklistItem(id: 'item-004', label: 'Đọc CV'),
        RecruiterChecklistItem(id: 'item-005', label: 'Ghi chú đánh giá'),
      ],
    ),
  ];

  @override
  Future<List<RecruiterTask>> getMyTasks({
    String? status,
    bool overdue = false,
  }) async => [
    for (final task in _tasks)
      if ((status == null || task.status == status) &&
          (!overdue || task.isOverdue))
        task,
  ];

  @override
  Future<List<RecruiterTask>> getApplicationTasks(String applicationId) async =>
      [
        for (final task in _tasks)
          if (task.applicationId == applicationId) task,
      ];

  @override
  Future<void> createTask(
    String applicationId,
    Map<String, Object?> body,
  ) async {
    _tasks.add(
      RecruiterTask(
        id: 'task-${_tasks.length + 1}',
        title: '${body['title']}',
        applicationId: applicationId,
      ),
    );
  }

  @override
  Future<void> assignTask(String taskId, String userId) async {}

  @override
  Future<void> changeStatus(String taskId, TaskAction action) async {
    final index = _tasks.indexWhere((task) => task.id == taskId);
    if (index == -1) throw StateError('Task not found');
    _tasks[index] = _tasks[index].copyWith(
      status: switch (action) {
        TaskAction.start => 'InProgress',
        TaskAction.block => 'Blocked',
        TaskAction.cancel => 'Cancelled',
        TaskAction.reopen => 'Todo',
      },
    );
  }

  @override
  Future<RecruiterTask> completeTask(String taskId) async {
    final index = _tasks.indexWhere((task) => task.id == taskId);
    if (index == -1) throw StateError('Task not found');
    _tasks[index] = _tasks[index].copyWith(status: 'Done');
    return _tasks[index];
  }

  @override
  Future<RecruiterChecklistItem> toggleChecklistItem(String itemId) async {
    for (var taskIndex = 0; taskIndex < _tasks.length; taskIndex++) {
      final task = _tasks[taskIndex];
      final itemIndex = task.checklist.indexWhere((item) => item.id == itemId);
      if (itemIndex == -1) continue;

      final toggled = task.checklist[itemIndex].copyWith(
        isDone: !task.checklist[itemIndex].isDone,
      );
      final checklist = [...task.checklist]..[itemIndex] = toggled;
      _tasks[taskIndex] = task.copyWith(checklist: checklist);
      return toggled;
    }

    throw StateError('Checklist item not found');
  }
}
