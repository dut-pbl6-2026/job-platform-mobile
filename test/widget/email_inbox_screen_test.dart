import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_platform_mobile/core/error/save_failure.dart';
import 'package:job_platform_mobile/core/services/file_saver.dart';
import 'package:job_platform_mobile/core/theme/app_theme.dart';
import 'package:job_platform_mobile/features/email/domain/models/email_models.dart';
import 'package:job_platform_mobile/features/email/domain/repositories/email_repository.dart';
import 'package:job_platform_mobile/features/email/presentation/email_inbox_screen.dart';

class _FakeEmailRepository implements IEmailRepository {
  _FakeEmailRepository({this.fail = false, this.failFirstReply = false});

  final bool fail;
  bool failFirstReply;
  final List<String> sentTexts = [];
  final List<String> keys = [];

  @override
  Future<EmailThreadPage> getThreads({int page = 1, int size = 20}) async {
    if (fail) throw StateError('offline');
    return const EmailThreadPage(
      items: [
        EmailThreadSummary(
          id: 't1',
          subject: 'Phỏng vấn vòng 1',
          messageCount: 2,
          snippet: 'Hẹn 9h',
        ),
      ],
      total: 1,
    );
  }

  @override
  Future<EmailThreadDetail> getThread(String threadId) async =>
      const EmailThreadDetail(
        id: 't1',
        subject: 'Phỏng vấn vòng 1',
        messages: [
          EmailMessageItem(
            id: 'm0',
            direction: 'Outbound',
            fromAddress: 'ungvien@example.test',
            body: redactedEmailBody,
          ),
          EmailMessageItem(
            id: 'm1',
            direction: 'Inbound',
            fromAddress: 'hr@example.test',
            body: 'Hẹn 9h nhé',
            attachments: [
              EmailAttachment(id: 'a1', fileName: 'lich.pdf', sizeBytes: 2048),
            ],
          ),
        ],
      );

  @override
  Future<void> reply(
    String threadId,
    String text, {
    required String idempotencyKey,
  }) async {
    keys.add(idempotencyKey);
    if (failFirstReply) {
      failFirstReply = false;
      throw const SaveFailure('Dịch vụ email đang tạm ngừng.');
    }
    sentTexts.add(text);
  }

  @override
  Future<Uint8List> downloadAttachment(
    String threadId,
    String attachmentId,
  ) async => Uint8List.fromList([1, 2, 3]);
}

class _FakeSaver implements IFileSaver {
  final Map<String, int> saved = {};

  @override
  Future<bool> save(String fileName, Uint8List bytes) async {
    saved[fileName] = bytes.length;
    return true;
  }
}

Widget _app(IEmailRepository repository, [IFileSaver? saver]) => MaterialApp(
  theme: AppTheme.lightTheme,
  home: EmailInboxScreen(
    repository: repository,
    fileSaver: saver ?? _FakeSaver(),
    viewerEmail: 'ungvien@example.test',
  ),
);

Future<void> _openThread(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.tap(find.text('Phỏng vấn vòng 1'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('opens a thread and shows redacted and own messages', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_FakeEmailRepository()));
    await _openThread(tester);

    expect(find.text('Hẹn 9h nhé'), findsOneWidget);
    expect(find.text('Bạn'), findsOneWidget);
    expect(
      find.text('Nội dung đã được xóa sau thời hạn lưu trữ một năm.'),
      findsOneWidget,
    );
    expect(find.text(redactedEmailBody), findsNothing);
  });

  testWidgets('a retried draft reuses its idempotency key', (tester) async {
    final repository = _FakeEmailRepository(failFirstReply: true);
    await tester.pumpWidget(_app(repository));
    await _openThread(tester);

    await tester.enterText(find.byType(TextField), 'Tôi sẽ tham gia.');
    await tester.tap(find.byTooltip('Gửi'));
    await tester.pumpAndSettle();
    expect(find.text('Dịch vụ email đang tạm ngừng.'), findsOneWidget);
    expect(find.text('Tôi sẽ tham gia.'), findsOneWidget);

    await tester.tap(find.byTooltip('Gửi'));
    await tester.pumpAndSettle();

    expect(repository.sentTexts, ['Tôi sẽ tham gia.']);
    expect(repository.keys.length, 2);
    expect(repository.keys.first, repository.keys.last);

    await tester.enterText(find.byType(TextField), 'Thư khác');
    await tester.tap(find.byTooltip('Gửi'));
    await tester.pumpAndSettle();
    expect(repository.keys.last, isNot(repository.keys.first));
  });

  testWidgets('saves an attachment', (tester) async {
    final saver = _FakeSaver();
    await tester.pumpWidget(_app(_FakeEmailRepository(), saver));
    await _openThread(tester);

    await tester.tap(find.byKey(const Key('attachment_a1')));
    await tester.pumpAndSettle();

    expect(saver.saved, {'lich.pdf': 3});
  });

  testWidgets('shows the error state when loading fails', (tester) async {
    await tester.pumpWidget(_app(_FakeEmailRepository(fail: true)));
    await tester.pumpAndSettle();

    expect(find.text('Không tải được hộp thư.'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
  });
}
