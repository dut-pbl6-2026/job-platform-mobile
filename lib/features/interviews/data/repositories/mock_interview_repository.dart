import '../../domain/models/interview_model.dart';
import '../../domain/repositories/interview_repository.dart';

/// Offline demo invites (enabled only with ENABLE_MOCKS).
class MockInterviewRepository implements IInterviewRepository {
  final List<InterviewModel> _interviews = [
    InterviewModel(
      id: 'interview-001',
      jobId: 'job-001',
      jobTitle: 'Senior Flutter Engineer',
      startsAtUtc: DateTime.now().add(const Duration(days: 2, hours: 3)),
      durationMinutes: 45,
      mode: 'online',
      location: 'https://meet.example.test/vong-1',
      notes: 'Mang theo portfolio và chuẩn bị phần hỏi đáp.',
      applicantName: 'Nguyễn Văn An',
      applicantEmail: 'an@example.test',
      recruiterName: 'Trần Thị Lan',
      recruiterEmail: 'lan@example.test',
    ),
    InterviewModel(
      id: 'interview-002',
      jobId: 'job-002',
      jobTitle: 'Backend Engineer (.NET)',
      startsAtUtc: DateTime.now().subtract(const Duration(days: 3)),
      durationMinutes: 60,
      mode: 'onsite',
      location: 'Tầng 5, Toà nhà Bitexco, Quận 1',
      status: 'cancelled',
      recruiterName: 'Trần Thị Lan',
      recruiterEmail: 'lan@example.test',
    ),
  ];

  @override
  Future<List<InterviewModel>> getInterviews() async =>
      List.unmodifiable(_interviews);

  @override
  Future<String> getIcs(String interviewId) async =>
      'BEGIN:VCALENDAR\r\nVERSION:2.0\r\nUID:$interviewId\r\nEND:VCALENDAR';

  @override
  Future<bool> schedule(
    String applicationId,
    InterviewSchedule schedule, {
    required String idempotencyKey,
  }) async => schedule.sendInvite;

  @override
  Future<bool> reschedule(
    String interviewId,
    InterviewSchedule schedule,
  ) async => schedule.sendInvite;

  @override
  Future<bool> cancel(String interviewId) async => true;

  @override
  Future<List<InterviewFeedback>> getFeedback(String interviewId) async => [];

  @override
  Future<void> saveFeedback(
    String interviewId, {
    required List<CompetencyScore> competencies,
    required String recommendation,
    String? notes,
  }) async {}
}
