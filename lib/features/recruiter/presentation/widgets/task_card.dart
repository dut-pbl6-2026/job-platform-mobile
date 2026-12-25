import 'package:flutter/material.dart';

import '../../../../core/error/save_failure.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/app_parts.dart';
import '../../../../core/widgets/entry_form.dart';
import '../../../collaboration/data/repositories/api_collaboration_repository.dart';
import '../../../collaboration/domain/repositories/collaboration_repository.dart';
import '../../../collaboration/presentation/collaboration_labels.dart';
import '../../../collaboration/presentation/widgets/member_picker.dart';
import '../../domain/models/recruiter_task.dart';
import '../../domain/repositories/recruiter_task_repository.dart';

/// Opens the new-task form for one application. Returns true when created.
Future<bool> openTaskForm(
  BuildContext context,
  IRecruiterTaskRepository repository,
  String applicationId,
) => EntryFormScreen.open(
  context,
  title: 'Thêm công việc',
  fields: const [
    FieldSpec('title', 'Tiêu đề', required: true, maxLength: 200),
    FieldSpec(
      'description',
      'Mô tả',
      kind: FieldKind.multiline,
      maxLength: 2000,
    ),
    FieldSpec('due', 'Hạn hoàn thành', kind: FieldKind.date),
    FieldSpec(
      'priority',
      'Mức ưu tiên',
      kind: FieldKind.choice,
      choices: taskPriorityLabels,
    ),
    FieldSpec(
      'visibility',
      'Ai xem được',
      kind: FieldKind.choice,
      choices: {'Team': 'Cả nhóm', 'Personal': 'Chỉ mình tôi'},
    ),
  ],
  initial: const {'priority': 'Normal', 'visibility': 'Team'},
  onSubmit: (values) {
    final due = DateTime.tryParse('${values['due']}');
    return repository.createTask(applicationId, {
      'title': values['title'],
      'description': values['description'],
      // A date without a time is due at the end of the working day.
      'dueAtUtc': due == null
          ? null
          : DateTime(
              due.year,
              due.month,
              due.day,
              17,
            ).toUtc().toIso8601String(),
      'priority': values['priority'],
      'visibility': values['visibility'],
    });
  },
);

/// One task with its checklist and status actions.
class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.repository,
    required this.onChanged,
    this.collaboration,
  });

  final RecruiterTask task;
  final IRecruiterTaskRepository repository;
  final VoidCallback onChanged;
  final ICollaborationRepository? collaboration;

  Future<void> _run(
    BuildContext context,
    Future<Object?> Function() action,
    String failure,
  ) async {
    try {
      await action();
      onChanged();
    } catch (e) {
      if (context.mounted) {
        showAppSnack(context, e is SaveFailure ? e.message : failure);
      }
    }
  }

  Future<void> _onAction(BuildContext context, String value) async {
    if (value == 'assign') {
      final member = await showMemberPicker(
        context,
        repository: collaboration ?? ApiCollaborationRepository(),
        title: 'Giao công việc cho',
      );
      if (member == null || !context.mounted) return;
      await _run(
        context,
        () => repository.assignTask(task.id, member.userId),
        'Không giao được công việc.',
      );
      return;
    }
    await _run(
      context,
      () => repository.changeStatus(task.id, TaskAction.values.byName(value)),
      'Không cập nhật được công việc.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final done = task.checklist.where((item) => item.isDone).length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(task.title, style: context.text.titleMedium),
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Tùy chọn công việc ${task.title}',
                  onSelected: (value) => _onAction(context, value),
                  itemBuilder: (_) => [
                    if (task.isOpen) ...[
                      if (task.status != 'InProgress')
                        const PopupMenuItem(
                          value: 'start',
                          child: Text('Bắt đầu làm'),
                        ),
                      if (task.status != 'Blocked')
                        const PopupMenuItem(
                          value: 'block',
                          child: Text('Đánh dấu bị chặn'),
                        ),
                      const PopupMenuItem(
                        value: 'assign',
                        child: Text('Giao cho người khác'),
                      ),
                      const PopupMenuItem(
                        value: 'cancel',
                        child: Text('Hủy công việc'),
                      ),
                    ] else
                      const PopupMenuItem(
                        value: 'reopen',
                        child: Text('Mở lại'),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpace.sm),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Wrap(
                spacing: AppSpace.sm,
                runSpacing: AppSpace.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusPill(
                    taskStatusLabels[task.status] ?? 'Khác',
                    tone: taskStatusTone(task.status),
                  ),
                  if (task.isOverdue)
                    const StatusPill('Quá hạn', tone: AppTone.danger),
                  if (task.priority == 'High' || task.priority == 'Urgent')
                    StatusPill(
                      'Ưu tiên ${taskPriorityLabels[task.priority]!.toLowerCase()}',
                      tone: AppTone.warning,
                    ),
                  if (task.dueAt != null)
                    MetaText(
                      Icons.schedule_rounded,
                      FormatUtils.formatDateTime(task.dueAt!),
                    ),
                ],
              ),
            ),
            if (task.description?.isNotEmpty == true) ...[
              const SizedBox(height: AppSpace.sm),
              Text(task.description!, style: context.text.bodySmall),
            ],
            if (task.checklist.isNotEmpty) ...[
              const SizedBox(height: AppSpace.sm),
              Text(
                '$done/${task.checklist.length} mục đã xong',
                style: context.text.bodySmall,
              ),
              for (final item in task.checklist)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: item.isDone,
                  title: Text(item.label, style: context.text.bodyMedium),
                  onChanged: task.isOpen
                      ? (_) => _run(
                          context,
                          () => repository.toggleChecklistItem(item.id),
                          'Không cập nhật được mục checklist.',
                        )
                      : null,
                ),
            ],
            if (task.isOpen)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => _run(
                    context,
                    () => repository.completeTask(task.id),
                    'Không hoàn thành được công việc.',
                  ),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Hoàn thành'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
