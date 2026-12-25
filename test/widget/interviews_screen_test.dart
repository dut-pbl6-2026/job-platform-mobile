import 'package:flutter/material.dart';
import 'package:job_platform_mobile/core/error/save_failure.dart';
import 'package:job_platform_mobile/core/services/file_saver.dart';
import 'package:job_platform_mobile/features/interviews/presentation/schedule_interview_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_platform_mobile/core/theme/app_theme.dart';
import 'package:job_platform_mobile/features/interviews/domain/models/interview_model.dart';
import 'package:job_platform_mobile/features/interviews/domain/repositories/interview_repository.dart';
import 'package:job_platform_mobile/features/interviews/presentation/interviews_screen.dart';

class _FakeInterviewRepository implements IInterviewRepository {
  _FakeInterviewRepository(this.interviews, {this.fail = false});

  final List<InterviewModel> interviews;
  final bool fail;
  int icsCalls = 0;
  final keys = <String>[];
  final cancelled = <String>[];
  InterviewSchedule? scheduled;
  List<CompetencyScore>? savedScores;
  String? savedRecommendation;
  bool failSchedule = false;

  @override
  Future<bool> schedule(
    String applicationId,
    InterviewSchedule schedule, {
    required String idempotencyKey,
  }) async {
    keys.add(idempotencyKey);
    scheduled = schedule;
    if (failSchedule) throw const SaveFailure('Không đặt được lịch phỏng vấn.');
    return true;
  }

  @override
  Future<bool> reschedule(
    String interviewId,
    InterviewSchedule schedule,
  ) async => true;

  @override
  Future<bool> cancel(String interviewId) async {
    cancelled.add(interviewId);
    return true;
  }

  @override
  Future<List<InterviewFeedback>> getFeedback(String interviewId) async => [];

  @override
  Future<void> saveFeedback(
    String interviewId, {
    required List<CompetencyScore> competencies,
    required String recommendation,
    String? notes,
  }) async {
    savedScores = competencies;
    savedRecommendation = recommendation;
  }

  @override
  Future<List<InterviewModel>> getInterviews() async {
    if (fail) throw StateError('offline');
    return interviews;
  }

  @override
  Future<String> getIcs(String interviewId) async {
    icsCalls++;
    return 'BEGIN:VCALENDAR';
  }
}

class _FakeSaver implements IFileSaver {
  final saved = <String>[];

  @override
  Future<bool> save(String name, List<int> bytes) async {
    saved.add(name);
    return true;
  }
}

Widget _app(
  IInterviewRepository repository, {
  IFileSaver? saver,
  bool recruiter = false,
}) => MaterialApp(
  theme: AppTheme.lightTheme,
  home: InterviewsScreen(
    repository: repository,
    fileSaver: saver ?? _FakeSaver(),
    isRecruiter: recruiter,
  ),
);

InterviewModel _upcoming() => InterviewModel(
  id: 'i1',
  jobTitle: 'Flutter Engineer',
  startsAtUtc: DateTime.now().add(const Duration(days: 1)),
);

void main() {
  testWidgets('groups interviews and opens the detail sheet', (tester) async {
    final repository = _FakeInterviewRepository([
      InterviewModel(
        id: 'i1',
        jobTitle: 'Flutter Engineer',
        startsAtUtc: DateTime.now().add(const Duration(days: 1)),
        durationMinutes: 45,
        notes: 'Mang portfolio',
      ),
      InterviewModel(
        id: 'i2',
        jobTitle: 'Backend Engineer',
        startsAtUtc: DateTime.now().subtract(const Duration(days: 2)),
        durationMinutes: 60,
        status: 'cancelled',
      ),
    ]);

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Sắp tới'), findsOneWidget);
    expect(find.text('Đã qua'), findsOneWidget);
    expect(find.textContaining('giờ'), findsWidgets);
    expect(find.text('Flutter Engineer'), findsOneWidget);
    expect(find.text('Đã huỷ'), findsOneWidget);

    await tester.tap(find.text('Flutter Engineer'));
    await tester.pumpAndSettle();

    expect(find.text('Mang portfolio'), findsOneWidget);
    expect(find.text('45 phút'), findsWidgets);
  });

  testWidgets('saves the .ics of an interview as a file', (tester) async {
    final repository = _FakeInterviewRepository([_upcoming()]);
    final saver = _FakeSaver();
    await tester.pumpWidget(_app(repository, saver: saver));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Flutter Engineer'));
    await tester.pumpAndSettle();
    expect(find.text('Phiếu đánh giá'), findsNothing);
    await tester.tap(find.text('Thêm vào lịch (.ics)'));
    await tester.pumpAndSettle();

    expect(repository.icsCalls, 1);
    expect(saver.saved, ['phong-van.ics']);
  });

  testWidgets('a recruiter saves a scorecard', (tester) async {
    final repository = _FakeInterviewRepository([_upcoming()]);
    await tester.pumpWidget(_app(repository, recruiter: true));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Flutter Engineer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Phiếu đánh giá'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('scorecard_save')));
    await tester.pumpAndSettle();
    expect(repository.savedScores, isNull);

    await tester.tap(find.text('Nghiêng về có'));
    await tester.tap(find.text('4').first);
    await tester.tap(find.byKey(const Key('scorecard_save')));
    await tester.pumpAndSettle();

    expect(repository.savedRecommendation, 'Yes');
    expect(repository.savedScores!.single.score, 4);
  });

  testWidgets('a recruiter cancels an interview after confirming', (
    tester,
  ) async {
    final repository = _FakeInterviewRepository([_upcoming()]);
    await tester.pumpWidget(_app(repository, recruiter: true));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Flutter Engineer'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Hủy buổi phỏng vấn'));
    await tester.tap(find.text('Hủy buổi phỏng vấn'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hủy lịch'));
    await tester.pumpAndSettle();

    expect(repository.cancelled, ['i1']);
  });

  testWidgets('retrying a failed booking reuses its idempotency key', (
    tester,
  ) async {
    final repository = _FakeInterviewRepository([])..failSchedule = true;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: ScheduleInterviewScreen(
          repository: repository,
          applicationId: 'app-1',
        ),
      ),
    );

    // Accept the pickers' defaults: today, then a time later than now.
    await tester.tap(find.byKey(const Key('schedule_date')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('schedule_time')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('schedule_submit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('schedule_submit')));
    await tester.pumpAndSettle();

    expect(repository.keys, hasLength(2));
    expect(repository.keys.toSet(), hasLength(1));
    expect(find.text('Không đặt được lịch phỏng vấn.'), findsOneWidget);
  });

  testWidgets('shows the empty state', (tester) async {
    await tester.pumpWidget(_app(_FakeInterviewRepository([])));
    await tester.pumpAndSettle();

    expect(find.text('Chưa có lịch phỏng vấn'), findsOneWidget);
  });

  testWidgets('shows the error state with a retry action', (tester) async {
    await tester.pumpWidget(_app(_FakeInterviewRepository([], fail: true)));
    await tester.pumpAndSettle();

    expect(find.text('Không tải được lịch phỏng vấn.'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
  });
}
