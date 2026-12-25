import 'package:flutter_test/flutter_test.dart';
import 'package:job_platform_mobile/features/email/domain/models/email_models.dart';
import 'package:job_platform_mobile/features/recruiter/domain/models/recruiter_task.dart';

void main() {
  group('RecruiterTask', () {
    test('parses the app-svc task shape', () {
      final task = RecruiterTask.fromJson({
        'id': 't1',
        'title': 'Chuẩn bị phỏng vấn',
        'status': 'InProgress',
        'priority': 'High',
        'dueAtUtc': '2026-12-31T09:00:00Z',
        'isOverdue': true,
        'checklist': [
          {'id': 'i1', 'label': 'Gửi email', 'isDone': true},
          {'id': 'i2', 'label': 'Gọi ứng viên', 'isDone': false},
        ],
      });

      expect(task.id, 't1');
      expect(task.status, 'InProgress');
      expect(task.priority, 'High');
      expect(task.dueAt, DateTime.utc(2026, 12, 31, 9));
      expect(task.isOverdue, isTrue);
      expect(task.checklist, hasLength(2));
      expect(task.doneCount, 1);
      expect(task.isDone, isFalse);
    });

    test('tolerates missing fields and an empty checklist', () {
      final task = RecruiterTask.fromJson({});

      expect(task.id, '');
      expect(task.status, 'Todo');
      expect(task.checklist, isEmpty);
      expect(task.doneCount, 0);
    });

    test('copyWith changes status and checklist only', () {
      const task = RecruiterTask(id: 't1', title: 'Việc');
      final done = task.copyWith(
        status: 'Done',
        checklist: const [
          RecruiterChecklistItem(id: 'i1', label: 'x', isDone: true),
        ],
      );

      expect(done.status, 'Done');
      expect(done.isDone, isTrue);
      expect(done.title, 'Việc');
      expect(done.checklist.single.isDone, isTrue);
    });
  });

  group('Email models', () {
    test('thread summary reads the last message snippet', () {
      final thread = EmailThreadSummary.fromJson({
        'id': 'th1',
        'subject': 'Phỏng vấn',
        'lastMessageAt': '2026-12-21T09:00:00Z',
        'messageCount': 3,
        'lastMessage': {'body': 'Hẹn gặp nhé'},
      });

      expect(thread.id, 'th1');
      expect(thread.messageCount, 3);
      expect(thread.snippet, 'Hẹn gặp nhé');
      expect(thread.lastMessageAt, DateTime.utc(2026, 12, 21, 9));
    });

    test('thread detail parses messages and direction', () {
      final detail = EmailThreadDetail.fromJson({
        'id': 'th1',
        'subject': 'Phỏng vấn',
        'messages': [
          {
            'id': 'm1',
            'direction': 'Outbound',
            'fromAddress': 'toi@example.test',
            'body': 'Cảm ơn',
            'sentAtUtc': '2026-12-21T09:00:00Z',
          },
        ],
      });

      expect(detail.messages, hasLength(1));
      expect(detail.messages.single.isOutbound, isTrue);
      expect(detail.messages.single.fromAddress, 'toi@example.test');
    });

    test('thread detail tolerates a missing message list', () {
      expect(EmailThreadDetail.fromJson({'id': 'th1'}).messages, isEmpty);
    });
  });
}
