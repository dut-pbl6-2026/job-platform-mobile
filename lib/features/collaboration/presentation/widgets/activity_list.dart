import 'package:flutter/material.dart';

import '../../../../core/error/save_failure.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/app_parts.dart';
import '../../../../core/widgets/state_view.dart';
import '../../domain/models/collaboration_models.dart';
import '../../domain/repositories/collaboration_repository.dart';
import '../collaboration_labels.dart';

/// Scrolling activity feed of one job or one application, newest first.
class ActivityList extends StatefulWidget {
  const ActivityList({
    super.key,
    required this.repository,
    this.jobId,
    this.applicationId,
  });

  final ICollaborationRepository repository;
  final String? jobId;
  final String? applicationId;

  @override
  State<ActivityList> createState() => _ActivityListState();
}

class _ActivityListState extends State<ActivityList> {
  final List<ActivityEntry> _items = [];
  Map<String, String> _names = const {};
  int _total = 0;
  int _page = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  Future<void> _load({bool reset = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (reset) {
        try {
          final members = await widget.repository.getDirectory();
          _names = {for (final m in members) m.userId: m.fullName};
        } on SaveFailure {
          // The feed stays readable without names.
        }
      }
      final page = await widget.repository.getActivity(
        jobId: widget.jobId,
        applicationId: widget.applicationId,
        page: reset ? 0 : _page + 1,
      );
      if (!mounted) return;
      setState(() {
        if (reset) _items.clear();
        _items.addAll(page.items);
        _page = reset ? 0 : _page + 1;
        _total = page.total;
        _loading = false;
      });
    } on SaveFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) {
      if (_loading) return const ListSkeleton(count: 3);
      if (_error != null) {
        return StateView.error(
          title: _error!,
          onRetry: () => _load(reset: true),
        );
      }
      return const StateView(
        icon: Icons.history_rounded,
        title: 'Chưa có hoạt động nào',
      );
    }
    final more = _items.length < _total;
    return RefreshIndicator(
      onRefresh: () => _load(reset: true),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpace.lg),
        itemCount: _items.length + (more || _error != null ? 1 : 0),
        separatorBuilder: (_, _) => const Divider(height: AppSpace.xl),
        itemBuilder: (context, index) {
          if (index == _items.length) {
            if (_error != null) return ErrorNote(_error!);
            return OutlinedButton(
              onPressed: _loading ? null : _load,
              child: _loading ? const ButtonSpinner() : const Text('Xem thêm'),
            );
          }
          final entry = _items[index];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                activitySentence(entry, (id) => _names[id] ?? 'một thành viên'),
                style: context.text.bodyMedium,
              ),
              if (entry.createdAt != null)
                Text(
                  FormatUtils.formatDateTime(entry.createdAt!),
                  style: context.text.bodySmall,
                ),
            ],
          );
        },
      ),
    );
  }
}
