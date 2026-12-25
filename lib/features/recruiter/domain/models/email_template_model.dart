import 'package:flutter/foundation.dart';

/// One private recruiter email template (INBOX/EMAIL templates).
@immutable
class EmailTemplateModel {
  final String id;
  final String name;
  final String subject;
  final String body;

  const EmailTemplateModel({
    required this.id,
    required this.name,
    required this.subject,
    required this.body,
  });

  factory EmailTemplateModel.fromJson(Map<String, dynamic> json) =>
      EmailTemplateModel(
        id: (json['id'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        subject: (json['subject'] ?? '').toString(),
        body: (json['body'] ?? '').toString(),
      );
}
