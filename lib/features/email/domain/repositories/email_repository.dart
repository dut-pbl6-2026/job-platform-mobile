import 'dart:typed_data';

import '../models/email_models.dart';

/// Email inbox contract (EMAIL-01/EMAIL-06) served by notif-svc through the
/// gateway, for candidates and recruiters.
abstract class IEmailRepository {
  Future<EmailThreadPage> getThreads({int page = 1, int size = 20});

  Future<EmailThreadDetail> getThread(String threadId);

  /// [idempotencyKey] stays the same when one draft is retried. Throws
  /// `SaveFailure`.
  Future<void> reply(
    String threadId,
    String text, {
    required String idempotencyKey,
  });

  /// Throws `SaveFailure`.
  Future<Uint8List> downloadAttachment(String threadId, String attachmentId);
}
