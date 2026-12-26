import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/services/file_saver.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../core/widgets/app_parts.dart';
import '../../../core/widgets/state_view.dart';
import '../data/repositories/api_application_repository.dart';
import '../domain/models/application_model.dart';
import '../domain/repositories/application_repository.dart';
import 'widgets/application_status_badge.dart';

/// Full details and tracking history of one application (APP-01-04, MOB-01-06).
class ApplicationDetailScreen extends StatefulWidget {
  final String applicationId;
  final IApplicationRepository? applicationRepository;
  final IFileSaver fileSaver;

  const ApplicationDetailScreen({
    super.key,
    required this.applicationId,
    this.applicationRepository,
    this.fileSaver = const DeviceFileSaver(),
  });

  @override
  State<ApplicationDetailScreen> createState() =>
      _ApplicationDetailScreenState();
}

class _ApplicationDetailScreenState extends State<ApplicationDetailScreen> {
  late final IApplicationRepository _repository;
  ApplicationModel? _application;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _repository = widget.applicationRepository ?? ApiApplicationRepository();
    _fetchDetail();
  }

  Future<void> _fetchDetail() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final app = await _repository.getApplicationById(widget.applicationId);
      if (mounted) {
        setState(() {
          _application = app;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e is ApplicationRepositoryException
              ? e.message
              : 'Không thể tải chi tiết đơn ứng tuyển lúc này. Vui lòng thử lại.';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _openCv(ApplicationModel app) async {
    final url = app.cvUrl.trim();
    if (ApiApplicationRepository.isGatewayCvPath(url)) {
      try {
        final bytes = await _repository.downloadCvBytes(url);
        final saved = await widget.fileSaver.save(app.cvFileName, bytes);
        if (saved && mounted) {
          showAppSnack(context, 'Đã lưu ${app.cvFileName}');
        }
      } catch (e) {
        if (!mounted) return;
        showAppSnack(
          context,
          e is ApplicationRepositoryException
              ? e.message
              : 'Không thể tải tệp CV: ${app.cvFileName}',
        );
      }
      return;
    }

    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.scheme.toLowerCase() != 'https' ||
        uri.host.isEmpty) {
      showAppSnack(context, 'Tệp đã nộp: ${app.cvFileName}');
      return;
    }
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) {
      showAppSnack(context, 'Đã sao chép liên kết tải CV: ${app.cvFileName}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = _application;
    final ready = !_isLoading && _errorMessage == null && app != null;
    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết ứng tuyển')),
      body: _isLoading
          ? const ListSkeleton(count: 3)
          : !ready
          ? StateView.error(
              title: _errorMessage ?? 'Không tìm thấy thông tin đơn ứng tuyển.',
              onRetry: _fetchDetail,
            )
          : RefreshIndicator(onRefresh: _fetchDetail, child: _content(app)),
      bottomNavigationBar: ready
          ? BottomActionBar(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.work_outline_rounded, size: 18),
                label: const Text('Xem tin tuyển dụng gốc'),
                onPressed: () => context.push('${AppRoutes.jobs}/${app.jobId}'),
              ),
            )
          : null,
    );
  }

  Widget _content(ApplicationModel app) {
    const gap = SizedBox(height: AppSpace.md);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpace.lg),
      children: [
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CompanyMark(name: app.companyName),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(app.jobTitle, style: context.text.titleMedium),
                        Text(app.companyName, style: context.text.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
              gap,
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpace.sm,
                runSpacing: AppSpace.xs,
                children: [
                  ApplicationStatusBadge(status: app.status),
                  Text(
                    'Ngày nộp: ${FormatUtils.formatDate(app.createdAt)}',
                    style: context.text.bodySmall,
                  ),
                ],
              ),
            ],
          ),
        ),
        gap,
        SectionCard(title: 'Tiến độ xét duyệt', child: _timeline(app)),
        // Recruiter notes only: AI scores are recruiter-facing and are not
        // exposed to candidates.
        if (app.recruiterNotes != null) ...[
          gap,
          SectionCard(
            title: 'Phản hồi từ Nhà tuyển dụng',
            child: Text(app.recruiterNotes!, style: context.text.bodyMedium),
          ),
        ],
        gap,
        Text('Hồ sơ CV đã nộp', style: context.text.titleLarge),
        const SizedBox(height: AppSpace.sm),
        Card(
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            key: const Key('application_detail_cv_card'),
            leading: const Icon(Icons.description_outlined),
            title: Text(
              app.cvFileName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              app.cvFileSize == null
                  ? 'Tải về tệp đã nộp'
                  : '${(app.cvFileSize! / 1024).toStringAsFixed(1)} KB · Tải về',
            ),
            trailing: const Icon(Icons.download_rounded),
            onTap: () => _openCv(app),
          ),
        ),
        if (app.coverLetter?.isNotEmpty == true) ...[
          gap,
          SectionCard(
            title: 'Thư giới thiệu của bạn',
            child: Text(app.coverLetter!, style: context.text.bodyMedium),
          ),
        ],
      ],
    );
  }

  // Account ids must never reach the screen; only real names do.
  static final _idLike = RegExp(r'^[0-9a-fA-F-]{24,}$');

  Widget _timeline(ApplicationModel app) {
    final history = app.statusHistory;
    if (history.isEmpty) {
      return Text(app.status.description, style: context.text.bodyMedium);
    }

    return Column(
      children: [
        for (final (index, item) in history.indexed)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  children: [
                    Icon(
                      item.status.icon,
                      size: 20,
                      color: context.tone(item.status.tone).ink,
                    ),
                    if (index < history.length - 1)
                      Expanded(
                        child: Container(
                          width: 2,
                          margin: const EdgeInsets.symmetric(vertical: 2),
                          color: context.palette.rule,
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: AppSpace.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.status.displayName,
                          style: context.text.titleSmall,
                        ),
                        Text(
                          [
                            FormatUtils.formatDate(item.changedAt),
                            if (item.changedBy != null &&
                                !_idLike.hasMatch(item.changedBy!))
                              item.changedBy!,
                          ].join(' · '),
                          style: context.text.bodySmall,
                        ),
                        // A cancellation is written by the system, in English:
                        // show the candidate our own explanation instead.
                        if (item.status == ApplicationStatus.cancelled)
                          Text(
                            item.status.description,
                            style: context.text.bodyMedium,
                          )
                        else if (item.note != null)
                          Text(item.note!, style: context.text.bodyMedium),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
