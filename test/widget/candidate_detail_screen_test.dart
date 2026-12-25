import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_platform_mobile/core/error/save_failure.dart';
import 'package:job_platform_mobile/core/theme/app_theme.dart';
import 'package:job_platform_mobile/features/collaboration/data/repositories/mock_collaboration_repository.dart';
import 'package:job_platform_mobile/features/collaboration/domain/models/collaboration_models.dart';
import 'package:job_platform_mobile/features/interviews/data/repositories/mock_interview_repository.dart';
import 'package:job_platform_mobile/features/recruiter/data/repositories/mock_recruiter_repository.dart';
import 'package:job_platform_mobile/features/recruiter/data/repositories/mock_pipeline_stage_repository.dart';
import 'package:job_platform_mobile/features/recruiter/data/repositories/mock_recruiter_task_repository.dart';
import 'package:job_platform_mobile/features/recruiter/presentation/candidate_detail_screen.dart';

class _StaleMove extends MockCollaborationRepository {
  String? expected;
  int loads = 0;

  @override
  Future<ApplicationDetail> getApplication(String applicationId) async {
    loads++;
    return ApplicationDetail(id: applicationId, pipelineStageId: 'old');
  }

  @override
  Future<void> moveStage(
    String applicationId,
    String stageId,
    String? expectedStageId,
  ) async {
    expected = expectedStageId;
    throw const SaveFailure('Hồ sơ đã được chuyển bởi người khác.');
  }
}

void main() {
  testWidgets('a stale stage move shows the server message and reloads', (
    tester,
  ) async {
    final collaboration = _StaleMove();
    final stages = MockPipelineStageRepository();
    final repository = MockRecruiterRepository(delay: Duration.zero);

    final candidates = (await tester.runAsync(
      repository.getCandidateApplications,
    ))!;
    final target = await stages.createStage(
      candidates.first.jobId,
      'Phỏng vấn',
      'InProgress',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: CandidateDetailScreen(
          candidate: candidates.first,
          repository: repository,
          collaboration: collaboration,
          stages: stages,
          tasks: MockRecruiterTaskRepository(),
          interviews: MockInterviewRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('candidate_move_stage')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(target.name).last);
    await tester.pumpAndSettle();

    expect(collaboration.expected, 'old');
    expect(find.text('Hồ sơ đã được chuyển bởi người khác.'), findsOneWidget);
    expect(collaboration.loads, 2);
  });
}
