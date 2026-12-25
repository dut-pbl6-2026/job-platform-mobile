import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_platform_mobile/core/theme/app_theme.dart';
import 'package:job_platform_mobile/features/recruiter/domain/models/recruiter_task.dart';
import 'package:job_platform_mobile/features/recruiter/domain/repositories/recruiter_task_repository.dart';
import 'package:job_platform_mobile/features/recruiter/presentation/recruiter_tasks_screen.dart';

class _FakeRepository implements IRecruiterTaskRepository {
  _FakeRepository(this.tasks, {this.fail = false});

  final List<RecruiterTask> tasks;
  final bool fail;
  int toggleCalls = 0;
  int completeCalls = 0;

  final changes = <String>[];
  final queries = <(String?, bool)>[];
  String? createdFor;
  Map<String, Object?>? created;

  @override
  Future<List<RecruiterTask>> getMyTasks({
    String? status,
    bool overdue = false,
  }) async {
    queries.add((status, overdue));
    if (fail) throw StateError('offline');
    return tasks;
  }

  @override
  Future<List<RecruiterTask>> getApplicationTasks(String applicationId) async =>
      tasks;

  @override
  Future<void> createTask(
    String applicationId,
    Map<String, Object?> body,
  ) async {
    createdFor = applicationId;
    created = body;
  }

  @override
  Future<void> assignTask(String taskId, String userId) async {}

  @override
  Future<void> changeStatus(String taskId, TaskAction action) async =>
      changes.add('$taskId ${action.name}');

  @override
  Future<RecruiterTask> completeTask(String taskId) async {
    completeCalls++;
    return tasks.firstWhere((task) => task.id == taskId);
  }

  @override
  Future<RecruiterChecklistItem> toggleChecklistItem(String itemId) async {
    toggleCalls++;
    return const RecruiterChecklistItem(id: 'toggled', label: 'toggled');
  }
}

Widget _app(IRecruiterTaskRepository repository) => MaterialApp(
  theme: AppTheme.lightTheme,
  home: RecruiterTasksScreen(repository: repository),
);

void main() {
  testWidgets('renders tasks and checklist progress', (tester) async {
    final repository = _FakeRepository([
      const RecruiterTask(
        id: 't1',
        title: 'Chuẩn bị phỏng vấn',
        checklist: [
          RecruiterChecklistItem(id: 'i1', label: 'Gửi email', isDone: true),
          RecruiterChecklistItem(id: 'i2', label: 'Gọi ứng viên'),
        ],
      ),
    ]);

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Chuẩn bị phỏng vấn'), findsOneWidget);
    expect(find.text('1/2 mục đã xong'), findsOneWidget);
    expect(find.text('Gửi email'), findsOneWidget);
    expect(find.text('Quá hạn'), findsNothing);
  });

  testWidgets('marks an overdue task', (tester) async {
    final repository = _FakeRepository([
      const RecruiterTask(
        id: 't1',
        title: 'Việc trễ',
        isOverdue: true,
        dueAt: null,
      ),
    ]);

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Quá hạn'), findsOneWidget);
  });

  testWidgets('toggling a checklist item calls the repository', (tester) async {
    final repository = _FakeRepository([
      const RecruiterTask(
        id: 't1',
        title: 'Việc',
        checklist: [RecruiterChecklistItem(id: 'i1', label: 'Mục')],
      ),
    ]);

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();

    expect(repository.toggleCalls, 1);
  });

  testWidgets('completing a task calls the repository', (tester) async {
    final repository = _FakeRepository([
      const RecruiterTask(id: 't1', title: 'Việc'),
    ]);

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hoàn thành'));
    await tester.pumpAndSettle();

    expect(repository.completeCalls, 1);
  });

  testWidgets('filters ask the server for one status or overdue', (
    tester,
  ) async {
    final repository = _FakeRepository([]);
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Đang làm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trễ hạn'));
    await tester.pumpAndSettle();

    expect(repository.queries, [
      (null, false),
      ('InProgress', false),
      (null, true),
    ]);
    expect(find.text('Không có công việc khớp bộ lọc'), findsOneWidget);
  });

  testWidgets('a cancelled task can only be reopened', (tester) async {
    final repository = _FakeRepository([
      const RecruiterTask(id: 't1', title: 'Việc', status: 'Cancelled'),
    ]);
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Hoàn thành'), findsNothing);
    await tester.tap(find.byTooltip('Tùy chọn công việc Việc'));
    await tester.pumpAndSettle();
    expect(find.text('Bắt đầu làm'), findsNothing);
    await tester.tap(find.text('Mở lại'));
    await tester.pumpAndSettle();

    expect(repository.changes, ['t1 reopen']);
  });

  testWidgets('shows the empty state', (tester) async {
    await tester.pumpWidget(_app(_FakeRepository([])));
    await tester.pumpAndSettle();

    expect(find.text('Chưa có công việc nào'), findsOneWidget);
  });

  testWidgets('shows the error state with a retry action', (tester) async {
    await tester.pumpWidget(_app(_FakeRepository([], fail: true)));
    await tester.pumpAndSettle();

    expect(find.text('Không tải được danh sách công việc.'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
  });
}
