import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../../core/error/save_failure.dart';
import '../../../core/router/app_router.dart';
import '../../../core/session/auth_session.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_parts.dart';
import '../../../core/widgets/state_view.dart';
import '../../auth/domain/models/user_model.dart';
import '../../saved_jobs/data/api_saved_job_repository.dart';
import '../../saved_jobs/domain/saved_job_repository.dart';
import '../data/repositories/api_job_repository.dart';
import '../domain/models/job_model.dart';
import '../domain/repositories/job_repository.dart';
import 'widgets/job_detail_bottom_bar.dart';
import 'widgets/job_detail_content.dart';
import 'widgets/job_detail_header.dart';
import 'widgets/job_detail_shimmer_loading.dart';
import '../../applications/data/repositories/api_application_repository.dart';
import '../../applications/domain/repositories/application_repository.dart';
import '../../applications/presentation/apply_job_screen.dart';

/// Job Detail Screen (MOB-01-03, JOB-01-05)
class JobDetailScreen extends StatefulWidget {
  final String jobId;
  final IJobRepository? jobRepository;
  final ISavedJobRepository? savedJobRepository;
  final IApplicationRepository? applicationRepository;

  const JobDetailScreen({
    super.key,
    required this.jobId,
    this.jobRepository,
    this.savedJobRepository,
    this.applicationRepository,
  });

  @override
  State<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends State<JobDetailScreen> {
  late final IJobRepository _jobRepository;
  bool _isLoading = true;
  String? _errorMessage;
  JobModel? _job;
  late final ISavedJobRepository _savedJobs =
      widget.savedJobRepository ?? ApiSavedJobRepository();

  /// Null until the saved state is known.
  bool? _saved;
  bool _saving = false;

  bool get _canSave => AuthSession.instance.resolvedRole == UserRole.user;

  late final IApplicationRepository _applications =
      widget.applicationRepository ?? ApiApplicationRepository();
  bool _applied = false;

  Future<void> _loadApplied() async {
    if (!_canSave || !AuthSession.instance.isAuthenticated) return;
    try {
      final applied = await _applications.hasApplied(widget.jobId);
      if (mounted) setState(() => _applied = applied);
    } catch (_) {
      // Unknown: the server still refuses a second application.
    }
  }

  Future<void> _loadSaved() async {
    if (!_canSave) return;
    try {
      final saved = await _savedJobs.isSaved(widget.jobId);
      if (mounted) setState(() => _saved = saved);
    } on SaveFailure {
      // The toggle stays usable: saving twice is harmless.
      if (mounted) setState(() => _saved = false);
    }
  }

  Future<void> _toggleSaved() async {
    final saved = _saved;
    if (saved == null || _saving) return;
    setState(() => _saving = true);
    try {
      saved
          ? await _savedJobs.unsave(widget.jobId)
          : await _savedJobs.save(widget.jobId);
      if (!mounted) return;
      setState(() => _saved = !saved);
      showAppSnack(context, saved ? 'Đã bỏ lưu việc làm.' : 'Đã lưu việc làm.');
    } on SaveFailure catch (e) {
      if (mounted) showAppSnack(context, e.message);
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  void initState() {
    super.initState();
    _jobRepository = widget.jobRepository ?? ApiJobRepository();
    _fetchJobDetail();
    _loadSaved();
    _loadApplied();
  }

  Future<void> _fetchJobDetail() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final job = await _jobRepository.getJobById(widget.jobId);
      if (!mounted) return;

      if (job != null) {
        setState(() {
          _job = job;
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = 'Không tìm thấy thông tin tin tuyển dụng này.';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Đã xảy ra lỗi khi tải dữ liệu. Vui lòng thử lại.';
        _isLoading = false;
      });
    }
  }

  void _handleShare() {
    if (_job == null) return;
    final shareUrl = 'https://jobplatform.vn/jobs/${_job!.id}';
    Clipboard.setData(ClipboardData(text: shareUrl));

    showAppSnack(context, 'Đã sao chép liên kết việc làm');
  }

  void _handlePrimaryAction() {
    if (_job == null) return;

    final role = AuthSession.instance.resolvedRole;
    final isAuthenticated = AuthSession.instance.isAuthenticated;

    // 1. If Recruiter: Navigate directly to candidate applications for this job (APP-01-05)
    if (role == UserRole.recruiter) {
      context.push(
        Uri(
          path: AppRoutes.recruiterCandidates,
          queryParameters: {'jobId': _job!.id},
        ).toString(),
      );
      return;
    }

    // 2. If Admin: Read-only notice on mobile (moderation is managed via Web Admin portal)
    if (role == UserRole.admin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Chức năng kiểm duyệt tin tuyển dụng thuộc cổng Quản trị Web.',
          ),
        ),
      );
      return;
    }

    // 3. Crawled external jobs are read-only summaries (no job-svc GUID).
    if (_job!.isExternalCrawledJob) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Tin tổng hợp ngoài hệ thống hiện chưa hỗ trợ nộp hồ sơ trực tiếp.',
          ),
        ),
      );
      return;
    }

    // 4. If unauthenticated: prompt login
    if (!isAuthenticated) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Yêu cầu đăng nhập'),
          content: const Text(
            'Bạn cần đăng nhập tài khoản Ứng viên để nộp hồ sơ ứng tuyển.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Để sau'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                this.context.push(
                  Uri(
                    path: AppRoutes.login,
                    queryParameters: {'from': '/jobs/${_job!.id}'},
                  ).toString(),
                );
              },
              child: const Text('Đăng nhập'),
            ),
          ],
        ),
      );
      return;
    }

    // 3. If Candidate (UserRole.user): Navigate to application flow (MOB-01-04)
    if (role == UserRole.user) {
      if (_applied) {
        context.go(AppRoutes.applications);
      } else {
        _openApply();
      }
    }
  }

  Future<void> _openApply() async {
    if (GoRouter.maybeOf(context) != null) {
      await context.push(
        '/jobs/${_job!.id}/apply',
        extra: {
          'title': _job!.title,
          'company': _job!.companyName,
          'logo': _job!.companyLogo,
        },
      );
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => ApplyJobScreen(
            jobId: _job!.id,
            jobTitle: _job!.title,
            companyName: _job!.companyName,
            companyLogo: _job!.companyLogo,
            applicationRepository: widget.applicationRepository,
          ),
        ),
      );
    }
    if (mounted) await _loadApplied();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chi tiết việc làm'),
        actions: [
          if (_canSave && _job != null && !_job!.isExternalCrawledJob)
            IconButton(
              key: const Key('job_save_toggle'),
              tooltip: _saved == true ? 'Bỏ lưu' : 'Lưu việc làm',
              onPressed: _saved == null || _saving ? null : _toggleSaved,
              icon: Icon(
                _saved == true
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
              ),
            ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: (_job != null && !_isLoading)
          ? JobDetailBottomBar(
              job: _job!,
              applied: _applied,
              onShare: _handleShare,
              onPrimaryAction: _handlePrimaryAction,
            )
          : null,
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const JobDetailShimmerLoading();
    }

    if (_errorMessage != null || _job == null) {
      return StateView(
        icon: Icons.error_outline_rounded,
        tone: AppTone.danger,
        title: _errorMessage ?? 'Không tìm thấy việc làm',
        message: 'Tin tuyển dụng có thể đã hết hạn hoặc bị gỡ.',
        action: Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: [
            OutlinedButton(
              onPressed: () => context.pop(),
              child: const Text('Quay lại danh sách'),
            ),
            FilledButton(
              onPressed: _fetchJobDetail,
              child: const Text('Thử lại'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchJobDetail,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpace.lg),
        children: [
          JobDetailHeader(job: _job!),
          const SizedBox(height: AppSpace.md),
          JobDetailContent(job: _job!),
        ],
      ),
    );
  }
}
