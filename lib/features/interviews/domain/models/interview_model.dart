import 'package:flutter/foundation.dart';

/// One interview invite (INTV-01), shared by candidates and recruiters.
@immutable
class InterviewModel {
  final String id;
  final String jobId;
  final String jobTitle;
  final DateTime? startsAtUtc;
  final int durationMinutes;
  final String mode;
  final String? location;
  final String? notes;
  final String status;
  final String? applicantName;
  final String? applicantEmail;
  final String? recruiterName;
  final String? recruiterEmail;
  final String applicationId;

  const InterviewModel({
    required this.id,
    this.jobId = '',
    this.jobTitle = '',
    this.startsAtUtc,
    this.durationMinutes = 0,
    this.mode = 'online',
    this.location,
    this.notes,
    this.status = 'scheduled',
    this.applicantName,
    this.applicantEmail,
    this.recruiterName,
    this.recruiterEmail,
    this.applicationId = '',
  });

  bool get isCancelled => status.toLowerCase() == 'cancelled';

  bool get isUpcoming =>
      !isCancelled &&
      startsAtUtc != null &&
      startsAtUtc!.isAfter(DateTime.now());

  DateTime? get endsAt => startsAtUtc?.add(Duration(minutes: durationMinutes));

  factory InterviewModel.fromJson(Map<String, dynamic> json) {
    return InterviewModel(
      id: (json['id'] ?? '').toString(),
      jobId: (json['jobId'] ?? '').toString(),
      jobTitle: (json['jobTitle'] ?? '').toString(),
      startsAtUtc: DateTime.tryParse(json['startsAtUtc']?.toString() ?? ''),
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 0,
      mode: (json['mode'] ?? 'online').toString(),
      location: json['location']?.toString(),
      notes: json['notes']?.toString(),
      status: (json['status'] ?? 'scheduled').toString(),
      applicantName: json['applicantName']?.toString(),
      applicantEmail: json['applicantEmail']?.toString(),
      recruiterName: json['recruiterName']?.toString(),
      recruiterEmail: json['recruiterEmail']?.toString(),
      applicationId: (json['applicationId'] ?? '').toString(),
    );
  }
}

/// What a new or moved interview asks for.
@immutable
class InterviewSchedule {
  const InterviewSchedule({
    required this.startsAt,
    required this.durationMinutes,
    this.mode = 'online',
    this.location,
    this.notes,
    this.sendInvite = true,
  });

  final DateTime startsAt;
  final int durationMinutes;
  final String mode;
  final String? location;
  final String? notes;
  final bool sendInvite;
}

@immutable
class CompetencyScore {
  const CompetencyScore(this.name, this.score);

  final String name;
  final int score;
}

/// One interviewer's scorecard (INTV-04). Never shown to the candidate.
@immutable
class InterviewFeedback {
  const InterviewFeedback({
    required this.authorId,
    this.authorName,
    this.competencies = const [],
    this.notes,
    this.recommendation = 'Yes',
  });

  final String authorId;
  final String? authorName;
  final List<CompetencyScore> competencies;
  final String? notes;

  /// `StrongNo`, `No`, `Yes` or `StrongYes`.
  final String recommendation;

  factory InterviewFeedback.fromJson(Map<String, dynamic> json) {
    final competencies = json['competencies'];
    return InterviewFeedback(
      authorId: '${json['authorId']}',
      authorName: json['authorName']?.toString(),
      competencies: [
        if (competencies is List)
          for (final item in competencies.whereType<Map>())
            CompetencyScore(
              '${item['name']}',
              (item['score'] as num?)?.toInt() ?? 0,
            ),
      ],
      notes: json['notes']?.toString(),
      recommendation: '${json['recommendation']}',
    );
  }
}
