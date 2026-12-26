import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/state_view.dart';
import '../data/repositories/api_application_repository.dart';
import '../domain/models/application_model.dart';
import '../domain/repositories/application_repository.dart';
import 'application_detail_screen.dart';
import 'widgets/application_card.dart';

/// Screen displaying list of user's job applications with status filters (APP-01-03, MOB-01-06)
class ApplicationHistoryScreen extends StatefulWidget {
  final IApplicationRepository? applicationRepository;

  const ApplicationHistoryScreen({super.key, this.applicationRepository});

  @override
  State<ApplicationHistoryScreen> createState() =>
      _ApplicationHistoryScreenState();
}

class _ApplicationHistoryScreenState extends State<ApplicationHistoryScreen> {
  static const int _pageSize = 20;

  late final IApplicationRepository _repository;
  List<ApplicationModel> _applications = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = false;
  int _currentPage = 0;
  String? _errorMessage;
  ApplicationStatus? _selectedStatus;

  final List<ApplicationStatus?> _filterTabs = [
    null, // Tất cả
    ApplicationStatus.pending,
    ApplicationStatus.reviewed,
    ApplicationStatus.shortlisted,
    ApplicationStatus.accepted,
    ApplicationStatus.rejected,
    ApplicationStatus.cancelled,
  ];

  @override
  void initState() {
    super.initState();
    _repository = widget.applicationRepository ?? ApiApplicationRepository();
    _fetchApplications();
  }

  Future<void> _fetchApplications({bool resetPage = true}) async {
    if (resetPage) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
        _currentPage = 0;
      });
    }

    try {
      final list = await _repository.getMyApplications(
        status: _selectedStatus,
        page: _currentPage,
        size: _pageSize,
      );
      if (mounted) {
        setState(() {
          if (resetPage) {
            _applications = list;
          } else {
            _applications = [..._applications, ...list];
          }
          _hasMore = list.length >= _pageSize;
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e is ApplicationRepositoryException
              ? e.message
              : 'Không thể tải lịch sử ứng tuyển lúc này. Vui lòng thử lại.';
          _isLoading = false;
          _isLoadingMore = false;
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
    if (_isLoading || _currentPage != 0) return;
    try {
      final list = await _repository.getMyApplications(
        status: _selectedStatus,
        page: 0,
        size: _pageSize,
      );
      if (!mounted || _currentPage != 0) return;
      setState(() {
        _applications = list;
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
    await _fetchApplications(resetPage: false);
  }

  void _onFilterSelected(ApplicationStatus? status) {
    if (_selectedStatus == status) return;
    setState(() {
      _selectedStatus = status;
    });
    _fetchApplications();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Lịch sử ứng tuyển')),
    body: Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
          child: Row(
            children: [
              for (final status in _filterTabs)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpace.sm),
                  child: FilterChip(
                    label: Text(status?.displayName ?? 'Tất cả'),
                    selected: _selectedStatus == status,
                    showCheckmark: false,
                    onSelected: (_) => _onFilterSelected(status),
                  ),
                ),
            ],
          ),
        ),
        Expanded(child: _buildBody()),
      ],
    ),
  );

  Widget _buildBody() {
    if (_isLoading) return const ListSkeleton();

    if (_errorMessage != null) {
      return StateView.error(
        title: _errorMessage!,
        onRetry: _fetchApplications,
      );
    }

    if (_applications.isEmpty) {
      return StateView(
        icon: Icons.assignment_outlined,
        title: 'Chưa có đơn ứng tuyển nào',
        message: 'Các đơn bạn nộp sẽ hiện ở đây để bạn theo dõi tiến độ.',
        action: FilledButton.icon(
          icon: const Icon(Icons.search_rounded, size: 18),
          label: const Text('Tìm kiếm việc làm ngay'),
          onPressed: () => context.push(AppRoutes.jobs),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchApplications,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpace.lg),
        itemCount: _applications.length + (_hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= _applications.length) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: _isLoadingMore
                    ? const CircularProgressIndicator()
                    : OutlinedButton(
                        onPressed: _loadMore,
                        child: const Text('Tải thêm đơn ứng tuyển'),
                      ),
              ),
            );
          }
          final app = _applications[index];
          return ApplicationCard(
            application: app,
            onTap: () {
              if (GoRouter.maybeOf(context) != null) {
                context.push('/applications/${app.id}');
              } else {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => ApplicationDetailScreen(
                      applicationId: app.id,
                      applicationRepository: _repository,
                    ),
                  ),
                );
              }
            },
          );
        },
      ),
    );
  }
}
