import 'dart:convert';
import 'dart:typed_data';

import '../../domain/models/email_models.dart';
import '../../domain/repositories/email_repository.dart';

/// Offline demo inbox (enabled only with ENABLE_MOCKS).
class MockEmailRepository implements IEmailRepository {
  final List<EmailThreadSummary> _threads = [
    EmailThreadSummary(
      id: 'thread-001',
      subject: 'Phỏng vấn vòng 1',
      lastMessageAt: DateTime.now().subtract(const Duration(hours: 3)),
      messageCount: 2,
      snippet: 'Chào bạn, hẹn gặp lúc 9h.',
      lastFrom: 'tuyendung@example.test',
    ),
    EmailThreadSummary(
      id: 'thread-002',
      subject: 'Bổ sung hồ sơ ứng tuyển',
      lastMessageAt: DateTime.now().subtract(const Duration(days: 1)),
      messageCount: 1,
      snippet: 'Vui lòng gửi bổ sung bảng điểm.',
      lastFrom: 'tuyendung@example.test',
    ),
  ];

  final Map<String, EmailThreadDetail> _details = {
    'thread-001': EmailThreadDetail(
      id: 'thread-001',
      subject: 'Phỏng vấn vòng 1',
      messages: [
        EmailMessageItem(
          id: 'm-1',
          direction: 'Inbound',
          fromAddress: 'tuyendung@example.test',
          body: 'Chào bạn, hẹn gặp lúc 9h.',
          sentAt: DateTime.now().subtract(const Duration(hours: 4)),
        ),
        EmailMessageItem(
          id: 'm-2',
          direction: 'Outbound',
          fromAddress: 'ungvien@example.test',
          body: 'Cảm ơn anh/chị, tôi sẽ có mặt.',
          sentAt: DateTime.now().subtract(const Duration(hours: 3)),
        ),
      ],
    ),
    'thread-002': EmailThreadDetail(
      id: 'thread-002',
      subject: 'Bổ sung hồ sơ ứng tuyển',
      messages: [
        EmailMessageItem(
          id: 'm-3',
          direction: 'Inbound',
          fromAddress: 'tuyendung@example.test',
          body: 'Vui lòng gửi bổ sung bảng điểm.',
          sentAt: DateTime.now().subtract(const Duration(days: 1)),
        ),
      ],
    ),
  };

  final Set<String> _sentKeys = {};

  @override
  Future<EmailThreadPage> getThreads({int page = 1, int size = 20}) async {
    final start = (page - 1) * size;
    final items = start >= _threads.length
        ? <EmailThreadSummary>[]
        : _threads.skip(start).take(size).toList();
    return EmailThreadPage(items: items, total: _threads.length);
  }

  @override
  Future<EmailThreadDetail> getThread(String threadId) async {
    final detail = _details[threadId];
    if (detail == null) throw StateError('Thread not found');
    return detail;
  }

  @override
  Future<void> reply(
    String threadId,
    String text, {
    required String idempotencyKey,
  }) async {
    final detail = await getThread(threadId);
    if (!_sentKeys.add(idempotencyKey)) return;

    _details[threadId] = EmailThreadDetail(
      id: detail.id,
      subject: detail.subject,
      messages: [
        ...detail.messages,
        EmailMessageItem(
          id: 'local-$idempotencyKey',
          direction: 'Outbound',
          fromAddress: 'ungvien@example.test',
          body: text,
          sentAt: DateTime.now(),
        ),
      ],
    );
  }

  @override
  Future<Uint8List> downloadAttachment(
    String threadId,
    String attachmentId,
  ) async => utf8.encode('demo');
}
