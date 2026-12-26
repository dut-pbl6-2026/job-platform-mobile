import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/error/save_failure.dart';
import '../../../core/services/file_saver.dart';
import '../../../core/session/auth_session.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../core/widgets/app_parts.dart';
import '../../../core/widgets/state_view.dart';
import '../data/repositories/api_email_repository.dart';
import '../domain/models/email_models.dart';
import '../domain/repositories/email_repository.dart';

/// Email inbox for candidates and recruiters: thread list, thread detail,
/// attachments and reply (EMAIL-01/EMAIL-06).
class EmailInboxScreen extends StatefulWidget {
  const EmailInboxScreen({
    super.key,
    this.repository,
    this.fileSaver = const DeviceFileSaver(),
    this.viewerEmail,
  });

  final IEmailRepository? repository;
  final IFileSaver fileSaver;

  /// Overrides the signed-in address (used by tests).
  final String? viewerEmail;

  @override
  State<EmailInboxScreen> createState() => _EmailInboxScreenState();
}

class _EmailInboxScreenState extends State<EmailInboxScreen> {
  late final IEmailRepository _repository =
      widget.repository ?? ApiEmailRepository();
  final _replyController = TextEditingController();

  static const _pageSize = 20;

  List<EmailThreadSummary>? _threads;
  int _total = 0;
  int _page = 1;
  bool _loading = true;
  bool _loadingMore = false;
  String? _listError;

  EmailThreadSummary? _open;
  EmailThreadDetail? _detail;
  String? _detailError;

  bool _sending = false;
  String? _sendError;
  String? _draftKey;
  String? _draftText;
  String? _downloading;

  @override
  void initState() {
    super.initState();
    _loadThreads();
  }

  @override
  void dispose() {
    _replyController.dispose();
    super.dispose();
  }

  Future<void> _loadThreads() async {
    setState(() {
      _loading = true;
      _listError = null;
    });
    try {
      final page = await _repository.getThreads(size: _pageSize);
      if (!mounted) return;
      setState(() {
        _threads = page.items;
        _total = page.total;
        _page = 1;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _listError = 'Không tải được hộp thư.';
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    setState(() => _loadingMore = true);
    try {
      final page = await _repository.getThreads(
        page: _page + 1,
        size: _pageSize,
      );
      if (!mounted) return;
      setState(() {
        _threads = [...?_threads, ...page.items];
        _total = page.total;
        _page++;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      showAppSnack(context, 'Không tải thêm được email.');
    }
  }

  Future<void> _openThread(EmailThreadSummary thread) async {
    setState(() {
      _open = thread;
      _detail = null;
      _detailError = null;
      _sendError = null;
    });
    await _loadDetail();
  }

  Future<void> _loadDetail() async {
    final thread = _open;
    if (thread == null) return;
    setState(() => _detailError = null);
    try {
      final detail = await _repository.getThread(thread.id);
      if (!mounted || _open?.id != thread.id) return;
      setState(() => _detail = detail);
    } catch (_) {
      if (!mounted || _open?.id != thread.id) return;
      setState(() => _detailError = 'Không tải được nội dung email.');
    }
  }

  void _close() {
    setState(() {
      _open = null;
      _detail = null;
      _replyController.clear();
      _draftKey = _draftText = null;
    });
    _loadThreads();
  }

  static String _newKey() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  Future<void> _send() async {
    final text = _replyController.text.trim();
    final detail = _detail;
    if (text.isEmpty || detail == null || _sending) return;

    // One key per draft: a retry of the same text must not send twice.
    if (_draftText != text) {
      _draftText = text;
      _draftKey = _newKey();
    }
    setState(() {
      _sending = true;
      _sendError = null;
    });
    try {
      await _repository.reply(detail.id, text, idempotencyKey: _draftKey!);
    } on SaveFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _sendError = e.fields['text'] ?? e.message;
      });
      return;
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _sendError = 'Không gửi được trả lời.';
      });
      return;
    }
    if (!mounted) return;
    _replyController.clear();
    _draftKey = _draftText = null;
    setState(() => _sending = false);
    showAppSnack(context, 'Đã gửi trả lời.');
    await _loadDetail();
  }

  Future<void> _download(EmailAttachment attachment) async {
    final detail = _detail;
    if (detail == null) return;
    setState(() => _downloading = attachment.id);
    try {
      final bytes = await _repository.downloadAttachment(
        detail.id,
        attachment.id,
      );
      final saved = await widget.fileSaver.save(attachment.fileName, bytes);
      if (saved && mounted) {
        showAppSnack(context, 'Đã lưu ${attachment.fileName}');
      }
    } on SaveFailure catch (e) {
      if (mounted) showAppSnack(context, e.message);
    } catch (_) {
      if (mounted) showAppSnack(context, 'Không lưu được tệp trên thiết bị.');
    } finally {
      if (mounted) setState(() => _downloading = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final open = _open;
    if (open == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Hộp thư')),
        body: _buildList(),
      );
    }
    final detail = _detail;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            tooltip: 'Quay lại',
            onPressed: _close,
          ),
          title: Text(
            detail?.subject ?? open.subject,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.text.titleMedium,
          ),
        ),
        body: _buildDetail(),
        bottomNavigationBar: detail == null ? null : _buildComposer(),
      ),
    );
  }

  Widget _buildList() {
    final threads = _threads;
    if (_loading && threads == null) return const ListSkeleton();
    if (_listError != null && threads == null) {
      return StateView.error(title: _listError!, onRetry: _loadThreads);
    }
    if (threads == null || threads.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadThreads,
        child: const StateView(
          icon: Icons.mail_outline_rounded,
          title: 'Chưa có email nào',
          message:
              'Email trao đổi giữa ứng viên và nhà tuyển dụng sẽ hiện ở đây.',
        ),
      );
    }

    final more = threads.length < _total;
    return RefreshIndicator(
      onRefresh: _loadThreads,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpace.lg),
        itemCount: threads.length + (more ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: AppSpace.sm),
        itemBuilder: (context, index) {
          if (index == threads.length) {
            return OutlinedButton(
              onPressed: _loadingMore ? null : _loadMore,
              child: _loadingMore
                  ? const ButtonSpinner()
                  : const Text('Xem thêm'),
            );
          }
          return _threadCard(threads[index]);
        },
      ),
    );
  }

  Widget _threadCard(EmailThreadSummary thread) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => _openThread(thread),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              thread.subject,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.text.titleSmall,
            ),
            if (thread.lastFrom.isNotEmpty)
              Text(
                thread.lastFrom,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.bodySmall,
              ),
            const SizedBox(height: AppSpace.xs),
            Text(
              thread.snippet == redactedEmailBody
                  ? 'Nội dung đã hết hạn lưu trữ'
                  : thread.snippet,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.text.bodyMedium,
            ),
            const SizedBox(height: AppSpace.sm),
            Wrap(
              spacing: AppSpace.lg,
              runSpacing: AppSpace.xs,
              children: [
                if (thread.lastMessageAt != null)
                  MetaText(
                    Icons.schedule_rounded,
                    FormatUtils.formatDateTime(thread.lastMessageAt!),
                  ),
                MetaText(Icons.forum_outlined, '${thread.messageCount} thư'),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  Widget _buildDetail() {
    final detail = _detail;
    if (_detailError != null && detail == null) {
      return StateView.error(title: _detailError!, onRetry: _loadDetail);
    }
    if (detail == null) return const ListSkeleton(count: 3);
    final count = detail.messages.length;
    // Reversed so the newest message is on screen when the thread opens.
    return Align(
      alignment: Alignment.topCenter,
      child: ListView.separated(
        reverse: true,
        shrinkWrap: true,
        padding: const EdgeInsets.all(AppSpace.lg),
        itemCount: count,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpace.md),
        itemBuilder: (context, index) =>
            _messageCard(detail.messages[count - 1 - index]),
      ),
    );
  }

  Widget _messageCard(EmailMessageItem message) {
    final viewer =
        (widget.viewerEmail ?? AuthSession.instance.currentUser?.email ?? '')
            .trim()
            .toLowerCase();
    final mine =
        viewer.isNotEmpty && message.fromAddress.toLowerCase() == viewer;
    final p = context.palette;

    return Padding(
      padding: EdgeInsets.only(left: mine ? 32 : 0, right: mine ? 0 : 32),
      child: Container(
        padding: const EdgeInsets.all(AppSpace.md),
        decoration: BoxDecoration(
          color: mine ? p.info.soft : p.surface,
          borderRadius: BorderRadius.circular(AppRadius.panel),
          border: Border.all(color: mine ? p.info.line : p.rule),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              mine ? 'Bạn' : message.fromAddress,
              style: context.text.titleSmall,
            ),
            if (message.sentAt != null)
              Text(
                FormatUtils.formatDateTime(message.sentAt!),
                style: context.text.bodySmall,
              ),
            const SizedBox(height: AppSpace.sm),
            message.isRedacted
                ? Text(
                    'Nội dung đã được xóa sau thời hạn lưu trữ một năm.',
                    style: context.text.bodySmall,
                  )
                : SelectableText(message.body, style: context.text.bodyMedium),
            for (final attachment in message.attachments) ...[
              const SizedBox(height: AppSpace.sm),
              OutlinedButton(
                key: Key('attachment_${attachment.id}'),
                onPressed: _downloading == null
                    ? () => _download(attachment)
                    : null,
                child: Row(
                  children: [
                    _downloading == attachment.id
                        ? const ButtonSpinner()
                        : const Icon(Icons.download_rounded, size: 18),
                    const SizedBox(width: AppSpace.sm),
                    Expanded(
                      child: Text(
                        attachment.fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      _size(attachment.sizeBytes),
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _size(int bytes) => bytes < 1024 * 1024
      ? '${max(1, bytes ~/ 1024)} KB'
      : '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

  Widget _buildComposer() => KeyboardSafe(
    child: BottomActionBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_sendError != null) ...[
            ErrorNote(_sendError!),
            const SizedBox(height: AppSpace.sm),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: _replyController,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'Nhập nội dung trả lời',
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: context.palette.action,
                  foregroundColor: context.palette.onAction,
                ),
                onPressed: _sending ? null : _send,
                icon: _sending
                    ? const ButtonSpinner()
                    : const Icon(Icons.send_rounded),
                tooltip: 'Gửi',
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
