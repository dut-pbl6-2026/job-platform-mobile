import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/error/save_failure.dart';
import '../../../core/services/file_saver.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../core/widgets/app_parts.dart';
import '../domain/models/interview_model.dart';
import '../domain/repositories/interview_repository.dart';
import 'interview_labels.dart';
import 'schedule_interview_screen.dart';
import 'scorecard_screen.dart';

/// Summary card of one interview; tapping it opens the details and actions.
class InterviewCard extends StatelessWidget {
  const InterviewCard({
    super.key,
    required this.interview,
    required this.repository,
    required this.isRecruiter,
    required this.onChanged,
    this.fileSaver = const DeviceFileSaver(),
  });

  final InterviewModel interview;
  final IInterviewRepository repository;
  final bool isRecruiter;
  final VoidCallback onChanged;
  final IFileSaver fileSaver;

  Future<void> _open(BuildContext context) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useRootNavigator: true,
      useSafeArea: true,
      builder: (_) =>
          _InterviewSheet(interview: interview, isRecruiter: isRecruiter),
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case 'calendar':
        await _saveCalendar(context);
      case 'move':
        if (await ScheduleInterviewScreen.open(
          context,
          repository: repository,
          existing: interview,
        )) {
          onChanged();
        }
      case 'score':
        await Navigator.of(context, rootNavigator: true).push<void>(
          MaterialPageRoute(
            builder: (_) => ScorecardScreen(
              interviewId: interview.id,
              repository: repository,
            ),
          ),
        );
      case 'cancel':
        await _cancel(context);
    }
  }

  Future<void> _saveCalendar(BuildContext context) async {
    try {
      final ics = await repository.getIcs(interview.id);
      final saved = await fileSaver.save('phong-van.ics', utf8.encode(ics));
      if (saved && context.mounted) {
        showAppSnack(context, 'Đã lưu tệp lịch. Mở tệp để thêm vào lịch.');
      }
    } catch (_) {
      if (context.mounted) showAppSnack(context, 'Không lưu được tệp lịch.');
    }
  }

  Future<void> _cancel(BuildContext context) async {
    final confirmed = await confirmAction(
      context,
      title: 'Hủy buổi phỏng vấn?',
      message: 'Ứng viên sẽ nhận email báo hủy.',
      confirmLabel: 'Hủy lịch',
    );
    if (!confirmed) return;
    try {
      final sent = await repository.cancel(interview.id);
      if (context.mounted) {
        showAppSnack(
          context,
          sent
              ? 'Đã hủy lịch phỏng vấn.'
              : 'Đã hủy lịch nhưng chưa gửi được email cho ứng viên.',
        );
      }
      onChanged();
    } on SaveFailure catch (e) {
      if (context.mounted) showAppSnack(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final starts = interview.startsAtUtc;
    final other = isRecruiter
        ? interview.applicantName
        : interview.recruiterName;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(context),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                interview.jobTitle.isEmpty
                    ? 'Buổi phỏng vấn'
                    : interview.jobTitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.text.titleSmall,
              ),
              if (other?.isNotEmpty == true)
                Text(other!, style: context.text.bodyMedium),
              const SizedBox(height: AppSpace.sm),
              Wrap(
                spacing: AppSpace.lg,
                runSpacing: AppSpace.xs,
                children: [
                  MetaText(
                    Icons.schedule_rounded,
                    starts == null
                        ? 'Chưa có thời gian'
                        : FormatUtils.formatDateTime(starts),
                  ),
                  MetaText(
                    interviewModeIcon(interview.mode),
                    interviewModeLabel(interview.mode),
                  ),
                ],
              ),
              if (interview.isCancelled) ...[
                const SizedBox(height: AppSpace.sm),
                const StatusPill('Đã huỷ', tone: AppTone.danger),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _InterviewSheet extends StatelessWidget {
  const _InterviewSheet({required this.interview, required this.isRecruiter});

  final InterviewModel interview;
  final bool isRecruiter;

  @override
  Widget build(BuildContext context) {
    final starts = interview.startsAtUtc;
    void pop(String action) => Navigator.of(context).pop(action);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              interview.jobTitle.isEmpty
                  ? 'Buổi phỏng vấn'
                  : interview.jobTitle,
              style: context.text.titleLarge,
            ),
            const SizedBox(height: AppSpace.md),
            if (starts != null)
              InfoRow(
                icon: Icons.schedule_rounded,
                value:
                    '${FormatUtils.formatDateTime(starts)}, ${timeZoneLabel(starts)}',
              ),
            InfoRow(
              icon: Icons.timelapse_rounded,
              value: '${interview.durationMinutes} phút',
            ),
            InfoRow(
              icon: interviewModeIcon(interview.mode),
              value: interviewModeLabel(interview.mode),
            ),
            if (interview.location?.trim().isNotEmpty == true)
              InfoRow(icon: Icons.place_outlined, value: interview.location!),
            if (isRecruiter && interview.applicantName != null)
              InfoRow(
                icon: Icons.person_outline_rounded,
                label: 'Ứng viên',
                value: interview.applicantName!,
              ),
            if (interview.recruiterName != null)
              InfoRow(
                icon: Icons.badge_outlined,
                label: 'Người phỏng vấn',
                value: interview.recruiterName!,
              ),
            if (interview.notes?.trim().isNotEmpty == true) ...[
              const SizedBox(height: AppSpace.sm),
              Text('Ghi chú', style: context.text.titleSmall),
              Text(interview.notes!, style: context.text.bodyMedium),
            ],
            const SizedBox(height: AppSpace.lg),
            if (!interview.isCancelled)
              FilledButton.icon(
                onPressed: () => pop('calendar'),
                icon: const Icon(Icons.event_available_outlined, size: 18),
                label: const Text('Thêm vào lịch (.ics)'),
              ),
            if (isRecruiter) ...[
              const SizedBox(height: AppSpace.sm),
              OutlinedButton.icon(
                onPressed: () => pop('score'),
                icon: const Icon(Icons.rate_review_outlined, size: 18),
                label: const Text('Phiếu đánh giá'),
              ),
              if (interview.isUpcoming) ...[
                const SizedBox(height: AppSpace.sm),
                OutlinedButton(
                  onPressed: () => pop('move'),
                  child: const Text('Đổi lịch'),
                ),
                TextButton(
                  onPressed: () => pop('cancel'),
                  child: Text(
                    'Hủy buổi phỏng vấn',
                    style: TextStyle(color: context.palette.danger.ink),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
