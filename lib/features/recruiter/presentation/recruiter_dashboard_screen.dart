import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/session/auth_session.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_parts.dart';
import '../data/repositories/api_recruiter_repository.dart';
import '../domain/models/recruiter_models.dart';
import '../domain/repositories/recruiter_repository.dart';

/// Recruiter overview (Figma "Tổng quan tuyển dụng").
class RecruiterDashboardScreen extends StatefulWidget {
  final IRecruiterRepository? repository;
  final bool? isMock;

  const RecruiterDashboardScreen({super.key, this.repository, this.isMock});

  @override
  State<RecruiterDashboardScreen> createState() =>
      _RecruiterDashboardScreenState();
}

class _RecruiterDashboardScreenState extends State<RecruiterDashboardScreen> {
  late final IRecruiterRepository _repository;
  RecruiterStats _stats = const RecruiterStats(
    activeJobsCount: 0,
    newApplicationsCount: 0,
    viewsCount: 0,
    interviewsCount: 0,
  );
  bool _isLoading = true;
  bool _isMockMode = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ApiRecruiterRepository();
    _fetchDashboard();
  }

  Future<void> _fetchDashboard() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }
    try {
      final stats = await _repository.getDashboardStats();
      if (mounted) {
        setState(() {
          _stats = stats;
          _isLoading = false;
          _isMockMode = widget.isMock ?? _repository.isMock;
          _errorMessage = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isMockMode = widget.isMock ?? _repository.isMock;
          _errorMessage =
              'Không thể tải số liệu tuyển dụng lúc này. Vui lòng thử lại.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = AuthSession.instance.currentUser?.name.trim() ?? '';
    final ready = !_isLoading && _errorMessage == null;
    String count(int value) => ready ? '$value' : '—';

    return Scaffold(
      appBar: AppBar(title: const Text('Tổng quan tuyển dụng')),
      body: RefreshIndicator(
        onRefresh: _fetchDashboard,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpace.lg),
          children: [
            if (_isMockMode) ...[
              const Align(
                alignment: Alignment.centerLeft,
                child: StatusPill(
                  'Dữ liệu mẫu (Mock Flag)',
                  tone: AppTone.info,
                ),
              ),
              const SizedBox(height: AppSpace.sm),
            ],
            Text('Chào nhà tuyển dụng', style: context.text.titleLarge),
            if (name.isNotEmpty) Text(name, style: context.text.bodySmall),
            const SizedBox(height: AppSpace.md),
            if (_errorMessage != null) ...[
              ErrorNote(
                _errorMessage!,
                action: TextButton(
                  onPressed: _fetchDashboard,
                  child: const Text('Thử lại'),
                ),
              ),
              const SizedBox(height: AppSpace.md),
            ],
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _metric(count(_stats.activeJobsCount), 'Tin đang mở'),
                  const SizedBox(width: AppSpace.sm),
                  _metric(count(_stats.newApplicationsCount), 'Hồ sơ mới'),
                  const SizedBox(width: AppSpace.sm),
                  _metric(count(_stats.interviewsCount), 'Phù hợp'),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.lg),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _tile(
                    Icons.people_outline_rounded,
                    'Hồ sơ ứng viên',
                    AppRoutes.recruiterCandidates,
                  ),
                  _tile(
                    Icons.list_alt_rounded,
                    'Quản lý tin tuyển dụng',
                    AppRoutes.recruiterJobs,
                  ),
                  _tile(
                    Icons.task_alt_rounded,
                    'Công việc của tôi',
                    AppRoutes.recruiterTasks,
                  ),
                  _tile(
                    Icons.event_outlined,
                    'Lịch phỏng vấn',
                    AppRoutes.interviews,
                  ),
                  _tile(Icons.inbox_outlined, 'Hộp thư', AppRoutes.inbox),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.lg),
            Text('Công ty', style: context.text.titleSmall),
            const SizedBox(height: AppSpace.sm),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _tile(
                    Icons.apartment_outlined,
                    'Hồ sơ công ty',
                    AppRoutes.companyProfile,
                  ),
                  _tile(
                    Icons.vpn_key_outlined,
                    'Mã mời đăng ký',
                    AppRoutes.recruiterInviteCodes,
                  ),
                  _tile(
                    Icons.person_add_alt_1_outlined,
                    'Yêu cầu tham gia công ty',
                    AppRoutes.recruiterJoinRequests,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: FilledButton.icon(
          onPressed: () => context.push(AppRoutes.recruiterPostJob),
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text('Đăng tin mới'),
        ),
      ),
    );
  }

  Widget _metric(String value, String label) => Expanded(
    child: SectionCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.sm,
        vertical: AppSpace.md,
      ),
      child: Column(
        children: [
          Text(
            value,
            style: context.text.headlineSmall?.copyWith(
              color: context.palette.accent,
            ),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: context.text.bodySmall,
          ),
        ],
      ),
    ),
  );

  Widget _tile(IconData icon, String title, String route) => ListTile(
    leading: Icon(icon, color: context.palette.accent),
    title: Text(title, style: context.text.titleSmall),
    trailing: Icon(Icons.chevron_right_rounded, color: context.palette.muted),
    onTap: () => AppRoutes.open(context, route),
  );
}
