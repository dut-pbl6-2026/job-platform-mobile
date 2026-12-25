import 'package:flutter/foundation.dart';

/// One hiring note on an application (COLLAB-03).
@immutable
class NoteModel {
  final String id;
  final String applicationId;
  final String authorId;
  final String? authorName;
  final String? parentNoteId;
  final String body;
  final String visibility;
  final List<String> mentionedUserIds;
  final DateTime? createdAt;

  const NoteModel({
    required this.id,
    required this.applicationId,
    required this.authorId,
    this.authorName,
    this.parentNoteId,
    required this.body,
    this.visibility = 'Team',
    this.mentionedUserIds = const [],
    this.createdAt,
  });

  bool get isPrivate => visibility == 'Private';

  factory NoteModel.fromJson(Map<String, dynamic> json) {
    final rawMentions = json['mentionedUserIds'];
    return NoteModel(
      id: (json['id'] ?? '').toString(),
      applicationId: (json['applicationId'] ?? '').toString(),
      authorId: (json['authorId'] ?? '').toString(),
      authorName: json['authorName']?.toString(),
      parentNoteId: json['parentNoteId']?.toString(),
      body: (json['body'] ?? '').toString(),
      visibility: (json['visibility'] ?? 'Team').toString(),
      mentionedUserIds: rawMentions is List
          ? rawMentions.map((item) => item.toString()).toList()
          : const [],
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
    );
  }
}
