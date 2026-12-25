import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/save_failure.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_parts.dart';
import '../../../core/widgets/state_view.dart';
import '../../jobs/presentation/widgets/job_card.dart';
import '../data/api_saved_job_repository.dart';
import '../domain/saved_job_repository.dart';

/// Jobs the candidate bookmarked.
class SavedJobsScreen extends StatefulWidget {
  const SavedJobsScreen({super.key, this.repository});

  final ISavedJobRepository? repository;

  @override
  State<SavedJobsScreen> createState() => _SavedJobsScreenState();
}

class _SavedJobsScreenState extends State<SavedJobsScreen> {
  late final ISavedJobRepository _repository =
      widget.repository ?? ApiSavedJobRepository();

  List<SavedJob>? _jobs;
  int _page = 1;
  int _totalPages = 1;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final result = await _repository.list();
      if (!mounted) return;
      setState(() {
        _jobs = [...result.items];
        _page = 1;
        _totalPages = result.totalPages;
      });
    } on SaveFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _loadMore() async {
    setState(() => _loadingMore = true);
    try {
      final result = await _repository.list(page: _page + 1);
      if (!mounted) return;
      setState(() {
        _jobs!.addAll(result.items);
        _page++;
        _totalPages = result.totalPages;
      });
    } on SaveFailure catch (e) {
      if (mounted) showAppSnack(context, e.message);
    }
    if (mounted) setState(() => _loadingMore = false);
  }

  Future<void> _remove(SavedJob saved) async {
    try {
      await _repository.unsave(saved.job.id);
      if (!mounted) return;
      setState(() => _jobs!.remove(saved));
      showAppSnack(context, 'Đã bỏ lưu việc làm.');
    } on SaveFailure catch (e) {
      if (mounted) showAppSnack(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Việc đã lưu')),
    body: RefreshIndicator(onRefresh: _load, child: _body()),
  );

  Widget _body() {
    final jobs = _jobs;
    if (_error != null) {
      return StateView.error(title: _error!, onRetry: _load);
    }
    if (jobs == null) return const ListSkeleton();
    if (jobs.isEmpty) {
      return StateView(
        icon: Icons.bookmark_border_rounded,
        title: 'Chưa lưu việc làm nào',
        message: 'Nhấn biểu tượng đánh dấu ở trang chi tiết để lưu lại.',
        action: FilledButton(
          onPressed: () => context.go(AppRoutes.jobs),
          child: const Text('Tìm việc làm'),
        ),
      );
    }
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpace.lg),
      children: [
        for (final saved in jobs) ...[
          JobCard(
            job: saved.job,
            onTap: () => context.push('/jobs/${saved.job.id}'),
          ),
          Row(
            children: [
              if (!saved.isOpen)
                const StatusPill('Đã ngừng tuyển', tone: AppTone.warning),
              const Spacer(),
              TextButton.icon(
                key: Key('unsave_${saved.job.id}'),
                onPressed: () => _remove(saved),
                icon: const Icon(Icons.bookmark_remove_outlined, size: 18),
                label: const Text('Bỏ lưu'),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
        ],
        if (_page < _totalPages)
          Center(
            child: _loadingMore
                ? const CircularProgressIndicator()
                : OutlinedButton(
                    onPressed: _loadMore,
                    child: const Text('Tải thêm'),
                  ),
          ),
      ],
    );
  }
}
