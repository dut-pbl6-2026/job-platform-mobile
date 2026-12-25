import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_parts.dart';
import '../../../core/widgets/entry_form.dart';
import '../../../core/widgets/state_view.dart';
import '../data/repositories/api_pipeline_stage_repository.dart';
import '../domain/models/pipeline_stage.dart';
import '../domain/repositories/pipeline_stage_repository.dart';

/// Ordered hiring stages of one job (COLLAB-04): list, add and delete.
class HiringStagesScreen extends StatefulWidget {
  const HiringStagesScreen({super.key, required this.jobId, this.repository});

  final String jobId;
  final IPipelineStageRepository? repository;

  @override
  State<HiringStagesScreen> createState() => _HiringStagesScreenState();
}

class _HiringStagesScreenState extends State<HiringStagesScreen> {
  late final IPipelineStageRepository _repository =
      widget.repository ?? ApiPipelineStageRepository();

  List<PipelineStageModel>? _stages;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final stages = await _repository.getStages(widget.jobId);
      if (!mounted) return;
      setState(() {
        _stages = stages;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Không tải được quy trình tuyển dụng.';
        _loading = false;
      });
    }
  }

  static const _kinds = {
    'Active': 'Đang xử lý',
    'Hired': 'Đã tuyển',
    'Rejected': 'Từ chối',
  };

  Future<void> _create() async {
    final saved = await EntryFormScreen.open(
      context,
      title: 'Thêm bước tuyển dụng',
      fields: const [
        FieldSpec(
          'name',
          'Tên bước',
          required: true,
          maxLength: 100,
          hint: 'Ví dụ: Sàng lọc',
        ),
        FieldSpec(
          'kind',
          'Loại bước',
          kind: FieldKind.choice,
          choices: _kinds,
          required: true,
        ),
      ],
      initial: const {'kind': 'Active'},
      onSubmit: (values) => _repository.createStage(
        widget.jobId,
        '${values['name']}',
        '${values['kind']}',
      ),
    );
    if (saved) await _load();
  }

  Future<void> _changeKind(PipelineStageModel stage, String kind) async {
    try {
      await _repository.updateStage(stage.id, kind: kind);
      await _load();
    } catch (_) {
      if (!mounted) return;
      showAppSnack(context, 'Không đổi được loại bước.');
    }
  }

  Future<void> _delete(PipelineStageModel stage) async {
    final confirmed = await confirmAction(
      context,
      title: 'Xoá bước "${stage.name}"?',
      message: 'Hồ sơ đang ở bước này sẽ không còn giai đoạn.',
      confirmLabel: 'Xoá',
      destructive: true,
    );
    if (!confirmed) return;
    try {
      await _repository.deleteStage(stage.id);
      await _load();
    } catch (_) {
      if (!mounted) return;
      showAppSnack(context, 'Không xoá được bước tuyển dụng.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Quy trình tuyển dụng')),
    body: RefreshIndicator(onRefresh: _load, child: _body()),
    bottomNavigationBar: BottomActionBar(
      child: FilledButton.icon(
        onPressed: _create,
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('Thêm bước'),
      ),
    ),
  );

  Widget _body() {
    if (_loading && _stages == null) return const ListSkeleton();
    if (_error != null && _stages == null) {
      return StateView.error(title: _error!, onRetry: _load);
    }

    final stages = _stages ?? const <PipelineStageModel>[];
    if (stages.isEmpty) {
      return const StateView(
        icon: Icons.account_tree_outlined,
        title: 'Chưa có bước nào',
        message: 'Thêm các bước như Sàng lọc, Phỏng vấn, Đề nghị.',
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpace.lg),
      itemCount: stages.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpace.sm),
      itemBuilder: (context, index) {
        final stage = stages[index];
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              radius: 14,
              backgroundColor: context.palette.action,
              child: Text(
                '${index + 1}',
                style: context.text.labelSmall?.copyWith(
                  color: context.palette.onAction,
                ),
              ),
            ),
            title: Text(stage.name, style: context.text.titleSmall),
            subtitle: Text(_kindLabel(stage.kind)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                PopupMenuButton<String>(
                  tooltip: 'Đổi loại bước',
                  onSelected: (kind) => _changeKind(stage, kind),
                  itemBuilder: (_) => [
                    for (final kind in _kinds.entries)
                      PopupMenuItem(value: kind.key, child: Text(kind.value)),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Xoá bước',
                  onPressed: () => _delete(stage),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static String _kindLabel(String kind) => _kinds[kind] ?? 'Đang xử lý';
}
