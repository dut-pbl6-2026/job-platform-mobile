import '../models/interview_model.dart';

/// Interviews (INTV-01..04) served by app-svc through the gateway. Writes throw
/// `SaveFailure`.
abstract class IInterviewRepository {
  Future<List<InterviewModel>> getInterviews();

  Future<String> getIcs(String interviewId);

  /// Returns whether the invite mail went out. Retrying with the same
  /// [idempotencyKey] never books twice.
  Future<bool> schedule(
    String applicationId,
    InterviewSchedule schedule, {
    required String idempotencyKey,
  });

  Future<bool> reschedule(String interviewId, InterviewSchedule schedule);

  Future<bool> cancel(String interviewId);

  Future<List<InterviewFeedback>> getFeedback(String interviewId);

  /// Creates or replaces the caller's own scorecard.
  Future<void> saveFeedback(
    String interviewId, {
    required List<CompetencyScore> competencies,
    required String recommendation,
    String? notes,
  });
}
