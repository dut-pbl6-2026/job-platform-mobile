import 'package:flutter/foundation.dart';

/// Body the server stores once the one-year retention period has passed.
const redactedEmailBody = '[redacted]';

DateTime? _date(Object? value) => DateTime.tryParse(value?.toString() ?? '');

List<T> _list<T>(Object? raw, T Function(Map<String, dynamic> json) parse) => [
  if (raw is List)
    for (final item in raw.whereType<Map>())
      parse(Map<String, dynamic>.from(item)),
];

List<String> _strings(Object? raw) => [
  if (raw is List)
    for (final item in raw) item.toString(),
];

@immutable
class EmailThreadSummary {
  final String id;
  final String subject;
  final DateTime? lastMessageAt;
  final int messageCount;
  final String snippet;
  final String lastFrom;

  const EmailThreadSummary({
    required this.id,
    required this.subject,
    this.lastMessageAt,
    this.messageCount = 0,
    this.snippet = '',
    this.lastFrom = '',
  });

  factory EmailThreadSummary.fromJson(Map<String, dynamic> json) {
    final last = json['lastMessage'];
    return EmailThreadSummary(
      id: (json['id'] ?? '').toString(),
      subject: (json['subject'] ?? '').toString(),
      lastMessageAt: _date(json['lastMessageAt']),
      messageCount: (json['messageCount'] as num?)?.toInt() ?? 0,
      snippet: last is Map ? (last['body'] ?? '').toString() : '',
      lastFrom: last is Map ? (last['fromAddress'] ?? '').toString() : '',
    );
  }
}

@immutable
class EmailThreadPage {
  const EmailThreadPage({required this.items, required this.total});

  final List<EmailThreadSummary> items;
  final int total;

  factory EmailThreadPage.fromJson(Map<String, dynamic> json) {
    final items = _list(json['items'], EmailThreadSummary.fromJson);
    return EmailThreadPage(
      items: items,
      total: (json['total'] as num?)?.toInt() ?? items.length,
    );
  }
}

@immutable
class EmailAttachment {
  const EmailAttachment({
    required this.id,
    required this.fileName,
    this.contentType = '',
    this.sizeBytes = 0,
  });

  final String id;
  final String fileName;
  final String contentType;
  final int sizeBytes;

  factory EmailAttachment.fromJson(Map<String, dynamic> json) =>
      EmailAttachment(
        id: (json['id'] ?? '').toString(),
        fileName: (json['fileName'] ?? '').toString(),
        contentType: (json['contentType'] ?? '').toString(),
        sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
      );
}

@immutable
class EmailMessageItem {
  final String id;
  final String direction;
  final String fromAddress;
  final List<String> toAddresses;
  final String body;
  final DateTime? sentAt;
  final List<EmailAttachment> attachments;

  const EmailMessageItem({
    required this.id,
    required this.direction,
    required this.fromAddress,
    required this.body,
    this.toAddresses = const [],
    this.sentAt,
    this.attachments = const [],
  });

  bool get isOutbound => direction.toLowerCase() == 'outbound';

  bool get isRedacted => body == redactedEmailBody;

  factory EmailMessageItem.fromJson(Map<String, dynamic> json) {
    final to = _strings(json['toAddresses']);
    return EmailMessageItem(
      id: (json['id'] ?? '').toString(),
      direction: (json['direction'] ?? 'Inbound').toString(),
      fromAddress: (json['fromAddress'] ?? '').toString(),
      toAddresses: to.isNotEmpty || json['toAddress'] == null
          ? to
          : [json['toAddress'].toString()],
      body: (json['body'] ?? '').toString(),
      sentAt: _date(json['sentAtUtc']),
      attachments: _list(json['attachments'], EmailAttachment.fromJson),
    );
  }
}

@immutable
class EmailThreadDetail {
  final String id;
  final String subject;
  final List<EmailMessageItem> messages;

  const EmailThreadDetail({
    required this.id,
    required this.subject,
    this.messages = const [],
  });

  factory EmailThreadDetail.fromJson(Map<String, dynamic> json) =>
      EmailThreadDetail(
        id: (json['id'] ?? '').toString(),
        subject: (json['subject'] ?? '').toString(),
        messages: _list(json['messages'], EmailMessageItem.fromJson),
      );
}
