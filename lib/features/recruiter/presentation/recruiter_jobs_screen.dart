import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/error/error_mapper.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_parts.dart';
import '../../../core/widgets/state_view.dart';
import '../data/repositories/api_recruiter_repository.dart';
import '../domain/models/recruiter_models.dart';
import '../domain/repositories/recruiter_repository.dart';
import 'post_job_screen.dart';

/// Company job postings (Figma "Tin tuyển dụng của tôi").
class RecruiterJobsScreen extends StatefulWidget {
  final IRecruiterRepository? repository;
  final bool? isMock;

  const RecruiterJobsScreen({super.key, this.repository, this.isMock});

  @override
  State<RecruiterJobsScreen> createState() => _RecruiterJobsScreenState();
}

class _RecruiterJobsScreenState extends State<RecruiterJobsScreen> {
  static const int _pageSize = 20;

  late final IRecruiterRepository _repository;
  List<RecruiterJob> _jobs = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = false;
  int _currentPage = 1;
  String? _selectedStatus;
  bool _onlyMine = false;
  String? _errorMessage;
  bool _isMockMode = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ApiRecruiterRepository();
    _fetchJobs();
  }

  Future<void> _fetchJobs({bool resetPage = true}) async {
    if (resetPage) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
        _currentPage = 1;
      });
    }

    try {
      final items = await _repository.getMyJobs(
        status: _selectedStatus,
        page: _currentPage,
        pageSize: _pageSize,
      );
      if (mounted) {
        setState(() {
          if (resetPage) {
            _jobs = items;
          } else {
            _jobs = [..._jobs, ...items];
          }
          _hasMore = items.length >= _pageSize;
          _isLoading = false;
          _isLoadingMore = false;
          _isMockMode = widget.isMock ?? _repository.isMock;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isLoadingMore = false;
          _errorMessage = failureMessage(
            e,
            fallback: 'Không tải được tin tuyển dụng. Vui lòng thử lại.',
          );
          _isMockMode = widget.isMock ?? _repository.isMock;
        });
      }
    }
  }

  bool _visible = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The tab stays alive: catch up on what changed while it was away.
    final visible = TickerMode.of(context);
    if (visible && !_visible) _refreshQuietly();
    _visible = visible;
  }

  /// Keeps the current list on screen, and on failure. Skipped once more pages
  /// are loaded, so the scroll position survives.
  Future<void> _refreshQuietly() async {
    if (_isLoading || _currentPage != 1) return;
    try {
      final list = await _repository.getMyJobs(
        status: _selectedStatus,
        page: 1,
        pageSize: _pageSize,
      );
      if (!mounted || _currentPage != 1) return;
      setState(() {
        _jobs = list;
        _hasMore = list.length >= _pageSize;
        _errorMessage = null;
      });
    } catch (_) {}
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || !_hasMore) return;
    setState(() {
      _isLoadingMore = true;
      _currentPage += 1;
    });
    await _fetchJobs(resetPage: false);
  }

  Future<void> _openCreateOrEdit({RecruiterJob? job}) async {
    bool? changed;
    if (GoRouter.maybeOf(context) != null) {
      changed = await context.push<bool>(
        AppRoutes.recruiterPostJob,
        extra: job,
      );
    } else {
      changed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) =>
              PostJobScreen(repository: _repository, initialJob: job),
        ),
      );
    }
    if (changed == true && mounted) {
      await _fetchJobs(resetPage: true);
    }
  }

  Future<void> _confirmAndDeleteJob(RecruiterJob job) async {
    final confirmed = await confirmAction(
      context,
      title: 'Xác nhận xóa tin tuyển dụng',
      message: 'Bạn có chắc chắn muốn xóa tin "${job.title}" không?',
      confirmLabel: 'Xóa tin',
      destructive: true,
    );

    if (!confirmed || !mounted) return;

    try {
      await _repository.deleteJob(job.id);
      if (!mounted) return;
      setState(() {
        _jobs = _jobs.where((j) => j.id != job.id).toList();
      });
      showAppSnack(context, 'Đã xóa tin tuyển dụng: ${job.title}');
    } catch (e) {
      if (!mounted) return;
      final raw = e.toString().replaceFirst('Exception: ', '').trim();
      showAppSnack(
        context,
        raw.isNotEmpty && !raw.contains('DioException')
            ? raw
            : 'Không thể xóa tin tuyển dụng lúc này. Vui lòng thử lại.',
      );
    }
  }

  String _statusLabel(RecruiterJob job) => job.isOpen
      ? 'Đang mở'
      : job.isClosed
      ? 'Đã đóng'
      : 'Khác';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Tin tuyển dụng của tôi')),
    body: _body(),
    bottomNavigationBar: BottomActionBar(
      child: FilledButton.icon(
        onPressed: () => _openCreateOrEdit(),
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('Tạo tin mới'),
      ),
    ),
  );

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(right: AppSpace.sm),
    child: ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    ),
  );

  Widget _body() {
    final filters = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
      child: Row(
        children: [
          for (final filter in const [
            ('Tất cả', null),
            ('Đang mở', 'Active'),
            ('Đã đóng', 'Closed'),
          ])
            _chip(filter.$1, _selectedStatus == filter.$2, () {
              setState(() => _selectedStatus = filter.$2);
              _fetchJobs(resetPage: true);
            }),
          _chip(
            'Tôi đăng',
            _onlyMine,
            () => setState(() => _onlyMine = !_onlyMine),
          ),
        ],
      ),
    );
    final jobs = [
      for (final job in _jobs)
        if (!_onlyMine || job.postedByMe) job,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        filters,
        Expanded(
          child: _isLoading
              ? const ListSkeleton()
              : _errorMessage != null
              ? StateView.error(title: _errorMessage!, onRetry: _fetchJobs)
              : RefreshIndicator(
                  onRefresh: _fetchJobs,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppSpace.lg),
                    children: [
                      if (_isMockMode) ...[
                        const StatusPill(
                          'Dữ liệu mẫu (Mock Flag)',
                          tone: AppTone.info,
                        ),
                        const SizedBox(height: AppSpace.md),
                      ],
                      if (jobs.isEmpty)
                        const StateView(
                          icon: Icons.campaign_outlined,
                          title: 'Chưa có tin tuyển dụng',
                          message: 'Tin của công ty bạn sẽ hiện ở đây.',
                        ),
                      for (final job in jobs) ...[
                        _card(job),
                        const SizedBox(height: AppSpace.md),
                      ],
                      if (_hasMore)
                        Center(
                          child: _isLoadingMore
                              ? const CircularProgressIndicator()
                              : OutlinedButton(
                                  onPressed: _loadMore,
                                  child: const Text('Tải thêm tin tuyển dụng'),
                                ),
                        ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  Widget _card(RecruiterJob job) => SectionCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpace.sm),
                child: Text(job.title, style: context.text.titleMedium),
              ),
            ),
            if (job.canManage) ...[
              IconButton(
                key: Key('edit_recruiter_job_${job.id}'),
                icon: const Icon(Icons.edit_outlined, size: 20),
                tooltip: 'Chỉnh sửa tin',
                onPressed: () => _openCreateOrEdit(job: job),
              ),
            ],
          ],
        ),
        Text('${job.location} · ${job.salary}', style: context.text.bodySmall),
        const SizedBox(height: AppSpace.sm),
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            StatusPill(
              _statusLabel(job),
              tone: job.isOpen ? AppTone.success : AppTone.neutral,
            ),
            if (job.postedByMe)
              const StatusPill('Tôi đăng', tone: AppTone.info),
            if (!job.canManage)
              const StatusPill('Chỉ xem', tone: AppTone.warning),
            Text(
              '${job.applicationsCount} hồ sơ · ${job.viewsCount} lượt xem',
              style: context.text.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => context.push(
                  '${AppRoutes.recruiterCandidates}?jobId=${job.id}',
                ),
                child: Text('Xem ứng viên (${job.applicationsCount})'),
              ),
            ),
            PopupMenuButton<String>(
              key: Key('recruiter_job_menu_${job.id}'),
              tooltip: 'Quản lý ${job.title}',
              onSelected: (path) => path == 'delete'
                  ? _confirmAndDeleteJob(job)
                  : context.push('/recruiter/jobs/${job.id}/$path'),
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'team',
                  child: Text('Nhóm tuyển dụng'),
                ),
                const PopupMenuItem(
                  value: 'stages',
                  child: Text('Quy trình tuyển dụng'),
                ),
                const PopupMenuItem(
                  value: 'activity',
                  child: Text('Hoạt động'),
                ),
                if (job.canManage)
                  PopupMenuItem(
                    key: Key('delete_recruiter_job_${job.id}'),
                    value: 'delete',
                    child: Text(
                      'Xóa tin',
                      style: TextStyle(color: context.palette.danger.ink),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ],
    ),
  );
}
