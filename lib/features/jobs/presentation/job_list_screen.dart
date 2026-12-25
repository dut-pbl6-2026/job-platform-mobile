import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/hive_cache_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/state_view.dart';
import '../data/repositories/api_job_repository.dart';
import '../domain/models/job_filter_params.dart';
import '../domain/models/job_model.dart';
import '../domain/repositories/job_repository.dart';
import 'widgets/job_card.dart';
import '../../../core/widgets/fade_slide_transition.dart';
import '../../../core/widgets/pressable_card.dart';
import 'widgets/job_filter_bottom_sheet.dart';
import 'widgets/job_search_bar.dart';
import 'widgets/job_shimmer_loading.dart';

/// Job List and Search Screen (MOB-01-02, JOB-01, SEARCH-01, OFFLINE-01)
class JobListScreen extends StatefulWidget {
  final IJobRepository? jobRepository;

  const JobListScreen({super.key, this.jobRepository});

  @override
  State<JobListScreen> createState() => _JobListScreenState();
}

class _JobListScreenState extends State<JobListScreen> {
  late final IJobRepository _jobRepository;
  final ScrollController _scrollController = ScrollController();

  JobFilterParams _filterParams = const JobFilterParams(pageSize: 10, page: 0);

  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _errorMessage;

  List<JobModel> _jobs = [];
  int _totalJobs = 0;
  int _currentPage = 0;
  bool _hasNextPage = false;
  List<String> _recentSearches = [];

  // Selected quick filter chip
  String _selectedQuickChip = 'Tất cả';

  @override
  void initState() {
    super.initState();
    _jobRepository = widget.jobRepository ?? ApiJobRepository();
    _scrollController.addListener(_onScroll);
    _loadRecentSearches();
    _fetchJobs();
  }

  Future<void> _loadRecentSearches() async {
    final searches = await HiveCacheService.instance.getRecentSearches();
    if (mounted) {
      setState(() {
        _recentSearches = searches;
      });
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;

    // Load next page when reaching 80% scroll extent
    if (currentScroll >= (maxScroll - 250) &&
        _hasNextPage &&
        !_isLoadingMore &&
        !_isLoading) {
      _loadMoreJobs();
    }
  }

  Future<void> _fetchJobs({bool isResetPage = true}) async {
    if (isResetPage) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
        _filterParams = _filterParams.copyWith(page: 0);
      });
    }

    try {
      final result = await _jobRepository.getJobs(_filterParams);
      if (!mounted) return;

      setState(() {
        _jobs = result.items;
        _totalJobs = result.total;
        _currentPage = result.page;
        _hasNextPage = result.hasNextPage;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Không thể tải danh sách việc làm. Vui lòng thử lại.';
      });
    }
  }

  Future<void> _loadMoreJobs() async {
    if (_isLoadingMore || !_hasNextPage) return;

    setState(() => _isLoadingMore = true);

    try {
      final nextPage = _currentPage + 1;
      final nextParams = _filterParams.copyWith(page: nextPage);
      final result = await _jobRepository.getJobs(nextParams);

      if (!mounted) return;

      setState(() {
        _jobs.addAll(result.items);
        _currentPage = result.page;
        _hasNextPage = result.hasNextPage;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingMore = false);
    }
  }

  Future<void> _handleRefresh() async {
    await _fetchJobs(isResetPage: true);
  }

  void _handleSearch(String keyword) {
    _filterParams = _filterParams.copyWith(
      keyword: keyword,
      clearKeyword: keyword.trim().isEmpty,
      page: 0,
    );
    if (keyword.trim().length >= 3) {
      HiveCacheService.instance
          .saveRecentSearch(keyword.trim())
          .then((_) => _loadRecentSearches());
    }
    _fetchJobs(isResetPage: true);
  }

  void _handleOpenFilter() {
    JobFilterBottomSheet.show(
      context,
      currentParams: _filterParams,
      onApply: (updatedParams) {
        setState(() {
          _filterParams = updatedParams;
          _selectedQuickChip = 'Tùy chọn';
        });
        _fetchJobs(isResetPage: true);
      },
    );
  }

  void _handleQuickChipTap(String chip) {
    setState(() {
      _selectedQuickChip = chip;
    });

    switch (chip) {
      case 'Tất cả':
        _filterParams = _filterParams.clearAllFilters();
        break;
      case 'IT / Phần mềm':
        _filterParams = _filterParams.copyWith(
          category: 'Công nghệ thông tin',
          clearLocation: true,
          clearJobType: true,
          clearSalaryMin: true,
        );
        break;
      case 'Từ xa (Remote)':
        _filterParams = _filterParams.copyWith(
          jobType: JobType.remote,
          clearCategory: true,
          clearLocation: true,
          clearSalaryMin: true,
        );
        break;
      case 'Lương cao (30M+)':
        _filterParams = _filterParams.copyWith(
          salaryMin: 30000000,
          clearCategory: true,
          clearLocation: true,
          clearJobType: true,
        );
        break;
    }

    _fetchJobs(isResetPage: true);
  }

  void _navigateToDetail(JobModel job) {
    context.push('${AppRoutes.jobs}/${job.id}');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Tìm việc làm')),
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: JobSearchBar(
            initialValue: _filterParams.keyword ?? '',
            onChanged: _handleSearch,
            onSubmitted: (query) {
              if (query.trim().isNotEmpty) {
                HiveCacheService.instance
                    .saveRecentSearch(query.trim())
                    .then((_) => _loadRecentSearches());
              }
            },
            onFilterTap: _handleOpenFilter,
            activeFilterCount: _filterParams.activeFilterCount,
          ),
        ),
        _buildQuickCategoryChips(),
        if (_recentSearches.isNotEmpty &&
            (_filterParams.keyword == null || _filterParams.keyword!.isEmpty))
          _buildRecentSearches(),
        const Divider(height: 1),
        Expanded(child: _buildBody()),
      ],
    ),
  );

  Widget _buildQuickCategoryChips() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
    child: Row(
      children: [
        for (final chip in const [
          'Tất cả',
          'IT / Phần mềm',
          'Từ xa (Remote)',
          'Lương cao (30M+)',
        ])
          Padding(
            padding: const EdgeInsets.only(right: AppSpace.sm),
            child: ChoiceChip(
              label: Text(chip),
              selected: _selectedQuickChip == chip,
              onSelected: (_) => _handleQuickChipTap(chip),
            ),
          ),
      ],
    ),
  );

  Widget _buildRecentSearches() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
    child: Row(
      children: [
        for (final query in _recentSearches)
          Padding(
            padding: const EdgeInsets.only(right: AppSpace.sm),
            child: InputChip(
              avatar: const Icon(Icons.history_rounded, size: 16),
              label: Text(query),
              onPressed: () => _handleSearch(query),
              deleteButtonTooltipMessage: 'Xóa khỏi lịch sử',
              onDeleted: () async {
                await HiveCacheService.instance.removeRecentSearch(query);
                _loadRecentSearches();
              },
            ),
          ),
        TextButton(
          onPressed: () async {
            await HiveCacheService.instance.clearRecentSearches();
            _loadRecentSearches();
          },
          child: const Text('Xóa lịch sử'),
        ),
      ],
    ),
  );

  Widget _buildBody() {
    // 1. Loading state
    if (_isLoading) {
      return const JobShimmerLoading(itemCount: 4);
    }

    // 2. Error state
    if (_errorMessage != null) {
      return _buildErrorState();
    }

    // 3. Empty state
    if (_jobs.isEmpty) {
      return _buildEmptyState();
    }

    // 4. Success / Loaded State with Pull to Refresh & Infinite Scroll
    return RefreshIndicator(
      onRefresh: _handleRefresh,
      color: context.palette.accent,
      child: ListView.separated(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: _jobs.length + (_hasNextPage ? 2 : 1),
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          // Top header displaying result count
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Tìm thấy $_totalJobs cơ hội việc làm',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: context.palette.muted,
                    ),
                  ),
                  if (_filterParams.hasActiveFilters)
                    TextButton(
                      onPressed: _clearFilters,
                      child: const Text('Xóa bộ lọc'),
                    ),
                ],
              ),
            );
          }

          final jobIndex = index - 1;

          // Bottom loading spinner for pagination
          if (jobIndex == _jobs.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              ),
            );
          }

          final job = _jobs[jobIndex];
          return FadeSlideTransition(
            index: jobIndex,
            child: PressableCard(
              onTap: () => _navigateToDetail(job),
              child: JobCard(job: job, onTap: () => _navigateToDetail(job)),
            ),
          );
        },
      ),
    );
  }

  void _clearFilters() {
    setState(() {
      _filterParams = _filterParams.clearAllFilters();
      _selectedQuickChip = 'Tất cả';
    });
    _fetchJobs(isResetPage: true);
  }

  Widget _buildEmptyState() => StateView(
    icon: Icons.search_off_rounded,
    title: 'Không tìm thấy việc làm phù hợp',
    message: 'Hãy thử từ khóa khác hoặc nới lỏng bộ lọc.',
    action: OutlinedButton.icon(
      icon: const Icon(Icons.refresh_rounded, size: 18),
      label: const Text('Đặt lại tất cả bộ lọc'),
      onPressed: _clearFilters,
    ),
  );

  Widget _buildErrorState() => StateView.error(
    title: _errorMessage ?? 'Đã xảy ra lỗi kết nối',
    onRetry: () => _fetchJobs(isResetPage: true),
  );
}
