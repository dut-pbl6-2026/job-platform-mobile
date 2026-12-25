import 'package:flutter/material.dart';

import '../../../core/error/save_failure.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/state_view.dart';
import '../../collaboration/domain/repositories/collaboration_repository.dart';
import '../data/repositories/api_recruiter_task_repository.dart';
import '../domain/models/recruiter_task.dart';
import '../domain/repositories/recruiter_task_repository.dart';
import 'widgets/task_card.dart';

/// Recruiter task queue with filters and per-task checklists (TASK-01/TASK-02).
class RecruiterTasksScreen extends StatefulWidget {
  const RecruiterTasksScreen({super.key, this.repository, this.collaboration});

  final IRecruiterTaskRepository? repository;
  final ICollaborationRepository? collaboration;

  @override
  State<RecruiterTasksScreen> createState() => _RecruiterTasksScreenState();
}

/// Server filter of `GET /api/tasks/mine`; the key `overdue` is its own flag.
const _filters = {
  '': 'Tất cả',
  'Todo': 'Cần làm',
  'InProgress': 'Đang làm',
  'Blocked': 'Bị chặn',
  'overdue': 'Trễ hạn',
  'Done': 'Đã xong',
  'Cancelled': 'Đã hủy',
};

class _RecruiterTasksScreenState extends State<RecruiterTasksScreen> {
  late final IRecruiterTaskRepository _repository =
      widget.repository ?? ApiRecruiterTaskRepository();

  List<RecruiterTask>? _tasks;
  String? _error;
  String _filter = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final filter = _filter;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final tasks = await _repository.getMyTasks(
        status: filter.isEmpty || filter == 'overdue' ? null : filter,
        overdue: filter == 'overdue',
      );
      if (!mounted || filter != _filter) return;
      setState(() {
        _tasks = tasks;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || filter != _filter) return;
      setState(() {
        _error = e is SaveFailure
            ? e.message
            : 'Không tải được danh sách công việc.';
        _loading = false;
      });
    }
  }

  void _select(String filter) {
    if (filter == _filter) return;
    setState(() {
      _filter = filter;
      _tasks = null;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Công việc của tôi')),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
            child: Row(
              children: [
                for (final filter in _filters.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpace.sm),
                    child: ChoiceChip(
                      label: Text(filter.value),
                      selected: _filter == filter.key,
                      onSelected: (_) => _select(filter.key),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(onRefresh: _load, child: _body()),
          ),
        ],
      ),
    );
  }

  Widget _body() {
    final tasks = _tasks;
    if (tasks == null) {
      if (_loading) return const ListSkeleton();
      return StateView.error(title: _error!, onRetry: _load);
    }
    if (tasks.isEmpty) {
      return StateView(
        icon: Icons.task_alt_rounded,
        title: _filter.isEmpty
            ? 'Chưa có công việc nào'
            : 'Không có công việc khớp bộ lọc',
        message: _filter.isEmpty
            ? 'Công việc được giao cho bạn sẽ hiện ở đây.'
            : null,
      );
    }
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpace.lg),
      itemCount: tasks.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpace.md),
      itemBuilder: (context, index) => TaskCard(
        task: tasks[index],
        repository: _repository,
        collaboration: widget.collaboration,
        onChanged: _load,
      ),
    );
  }
}
