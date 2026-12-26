import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/error_mapper.dart';
import '../../../core/services/file_saver.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../core/widgets/app_parts.dart';
import '../../../core/widgets/state_view.dart';
import '../../collaboration/presentation/collaboration_labels.dart';
import '../data/repositories/api_recruiter_repository.dart';
import '../domain/models/recruiter_models.dart';
import '../domain/repositories/recruiter_repository.dart';
import 'candidate_detail_screen.dart';

/// Applications a recruiter reviews, for one job or all of them.
class CandidateApplicationsScreen extends StatefulWidget {
  final IRecruiterRepository? repository;
  final String? jobId;
  final bool? isMock;
  final IFileSaver fileSaver;

  const CandidateApplicationsScreen({
    super.key,
    this.repository,
    this.jobId,
    this.isMock,
    this.fileSaver = const DeviceFileSaver(),
  });

  @override
  State<CandidateApplicationsScreen> createState() =>
      _CandidateApplicationsScreenState();
}

class _CandidateApplicationsScreenState
    extends State<CandidateApplicationsScreen> {
  late final IRecruiterRepository _repository;
  List<CandidateApplication> _candidates = [];
  bool _isLoading = true;
  String? _errorMessage;
  bool _isMockMode = false;
  String? _filter;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ApiRecruiterRepository();
    _fetchCandidates();
  }

  Future<void> _fetchCandidates() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final items = await _repository.getCandidateApplications(
        jobId: widget.jobId,
      );
      if (mounted) {
        setState(() {
          _candidates = items;
          _isLoading = false;
          _isMockMode = widget.isMock ?? _repository.isMock;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = failureMessage(
            e,
            fallback: 'Không tải được danh sách ứng viên. Vui lòng thử lại.',
          );
          _isMockMode = widget.isMock ?? _repository.isMock;
        });
      }
    }
  }

  void _open(CandidateApplication candidate) {
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        builder: (_) => CandidateDetailScreen(
          candidate: candidate,
          repository: _repository,
          fileSaver: widget.fileSaver,
          onStatusChanged: (status) {
            final index = _candidates.indexWhere((c) => c.id == candidate.id);
            if (index < 0 || !mounted) return;
            setState(
              () => _candidates[index] = _candidates[index].copyWith(
                status: status,
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Hồ sơ ứng viên'),
      actions: [
        if (widget.jobId != null)
          IconButton(
            icon: const Icon(Icons.account_tree_outlined),
            tooltip: 'Quy trình tuyển dụng',
            onPressed: () =>
                context.push('/recruiter/jobs/${widget.jobId}/stages'),
          ),
      ],
    ),
    body: _body(),
  );

  Widget _body() {
    if (_isLoading) return const ListSkeleton();
    if (_errorMessage != null) {
      return StateView.error(title: _errorMessage!, onRetry: _fetchCandidates);
    }
    final titles = {
      for (final c in _candidates)
        if (c.title.trim().isNotEmpty) c.title.trim(),
    };
    final visible = [
      for (final c in _candidates)
        if (_filter == null || c.status == _filter) c,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_candidates.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
            child: Row(
              children: [
                for (final status in <String?>[
                  null,
                  ...{for (final c in _candidates) c.status},
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpace.sm),
                    child: ChoiceChip(
                      label: Text(status ?? 'Tất cả'),
                      selected: _filter == status,
                      onSelected: (_) => setState(() => _filter = status),
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _fetchCandidates,
            child: _candidates.isEmpty
                ? const StateView(
                    icon: Icons.group_outlined,
                    title: 'Chưa có hồ sơ ứng tuyển',
                    message:
                        'Hồ sơ của ứng viên sẽ hiện ở đây khi họ ứng tuyển.',
                  )
                : ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppSpace.lg),
                    children: [
                      if (_isMockMode) ...[
                        const StatusPill(
                          'Dữ liệu mẫu (Mock Flag)',
                          tone: AppTone.info,
                        ),
                        const SizedBox(height: AppSpace.sm),
                      ],
                      Text(
                        '${titles.length == 1 ? titles.first : 'Tất cả vị trí'} · ${_candidates.length} hồ sơ',
                        style: context.text.bodySmall,
                      ),
                      const SizedBox(height: AppSpace.sm),
                      for (final candidate in visible) ...[
                        _card(candidate),
                        const SizedBox(height: AppSpace.md),
                      ],
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _card(CandidateApplication candidate) => SectionCard(
    padding: EdgeInsets.zero,
    child: InkWell(
      key: Key('candidate_card_${candidate.id}'),
      onTap: () => _open(candidate),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Row(
          children: [
            _score(candidate),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(candidate.name, style: context.text.titleMedium),
                  Text(
                    [
                      candidate.title,
                      if (candidate.experience.isNotEmpty) candidate.experience,
                    ].join(' · '),
                    style: context.text.bodySmall,
                  ),
                  const SizedBox(height: AppSpace.sm),
                  Wrap(
                    spacing: AppSpace.sm,
                    runSpacing: AppSpace.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      StatusPill(
                        candidate.status,
                        tone: applicationStatusTone(candidate.status),
                      ),
                      if (candidate.appliedDate.isNotEmpty)
                        MetaText(
                          Icons.schedule_rounded,
                          FormatUtils.formatIsoText(candidate.appliedDate),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: context.palette.muted),
          ],
        ),
      ),
    ),
  );

  Widget _score(CandidateApplication candidate) {
    final pending = candidate.isScorePending;
    final colors = context.tone(AppTone.info);
    return Semantics(
      label: pending
          ? 'Đang chấm điểm AI...'
          : 'Điểm phù hợp AI: ${candidate.matchScore}%',
      excludeSemantics: true,
      child: Container(
        width: 56,
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
        decoration: BoxDecoration(
          color: colors.soft,
          borderRadius: BorderRadius.circular(AppRadius.control),
          border: Border.all(color: colors.line),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (pending)
              Icon(Icons.hourglass_top_rounded, size: 20, color: colors.ink)
            else
              Text(
                '${candidate.matchScore}%',
                style: context.text.titleMedium?.copyWith(color: colors.ink),
              ),
            Text(
              pending ? 'Đang chấm' : 'Phù hợp',
              textAlign: TextAlign.center,
              style: context.text.labelSmall?.copyWith(color: colors.ink),
            ),
          ],
        ),
      ),
    );
  }
}
