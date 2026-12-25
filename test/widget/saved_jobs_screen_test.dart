import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_platform_mobile/core/theme/app_theme.dart';
import 'package:job_platform_mobile/features/jobs/domain/models/job_model.dart';
import 'package:job_platform_mobile/features/saved_jobs/domain/saved_job_repository.dart';
import 'package:job_platform_mobile/features/saved_jobs/presentation/saved_jobs_screen.dart';

class _FakeSaved implements ISavedJobRepository {
  _FakeSaved(this.jobs);

  final List<SavedJob> jobs;
  final removed = <String>[];

  @override
  Future<SavedJobPage> list({int page = 1}) async => SavedJobPage(items: jobs);

  @override
  Future<bool> isSaved(String jobId) async => true;

  @override
  Future<void> save(String jobId) async {}

  @override
  Future<void> unsave(String jobId) async => removed.add(jobId);
}

SavedJob _saved(String id, {String status = 'Published'}) => SavedJob(
  status: status,
  job: JobModel(
    id: id,
    title: 'Tin $id',
    companyName: 'Công ty Sen',
    location: 'Đà Nẵng',
    category: 'IT',
    description: '',
    requirements: '',
    postedAt: DateTime(2026, 1, 1),
  ),
);

void main() {
  testWidgets('marks closed jobs and removes an unsaved one', (tester) async {
    final repository = _FakeSaved([_saved('j1', status: 'Closed')]);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: SavedJobsScreen(repository: repository),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Đã ngừng tuyển'), findsOneWidget);
    await tester.tap(find.byKey(const Key('unsave_j1')));
    await tester.pumpAndSettle();

    expect(repository.removed, ['j1']);
    expect(find.text('Chưa lưu việc làm nào'), findsOneWidget);
  });
}
