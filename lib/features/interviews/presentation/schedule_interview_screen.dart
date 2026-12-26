import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/error/save_failure.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../core/widgets/app_parts.dart';
import '../../../core/widgets/flow_parts.dart';
import '../domain/models/interview_model.dart';
import '../domain/repositories/interview_repository.dart';
import 'interview_labels.dart';

/// Books a new interview, or moves [existing]. Pops true once saved.
class ScheduleInterviewScreen extends StatefulWidget {
  const ScheduleInterviewScreen({
    super.key,
    required this.repository,
    this.applicationId = '',
    this.existing,
  });

  final IInterviewRepository repository;
  final String applicationId;
  final InterviewModel? existing;

  static Future<bool> open(
    BuildContext context, {
    required IInterviewRepository repository,
    String applicationId = '',
    InterviewModel? existing,
  }) async {
    final saved = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ScheduleInterviewScreen(
          repository: repository,
          applicationId: applicationId,
          existing: existing,
        ),
      ),
    );
    return saved ?? false;
  }

  @override
  State<ScheduleInterviewScreen> createState() =>
      _ScheduleInterviewScreenState();
}

class _ScheduleInterviewScreenState extends State<ScheduleInterviewScreen> {
  // One key per form, so a retry after a lost answer does not book twice.
  final _key = List.generate(
    16,
    (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  late final _location = TextEditingController(text: widget.existing?.location);
  late final _notes = TextEditingController(text: widget.existing?.notes);
  late DateTime? _date = widget.existing?.startsAtUtc?.toLocal();
  late TimeOfDay? _time = _date == null ? null : TimeOfDay.fromDateTime(_date!);
  late int _duration = widget.existing?.durationMinutes ?? 45;
  late String _mode = widget.existing?.mode ?? 'online';
  bool _send = true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _location.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date != null && _date!.isAfter(now) ? _date! : now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked != null && mounted) setState(() => _time = picked);
  }

  Future<void> _save() async {
    final date = _date;
    final time = _time;
    if (date == null || time == null) {
      setState(() => _error = 'Vui lòng chọn ngày và giờ phỏng vấn.');
      return;
    }
    final startsAt = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (!startsAt.isAfter(DateTime.now())) {
      setState(() => _error = 'Thời gian phỏng vấn phải ở tương lai.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    String? text(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();
    final schedule = InterviewSchedule(
      startsAt: startsAt,
      durationMinutes: _duration,
      mode: _mode,
      location: text(_location),
      notes: text(_notes),
      sendInvite: _send,
    );
    try {
      final existing = widget.existing;
      final sent = existing == null
          ? await widget.repository.schedule(
              widget.applicationId,
              schedule,
              idempotencyKey: _key,
            )
          : await widget.repository.reschedule(existing.id, schedule);
      if (!mounted) return;
      showAppSnack(
        context,
        _send && !sent
            ? 'Đã lưu lịch nhưng chưa gửi được email. Hãy báo trực tiếp cho ứng viên.'
            : 'Đã lưu lịch phỏng vấn.',
      );
      Navigator.of(context).pop(true);
    } on SaveFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.fields.isEmpty ? e.message : e.fields.values.join('\n');
      });
    }
  }

  bool _showNotes = false;

  bool get _isDirty {
    final existing = widget.existing;
    final date = existing?.startsAtUtc?.toLocal();
    return _date != date ||
        _time != (date == null ? null : TimeOfDay.fromDateTime(date)) ||
        _location.text != (existing?.location ?? '') ||
        _notes.text != (existing?.notes ?? '') ||
        _duration != (existing?.durationMinutes ?? 45) ||
        _mode != (existing?.mode ?? 'online');
  }

  @override
  Widget build(BuildContext context) => FlowGuard(
    isDirty: () => _isDirty,
    busy: _saving,
    listenable: Listenable.merge([_location, _notes]),
    child: _buildPage(context),
  );

  Widget _buildPage(BuildContext context) {
    final moving = widget.existing != null;
    const gap = SizedBox(height: AppSpace.lg);
    return Scaffold(
      appBar: AppBar(
        title: Text(moving ? 'Đổi lịch phỏng vấn' : 'Đặt lịch phỏng vấn'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.lg),
        children: [
          if (_error != null) ...[ErrorNote(_error!), gap],
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('schedule_date'),
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today_outlined, size: 18),
                  label: Text(
                    _date == null
                        ? 'Chọn ngày'
                        : FormatUtils.formatIsoText(
                            FormatUtils.formatIsoDateOnly(_date!),
                          ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('schedule_time'),
                  onPressed: _pickTime,
                  icon: const Icon(Icons.schedule_rounded, size: 18),
                  label: Text(
                    _time == null
                        ? 'Chọn giờ'
                        : '${_time!.format(context)} '
                              '${gmtLabel(_date ?? DateTime.now())}',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
          gap,
          Text('Thời lượng (phút)', style: context.text.titleSmall),
          const SizedBox(height: AppSpace.xs),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: [
              for (final minutes in {
                30,
                45,
                60,
                90,
                _duration,
              }.toList()..sort())
                ButtonSegment(value: minutes, label: Text('$minutes')),
            ],
            selected: {_duration},
            onSelectionChanged: (v) => setState(() => _duration = v.first),
          ),
          gap,
          if (!moving) ...[
            Text('Hình thức', style: context.text.titleSmall),
            const SizedBox(height: AppSpace.xs),
            SegmentedButton<String>(
              showSelectedIcon: false,
              segments: [
                for (final mode in interviewModeLabels.entries)
                  ButtonSegment(
                    value: mode.key,
                    label: Text(mode.value, textAlign: TextAlign.center),
                  ),
              ],
              selected: {_mode},
              onSelectionChanged: (v) => setState(() => _mode = v.first),
            ),
            gap,
            TextField(
              controller: _location,
              maxLength: 300,
              decoration: const InputDecoration(
                labelText: 'Địa điểm hoặc liên kết họp',
              ),
            ),
            if (_showNotes || _notes.text.isNotEmpty)
              TextField(
                controller: _notes,
                minLines: 2,
                maxLines: 5,
                maxLength: 1000,
                decoration: const InputDecoration(
                  labelText: 'Ghi chú gửi ứng viên',
                  alignLabelWithHint: true,
                ),
              )
            else
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(() => _showNotes = true),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Ghi chú cho ứng viên'),
                ),
              ),
          ],
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              moving ? 'Gửi email cập nhật' : 'Gửi thư mời qua email',
            ),
            value: _send,
            onChanged: (value) => setState(() => _send = value),
          ),
        ],
      ),
      bottomNavigationBar: KeyboardSafe(
        child: BottomActionBar(
          child: ElevatedButton(
            key: const Key('schedule_submit'),
            onPressed: _saving ? null : _save,
            child: _saving
                ? const ButtonSpinner()
                : Text(moving ? 'Lưu lịch mới' : 'Đặt lịch'),
          ),
        ),
      ),
    );
  }
}
