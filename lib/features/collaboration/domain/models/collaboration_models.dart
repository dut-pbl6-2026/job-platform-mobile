import 'package:flutter/foundation.dart';

DateTime? _date(Object? value) => DateTime.tryParse(value?.toString() ?? '');

List<T> parseList<T>(
  Object? raw,
  T Function(Map<String, dynamic> json) parse,
) => [
  if (raw is List)
    for (final item in raw.whereType<Map>())
      parse(Map<String, dynamic>.from(item)),
];

/// A recruiter of the caller's company (`/api/hiring-teams/directory`).
@immutable
class CompanyMember {
  const CompanyMember({
    required this.userId,
    required this.fullName,
    this.email = '',
  });

  final String userId;
  final String fullName;
  final String email;

  factory CompanyMember.fromJson(Map<String, dynamic> json) => CompanyMember(
    userId: '${json['userId']}',
    fullName: '${json['fullName'] ?? ''}',
    email: '${json['email'] ?? ''}',
  );
}

@immutable
class TeamMember {
  const TeamMember({required this.userId, required this.role});

  final String userId;

  /// `Owner`, `Reviewer` or `Observer`.
  final String role;

  factory TeamMember.fromJson(Map<String, dynamic> json) =>
      TeamMember(userId: '${json['userId']}', role: '${json['role']}');
}

@immutable
class HiringTeam {
  const HiringTeam({
    required this.id,
    required this.name,
    this.members = const [],
  });

  final String id;
  final String name;
  final List<TeamMember> members;

  factory HiringTeam.fromJson(Map<String, dynamic> json) => HiringTeam(
    id: '${json['id']}',
    name: '${json['name'] ?? ''}',
    members: parseList(json['members'], TeamMember.fromJson),
  );
}

@immutable
class ApplicationDetail {
  const ApplicationDetail({
    required this.id,
    this.jobId = '',
    this.status = 'Pending',
    this.coverLetter,
    this.pipelineStageId,
    this.applicantName,
    this.applicantEmail,
    this.nextStatuses,
  });

  final String id;
  final String jobId;
  final String status;
  final String? coverLetter;
  final String? pipelineStageId;
  final String? applicantName;
  final String? applicantEmail;

  /// Statuses the server allows next; null when it did not say.
  final List<String>? nextStatuses;

  factory ApplicationDetail.fromJson(Map<String, dynamic> json) {
    final next = json['nextAllowedStatuses'];
    return ApplicationDetail(
      id: '${json['id']}',
      jobId: '${json['jobId'] ?? ''}',
      status: '${json['status'] ?? 'Pending'}',
      coverLetter: json['coverLetter']?.toString(),
      pipelineStageId: json['pipelineStageId']?.toString(),
      applicantName: json['applicantName']?.toString(),
      applicantEmail: json['applicantEmail']?.toString(),
      nextStatuses: next is List ? [for (final s in next) '$s'] : null,
    );
  }
}

@immutable
class ActivityEntry {
  const ActivityEntry({
    required this.id,
    required this.type,
    this.actorName,
    this.subjectUserId,
    this.label,
    this.from,
    this.to,
    this.createdAt,
  });

  final String id;
  final String type;
  final String? actorName;
  final String? subjectUserId;
  final String? label;
  final String? from;
  final String? to;
  final DateTime? createdAt;

  factory ActivityEntry.fromJson(Map<String, dynamic> json) => ActivityEntry(
    id: '${json['id']}',
    type: '${json['type']}',
    actorName: json['actorName']?.toString(),
    subjectUserId: json['subjectUserId']?.toString(),
    label: json['label']?.toString(),
    from: json['from']?.toString(),
    to: json['to']?.toString(),
    createdAt: _date(json['createdAt']),
  );
}

@immutable
class ActivityPage {
  const ActivityPage({required this.items, required this.total});

  final List<ActivityEntry> items;
  final int total;
}
