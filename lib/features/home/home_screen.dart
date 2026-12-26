import '../../core/network/gateway_circuit_breaker.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/account_menu_strings.dart';
import '../../core/router/app_router.dart';
import '../../core/services/push_notification_service.dart';
import '../../core/session/auth_session.dart';
import '../../core/theme/app_theme.dart';
import '../jobs/presentation/search_screen.dart';
import '../../core/widgets/app_content.dart';
import '../../core/widgets/app_parts.dart';
import '../../core/widgets/state_view.dart';

import '../../core/widgets/fade_slide_transition.dart';

import '../../core/widgets/account_menu_sheet.dart';
import '../../core/widgets/pressable_card.dart';
import '../../core/widgets/user_avatar.dart';
import '../../core/widgets/vialo_brand.dart';
import '../auth/data/repositories/api_auth_repository.dart';
import '../auth/domain/models/user_model.dart';
import '../auth/domain/repositories/auth_repository.dart';
import '../jobs/data/repositories/api_job_repository.dart';
import '../jobs/domain/models/job_filter_params.dart';
import '../jobs/domain/models/job_model.dart';
import '../jobs/domain/models/recommended_job_model.dart';
import '../jobs/domain/repositories/job_repository.dart';
import '../jobs/presentation/widgets/job_filter_bottom_sheet.dart';
import '../jobs/presentation/widgets/job_shimmer_loading.dart';
import '../jobs/presentation/widgets/job_card.dart';
import '../jobs/presentation/widgets/recommended_jobs_section.dart';

/// Commercial-grade Home Dashboard with fully integrated real-time job search & filtering
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.authRepository, this.jobRepository});

  final IAuthRepository? authRepository;
  final IJobRepository? jobRepository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final IAuthRepository _authRepository;
  late final IJobRepository _jobRepository;

  bool _isLoadingJobs = true;
  bool _isLoadingMore = false;
  String? _errorMessage;

  List<JobModel> _jobs = [];
  int _totalJobs = 0;
  int _currentPage = 0;
  bool _hasNextPage = false;

  List<RecommendedJob> _recommendedJobs = [];
  bool _isLoadingRecommendations = true;
  String? _recommendationsError;

  JobFilterParams _filterParams = const JobFilterParams(pageSize: 10, page: 0);
  String _selectedPill = 'Tất cả';

  static const _locationPill = 'Địa điểm';
  static const _remotePill = 'Từ xa';
  static const _salaryPill = 'Lương từ 30 triệu';

  bool get _isFilterActive =>
      _filterParams.activeFilterCount > 0 ||
      (_selectedPill != 'Tất cả' && _selectedPill != 'Việc làm');

  @override
  void initState() {
    super.initState();
    _authRepository = widget.authRepository ?? ApiAuthRepository();
    _jobRepository = widget.jobRepository ?? ApiJobRepository();
    _fetchJobs();
    _fetchRecommendations();
  }

  Future<void> _fetchRecommendations({bool refresh = false}) async {
    final role = AuthSession.instance.resolvedRole;
    if (role == UserRole.recruiter || role == UserRole.admin) {
      if (mounted) {
        setState(() {
          _isLoadingRecommendations = false;
          _recommendedJobs = [];
        });
      }
      return;
    }

    if (mounted) {
      setState(() {
        _isLoadingRecommendations = true;
        _recommendationsError = null;
      });
    }

    try {
      final items = await _jobRepository.getRecommendedJobs(
        limit: 10,
        refresh: refresh,
      );
      if (mounted) {
        setState(() {
          _recommendedJobs = items;
          _isLoadingRecommendations = false;
          _recommendationsError = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingRecommendations = false;
          _recommendationsError =
              'Không thể tải việc làm gợi ý. Vui lòng thử lại.';
        });
      }
    }
  }

  Future<void> _fetchJobs({bool isResetPage = true}) async {
    if (isResetPage) {
      if (mounted) {
        setState(() {
          _isLoadingJobs = true;
          _errorMessage = null;
          _filterParams = _filterParams.copyWith(page: 0);
        });
      }
    }

    try {
      final result = await _jobRepository.getJobs(_filterParams);
      if (mounted) {
        setState(() {
          _jobs = result.items;
          _totalJobs = result.total;
          _currentPage = result.page;
          _hasNextPage = result.hasNextPage;
          _isLoadingJobs = false;
          _errorMessage = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingJobs = false;
          _errorMessage = 'Không thể tải danh sách việc làm. Vui lòng thử lại.';
        });
      }
    }
  }

  Future<void> _loadMoreJobs() async {
    if (_isLoadingMore || !_hasNextPage) return;

    setState(() => _isLoadingMore = true);

    try {
      final nextPage = _currentPage + 1;
      final nextParams = _filterParams.copyWith(page: nextPage);
      final result = await _jobRepository.getJobs(nextParams);

      if (mounted) {
        setState(() {
          _jobs.addAll(result.items);
          _currentPage = result.page;
          _hasNextPage = result.hasNextPage;
          _isLoadingMore = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingMore = false);
      }
    }
  }

  Future<void> _handleLogout() async {
    final shouldLogout = await confirmAction(
      context,
      title: 'Đăng xuất',
      message: 'Bạn có chắc chắn muốn đăng xuất khỏi ứng dụng?',
      confirmLabel: 'Đăng xuất',
    );
    if (shouldLogout && mounted) {
      await PushNotificationService.instance.unregisterTokenOnLogout();
      await _authRepository.logout();
      if (mounted) {
        context.go(AppRoutes.login);
      }
    }
  }

  void _openFilter() {
    JobFilterBottomSheet.show(
      context,
      currentParams: _filterParams,
      onApply: (params) {
        setState(() {
          _filterParams = params.copyWith(page: 0);
          _selectedPill = 'Tùy chọn';
        });
        _fetchJobs(isResetPage: true);
      },
    );
  }

  void _handlePillTap(String pill) {
    if (pill == _locationPill) {
      _openFilter();
      return;
    }
    const base = JobFilterParams(pageSize: 10, page: 0);
    setState(() {
      _selectedPill = pill;
      _filterParams = switch (pill) {
        _salaryPill => base.copyWith(
          salaryMin: 30000000,
          clearSalaryMin: false,
        ),
        _remotePill => base.copyWith(keyword: 'Remote', clearKeyword: false),
        _ => base,
      };
    });
    _fetchJobs(isResetPage: true);
  }

  void _resetFilters() {
    setState(() {
      _selectedPill = 'Tất cả';
      _filterParams = const JobFilterParams(pageSize: 10, page: 0);
    });
    _fetchJobs(isResetPage: true);
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthSession.instance.currentUser;
    final role = AuthSession.instance.resolvedRole;
    final isRecruiter = role == UserRole.recruiter;
    final isAdmin = role == UserRole.admin;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            GatewayCircuitBreaker.instance.reset();
            await Future.wait([
              _fetchJobs(isResetPage: true),
              _fetchRecommendations(refresh: true),
            ]);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: AppContent(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildTopHeader(user),
                  _buildSearchBar(),
                  const SizedBox(height: AppSpace.md),
                  _buildFilterPills(),
                  if (role != null && !isAdmin) ...[
                    const SizedBox(height: AppSpace.md),
                    _buildQuickShortcuts(role),
                  ],
                  if (!isRecruiter &&
                      !isAdmin &&
                      !_isFilterActive &&
                      (_isLoadingRecommendations ||
                          _recommendationsError != null ||
                          _recommendedJobs.isNotEmpty)) ...[
                    const SizedBox(height: AppSpace.xl),
                    RecommendedJobsSection(
                      recommendations: _recommendedJobs,
                      isLoading: _isLoadingRecommendations,
                      errorMessage: _recommendationsError,
                      onRefresh: () => _fetchRecommendations(refresh: true),
                      onJobTap: (rec) =>
                          context.push('${AppRoutes.jobs}/${rec.job.id}'),
                    ),
                  ],
                  const SizedBox(height: AppSpace.xl),
                  SectionHeader(
                    _isFilterActive
                        ? 'Kết quả tìm kiếm'
                        : (_recommendedJobs.isNotEmpty
                              ? 'Tất cả việc làm'
                              : 'Việc làm đề xuất'),
                    subtitle: _isLoadingJobs || _errorMessage != null
                        ? null
                        : (_isFilterActive
                              ? 'Tìm thấy $_totalJobs cơ hội việc làm'
                              : 'Khám phá cơ hội phù hợp với bạn'),
                    trailing: _isFilterActive
                        ? TextButton(
                            onPressed: _resetFilters,
                            child: const Text('Đặt lại'),
                          )
                        : null,
                  ),
                  _buildJobsList(),
                  const SizedBox(height: AppSpace.xl),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopHeader(UserModel? user) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.sm, bottom: AppSpace.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const VialoLogo(height: 28),
            const Spacer(),
            if (user != null) ...[
              IconButton(
                key: const Key('home_inbox'),
                tooltip: 'Hộp thư',
                icon: const Icon(Icons.mail_outline_rounded),
                onPressed: () => context.push(AppRoutes.inbox),
              ),
              IconButton(
                key: const Key('home_notifications'),
                tooltip: 'Thông báo',
                icon: const Icon(Icons.notifications_none_rounded),
                onPressed: () => context.push(AppRoutes.notifications),
              ),
            ],
            const SizedBox(width: AppSpace.xs),
            Tooltip(
              message: AccountMenuStrings.menuLabel,
              child: Semantics(
                button: true,
                label: AccountMenuStrings.menuLabel,
                child: InkWell(
                  key: const Key('home_account_avatar'),
                  customBorder: const CircleBorder(),
                  onTap: () =>
                      AccountMenuSheet.show(context, onSignOut: _handleLogout),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: UserAvatar(
                      name: user?.name,
                      imageUrl: user?.avatarUrl,
                      radius: 20,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        Text(
          'Xin chào, ${user?.name ?? 'Ứng viên'}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.text.titleMedium,
        ),
      ],
    ),
  );

  Widget _buildSearchBar() {
    final p = context.palette;
    final radius = BorderRadius.circular(AppRadius.control);
    return Material(
      color: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: p.control),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: () {
          SearchScreen.requestFocus();
          context.go(AppRoutes.search);
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppDimensions.searchHeight,
          ),
          child: Row(
            children: [
              const SizedBox(width: AppSpace.md),
              Icon(Icons.search_rounded, color: p.muted),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Text(
                  'Tìm việc, công ty, kỹ năng...',
                  style: context.text.bodyMedium?.copyWith(color: p.muted),
                ),
              ),
              IconButton(
                tooltip: 'Bộ lọc',
                icon: const Icon(Icons.tune_rounded),
                onPressed: _openFilter,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterPills() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final pill in ['Tất cả', _locationPill, _remotePill, _salaryPill])
          Padding(
            padding: const EdgeInsets.only(right: AppSpace.sm),
            child: ChoiceChip(
              label: Text(pill),
              selected: _selectedPill == pill,
              onSelected: (_) => _handlePillTap(pill),
            ),
          ),
      ],
    ),
  );

  Widget _buildQuickShortcuts(UserRole role) {
    final shortcuts = <Widget>[
      if (role == UserRole.recruiter) ...[
        _shortcut(
          Icons.dashboard_outlined,
          'Tổng quan',
          AppRoutes.recruiterDashboard,
        ),
        _shortcut(
          Icons.post_add_rounded,
          'Đăng tin',
          AppRoutes.recruiterPostJob,
        ),
        _shortcut(
          Icons.work_outline_rounded,
          'Tin tuyển dụng',
          AppRoutes.recruiterJobs,
        ),
      ] else ...[
        _shortcut(Icons.send_outlined, 'Đơn ứng tuyển', AppRoutes.applications),
        _shortcut(Icons.bookmark_border_rounded, 'Đã lưu', AppRoutes.savedJobs),
        _shortcut(Icons.description_outlined, 'CV của tôi', AppRoutes.cv),
        _shortcut(Icons.event_outlined, 'Phỏng vấn', AppRoutes.interviews),
      ],
    ];

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < shortcuts.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpace.sm),
            Expanded(child: shortcuts[i]),
          ],
        ],
      ),
    );
  }

  Widget _shortcut(IconData icon, String title, String route) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => AppRoutes.open(context, route),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.xs,
          vertical: AppSpace.md,
        ),
        child: Column(
          children: [
            Icon(icon, size: 22, color: context.palette.accent),
            const SizedBox(height: AppSpace.sm),
            Text(
              title,
              textAlign: TextAlign.center,
              style: context.text.labelSmall?.copyWith(
                color: context.palette.ink,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _buildJobsList() {
    if (_isLoadingJobs) {
      return const JobShimmerLoading(padding: EdgeInsets.zero);
    }

    if (_errorMessage != null) {
      return StateView.error(
        title: _errorMessage!,
        onRetry: () => _fetchJobs(isResetPage: true),
      );
    }

    if (_jobs.isEmpty) {
      return StateView(
        icon: Icons.search_off_rounded,
        title: 'Không tìm thấy việc làm phù hợp',
        message:
            'Thử tìm kiếm với từ khóa khác hoặc điều chỉnh bộ lọc để có kết quả tốt hơn.',
        action: OutlinedButton.icon(
          onPressed: _resetFilters,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: const Text('Xóa bộ lọc & Đặt lại'),
        ),
      );
    }

    return Column(
      children: [
        ListView.separated(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _jobs.length,
          separatorBuilder: (context, index) =>
              const SizedBox(height: AppSpace.md),
          itemBuilder: (context, index) {
            final job = _jobs[index];
            return FadeSlideTransition(
              index: index,
              child: PressableCard(
                onTap: () => context.push('${AppRoutes.jobs}/${job.id}'),
                child: JobCard(
                  job: job,
                  onTap: () => context.push('${AppRoutes.jobs}/${job.id}'),
                ),
              ),
            );
          },
        ),
        if (_hasNextPage) ...[
          const SizedBox(height: AppSpace.lg),
          _isLoadingMore
              ? const ButtonSpinner()
              : OutlinedButton.icon(
                  onPressed: _loadMoreJobs,
                  icon: const Icon(Icons.expand_more_rounded, size: 18),
                  label: const Text('Xem thêm việc làm'),
                ),
        ],
      ],
    );
  }
}
