import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_platform_mobile/core/error/save_failure.dart';
import 'package:job_platform_mobile/core/theme/app_theme.dart';
import 'package:job_platform_mobile/features/applications/domain/models/application_model.dart';
import 'package:job_platform_mobile/features/applications/domain/repositories/application_repository.dart';
import 'package:job_platform_mobile/features/applications/presentation/application_detail_screen.dart';
import 'package:job_platform_mobile/features/collaboration/data/repositories/mock_collaboration_repository.dart';
import 'package:job_platform_mobile/features/interviews/data/repositories/mock_interview_repository.dart';
import 'package:job_platform_mobile/features/recruiter/data/repositories/mock_pipeline_stage_repository.dart';
import 'package:job_platform_mobile/features/recruiter/data/repositories/mock_recruiter_repository.dart';
import 'package:job_platform_mobile/features/recruiter/data/repositories/mock_recruiter_task_repository.dart';
import 'package:job_platform_mobile/features/recruiter/domain/models/recruiter_models.dart';
import 'package:job_platform_mobile/features/recruiter/presentation/candidate_detail_screen.dart';

class _Removed implements IApplicationRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<ApplicationModel?> getApplicationById(String id) async {
    final when = DateTime(2026, 12, 20);
    return ApplicationModel(
      id: id,
      jobId: 'job',
      jobTitle: 'Lập trình viên Flutter',
      companyName: 'Vialo',
      applicantId: 'me',
      applicantName: 'Ứng viên',
      applicantEmail: 'a@example.test',
      cvUrl: '',
      cvFileName: 'cv.pdf',
      status: ApplicationStatus.fromString('Cancelled'),
      createdAt: when,
      updatedAt: when,
      statusHistory: [
        ApplicationStatusHistoryItem.fromJson(const {
          'status': 'Cancelled',
          'note': 'Job removed',
          'changedAt': '2026-12-20T03:00:00Z',
        }),
      ],
    );
  }
}

Widget recruiterView(String status) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: AppTheme.lightTheme,
  home: CandidateDetailScreen(
    candidate: CandidateApplication(
      id: 'app-1',
      name: 'Nguyễn Minh An',
      title: 'Lập trình viên Flutter',
      status: CandidateApplication.normalizeCandidateStatus(status),
      cvName: 'cv.pdf',
      appliedDate: '2026-12-01',
    ),
    repository: MockRecruiterRepository(delay: Duration.zero),
    collaboration: MockCollaborationRepository(),
    stages: MockPipelineStageRepository(),
    tasks: MockRecruiterTaskRepository(),
    interviews: MockInterviewRepository(),
  ),
);

Widget candidateView() => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: AppTheme.lightTheme,
  home: ApplicationDetailScreen(
    applicationId: 'app-1',
    applicationRepository: _Removed(),
  ),
);

/// The primary action is only there when an invite would be accepted.
bool _canSchedule(WidgetTester tester) =>
    find.byKey(const Key('candidate_schedule')).evaluate().isNotEmpty;

void main() {
  testWidgets('a removed job shows our explanation, not the system note', (
    tester,
  ) async {
    await tester.pumpWidget(candidateView());
    await tester.pumpAndSettle();

    expect(find.text('Đã hủy'), findsWidgets);
    expect(find.text(ApplicationStatus.cancelled.description), findsWidgets);
    expect(find.text('Job removed'), findsNothing);
  });

  testWidgets('a cancelled application cannot be changed or invited', (
    tester,
  ) async {
    await tester.pumpWidget(recruiterView('Cancelled'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Tin tuyển dụng đã bị gỡ'), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(find.byKey(const Key('candidate_status')))
          .onPressed,
      isNull,
    );
    expect(_canSchedule(tester), isFalse);
  });

  testWidgets('a decided application cannot be invited', (tester) async {
    await tester.pumpWidget(recruiterView('rejected'));
    await tester.pumpAndSettle();

    expect(find.textContaining('không thể mời phỏng vấn'), findsOneWidget);
    expect(_canSchedule(tester), isFalse);
  });

  testWidgets('an open application can be invited', (tester) async {
    await tester.pumpWidget(recruiterView('reviewed'));
    await tester.pumpAndSettle();

    expect(_canSchedule(tester), isTrue);
  });

  test('an errorCode picks its own message over the status one', () {
    final request = RequestOptions(path: '/api/interviews');
    final failure = SaveFailure.fromDio(
      DioException(
        requestOptions: request,
        response: Response(
          requestOptions: request,
          statusCode: 409,
          data: {'errorCode': 'APPLICATION_NOT_INTERVIEWABLE'},
        ),
      ),
      fallback: 'fallback',
      messages: const {409: 'generic'},
      codes: const {'APPLICATION_NOT_INTERVIEWABLE': 'specific'},
    );

    expect(failure.message, 'specific');
  });
}
