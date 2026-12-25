import 'package:flutter/material.dart';

import '../../../../core/error/save_failure.dart';
import '../../../../core/session/auth_session.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/app_parts.dart';
import '../../data/repositories/api_collaboration_repository.dart';
import '../../data/repositories/api_note_repository.dart';
import '../../domain/models/mention_text.dart';
import '../../domain/models/note_model.dart';
import '../../domain/repositories/collaboration_repository.dart';
import '../../domain/repositories/note_repository.dart';
import 'member_picker.dart';

/// Threaded hiring notes for one application (COLLAB-03).
class ApplicationNotesPanel extends StatefulWidget {
  const ApplicationNotesPanel({
    super.key,
    required this.applicationId,
    this.repository,
    this.collaboration,
    this.viewerId,
  });

  final String applicationId;
  final INoteRepository? repository;
  final ICollaborationRepository? collaboration;

  /// Overrides the signed-in account (used by tests).
  final String? viewerId;

  @override
  State<ApplicationNotesPanel> createState() => _ApplicationNotesPanelState();
}

class _ApplicationNotesPanelState extends State<ApplicationNotesPanel> {
  late final INoteRepository _repository =
      widget.repository ?? ApiNoteRepository();
  late final ICollaborationRepository _collaboration =
      widget.collaboration ?? ApiCollaborationRepository();
  final TextEditingController _controller = TextEditingController();
  final Map<String, String> _mentions = {};

  List<NoteModel>? _notes;
  String? _error;
  String? _sendError;
  bool _loading = true;
  bool _sending = false;
  String _visibility = 'Team';
  NoteModel? _replyTo;
  NoteModel? _editing;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final notes = await _repository.getNotes(widget.applicationId);
      if (!mounted) return;
      setState(() {
        _notes = notes;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Không tải được ghi chú.';
        _loading = false;
      });
    }
  }

  void _reset() {
    _controller.clear();
    _mentions.clear();
    _replyTo = null;
    _editing = null;
    _sendError = null;
  }

  Future<void> _send() async {
    final body = _controller.text.trim();
    if (body.isEmpty) return;

    setState(() {
      _sending = true;
      _sendError = null;
    });
    try {
      final encoded = encodeMentions(body, _mentions);
      final editing = _editing;
      if (editing != null) {
        await _repository.updateNote(widget.applicationId, editing.id, encoded);
      } else {
        await _repository.addNote(
          widget.applicationId,
          body: encoded,
          visibility: _replyTo?.isPrivate == true ? 'Private' : _visibility,
          parentNoteId: _replyTo?.id,
        );
      }
      if (!mounted) return;
      setState(_reset);
      await _load();
    } on SaveFailure catch (e) {
      if (mounted) setState(() => _sendError = e.message);
    } catch (_) {
      if (mounted) setState(() => _sendError = 'Không gửi được ghi chú.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _delete(NoteModel note) async {
    final confirmed = await confirmAction(
      context,
      title: 'Xóa ghi chú?',
      message: 'Ghi chú sẽ bị xóa với mọi người trong nhóm.',
      confirmLabel: 'Xóa',
    );
    if (!confirmed) return;
    try {
      await _repository.deleteNote(widget.applicationId, note.id);
      await _load();
    } catch (e) {
      if (!mounted) return;
      showAppSnack(
        context,
        e is SaveFailure ? e.message : 'Không xóa được ghi chú.',
      );
    }
  }

  void _startEdit(NoteModel note) {
    final decoded = decodeMentions(note.body);
    setState(() {
      _reset();
      _editing = note;
      _controller.text = decoded.text;
      _mentions.addAll(decoded.mentions);
    });
  }

  Future<void> _mention() async {
    final member = await showMemberPicker(
      context,
      repository: _collaboration,
      title: 'Nhắc đến',
    );
    if (member == null || !mounted) return;
    _mentions[member.fullName] = member.userId;
    final text = _controller.text;
    final selection = _controller.selection;
    final at = selection.isValid ? selection.start : text.length;
    final before = text.substring(0, at);
    final gap = before.isEmpty || before.endsWith(' ') ? '' : ' ';
    final inserted = '$gap@${member.fullName} ';
    _controller.value = TextEditingValue(
      text: '$before$inserted${text.substring(at)}',
      selection: TextSelection.collapsed(offset: at + inserted.length),
    );
  }

  /// Newest threads first, each followed by its replies in order.
  List<(NoteModel, bool)> _thread(List<NoteModel> notes) {
    final byId = {for (final note in notes) note.id: note};
    String rootOf(NoteModel note) {
      var current = note;
      final seen = <String>{};
      while (current.parentNoteId != null &&
          byId[current.parentNoteId] != null &&
          seen.add(current.id)) {
        current = byId[current.parentNoteId]!;
      }
      return current.id;
    }

    int byTime(NoteModel a, NoteModel b) =>
        (a.createdAt ?? DateTime(0)).compareTo(b.createdAt ?? DateTime(0));
    final roots = [
      for (final note in notes)
        if (rootOf(note) == note.id) note,
    ]..sort((a, b) => byTime(b, a));
    return [
      for (final root in roots) ...[
        (root, false),
        for (final reply
            in notes
                .where((n) => n.id != root.id && rootOf(n) == root.id)
                .toList()
              ..sort(byTime))
          (reply, true),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final notes = _notes;
    final composing = _editing != null || _replyTo != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (composing)
          Row(
            children: [
              Expanded(
                child: Text(
                  _editing != null
                      ? 'Đang sửa ghi chú'
                      : 'Đang trả lời ${_replyTo!.authorName ?? 'một thành viên'}',
                  style: context.text.bodySmall,
                ),
              ),
              TextButton(
                onPressed: () => setState(_reset),
                child: const Text('Hủy'),
              ),
            ],
          ),
        TextField(
          controller: _controller,
          minLines: 2,
          maxLines: 5,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Viết ghi chú…'),
        ),
        if (_sendError != null) ...[
          const SizedBox(height: AppSpace.sm),
          ErrorNote(_sendError!),
        ],
        const SizedBox(height: AppSpace.sm),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpace.sm,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Nhắc đến thành viên',
                  icon: const Icon(Icons.alternate_email_rounded),
                  onPressed: _mention,
                ),
                if (_editing == null && _replyTo?.isPrivate != true)
                  DropdownButton<String>(
                    value: _visibility,
                    underline: const SizedBox.shrink(),
                    onChanged: (value) =>
                        setState(() => _visibility = value ?? 'Team'),
                    items: const [
                      DropdownMenuItem(value: 'Team', child: Text('Cả nhóm')),
                      DropdownMenuItem(
                        value: 'Private',
                        child: Text('Chỉ mình tôi'),
                      ),
                    ],
                  ),
              ],
            ),
            FilledButton(
              onPressed: _sending ? null : _send,
              child: _sending
                  ? const ButtonSpinner()
                  : Text(_editing != null ? 'Lưu' : 'Gửi'),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        if (_loading && notes == null) const LinearProgressIndicator(),
        if (_error != null)
          ErrorNote(
            _error!,
            action: TextButton(onPressed: _load, child: const Text('Thử lại')),
          ),
        if (notes != null && notes.isEmpty)
          Text(
            'Chưa có ghi chú nào.',
            style: context.text.bodyMedium?.copyWith(
              color: context.palette.muted,
            ),
          ),
        if (notes != null)
          for (final (note, isReply) in _thread(notes)) _tile(note, isReply),
      ],
    );
  }

  Widget _tile(NoteModel note, bool isReply) {
    final p = context.palette;
    final viewer = widget.viewerId ?? AuthSession.instance.currentUser?.id;
    final mine = viewer != null && viewer == note.authorId;

    return Container(
      margin: EdgeInsets.only(left: isReply ? 24 : 0, bottom: AppSpace.sm),
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 4),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadius.panel),
        border: Border.all(color: p.rule),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  note.authorName ?? 'Một thành viên',
                  style: context.text.titleSmall,
                ),
              ),
              if (note.isPrivate) ...[
                const StatusPill('Chỉ mình tôi', tone: AppTone.warning),
                const SizedBox(width: AppSpace.sm),
              ],
            ],
          ),
          if (note.createdAt != null)
            Text(
              FormatUtils.formatDateTime(note.createdAt!),
              style: context.text.bodySmall,
            ),
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.xs, right: 8),
            child: Text(
              decodeMentions(note.body).text,
              style: context.text.bodyMedium,
            ),
          ),
          Wrap(
            children: [
              TextButton(
                onPressed: () => setState(() {
                  _reset();
                  _replyTo = note;
                }),
                child: const Text('Trả lời'),
              ),
              if (mine) ...[
                TextButton(
                  onPressed: () => _startEdit(note),
                  child: const Text('Sửa'),
                ),
                TextButton(
                  onPressed: () => _delete(note),
                  child: const Text('Xóa'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
