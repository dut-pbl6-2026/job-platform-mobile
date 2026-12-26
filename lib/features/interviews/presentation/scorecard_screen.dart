import 'package:flutter/material.dart';

import '../../../core/error/save_failure.dart';
import '../../../core/session/auth_session.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_parts.dart';
import '../../../core/widgets/flow_parts.dart';
import '../../../core/widgets/state_view.dart';
import '../domain/models/interview_model.dart';
import '../domain/repositories/interview_repository.dart';
import 'interview_labels.dart';

const _defaultCompetencies = [
  'Chuyên môn',
  'Giải quyết vấn đề',
  'Giao tiếp',
  'Phù hợp đội ngũ',
];

/// The caller's scorecard for one interview, with the other reviewers' below.
/// Recruiters only (INTV-04).
class ScorecardScreen extends StatefulWidget {
  const ScorecardScreen({
    super.key,
    required this.interviewId,
    required this.repository,
    this.viewerId,
  });

  final String interviewId;
  final IInterviewRepository repository;
  final String? viewerId;

  @override
  State<ScorecardScreen> createState() => _ScorecardScreenState();
}

class _ScorecardScreenState extends State<ScorecardScreen> {
  final _notes = TextEditingController();
  final Map<String, int> _scores = {};
  List<InterviewFeedback> _others = const [];
  String _recommendation = '';
  bool _loading = true;
  bool _saving = false;
  String? _loadError;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final all = await widget.repository.getFeedback(widget.interviewId);
      final viewer = widget.viewerId ?? AuthSession.instance.currentUser?.id;
      InterviewFeedback? mine;
      for (final item in all) {
        if (item.authorId == viewer) mine = item;
      }
      if (!mounted) return;
      setState(() {
        _others = [
          for (final item in all)
            if (item != mine) item,
        ];
        _scores
          ..clear()
          ..addAll({for (final name in _defaultCompetencies) name: 0});
        if (mine != null) {
          _scores
            ..clear()
            ..addAll({for (final c in mine.competencies) c.name: c.score});
          _notes.text = mine.notes ?? '';
          _recommendation = mine.recommendation;
        }
        _loading = false;
      });
    } on SaveFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _save() async {
    final competencies = [
      for (final entry in _scores.entries)
        if (entry.value > 0) CompetencyScore(entry.key, entry.value),
    ];
    if (competencies.isEmpty || _recommendation.isEmpty) {
      setState(
        () => _error = 'Hãy chấm ít nhất một tiêu chí và chọn kết luận.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.repository.saveFeedback(
        widget.interviewId,
        competencies: competencies,
        recommendation: _recommendation,
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      );
      if (!mounted) return;
      showAppSnack(context, 'Đã lưu phiếu đánh giá.');
      Navigator.of(context).pop();
    } on SaveFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.message;
      });
    }
  }

  bool _touched = false;

  @override
  Widget build(BuildContext context) => FlowGuard(
    isDirty: () => _touched,
    busy: _saving,
    child: _buildPage(context),
  );

  Widget _buildPage(BuildContext context) {
    final ready = !_loading && _loadError == null;
    return Scaffold(
      appBar: AppBar(title: const Text('Phiếu đánh giá')),
      body: _loading
          ? const ListSkeleton(count: 3)
          : _loadError != null
          ? StateView.error(title: _loadError!, onRetry: _load)
          : _form(),
      bottomNavigationBar: ready
          ? KeyboardSafe(
              child: BottomActionBar(
                child: ElevatedButton(
                  key: const Key('scorecard_save'),
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const ButtonSpinner()
                      : const Text('Lưu đánh giá'),
                ),
              ),
            )
          : null,
    );
  }

  Widget _form() {
    const gap = SizedBox(height: AppSpace.md);
    return ListView(
      padding: const EdgeInsets.all(AppSpace.lg),
      children: [
        if (_error != null) ...[ErrorNote(_error!), gap],
        Text(
          'Ứng viên không xem được phiếu này.',
          style: context.text.bodySmall,
        ),
        gap,
        SectionCard(
          title: 'Kết luận',
          child: Wrap(
            spacing: AppSpace.sm,
            children: [
              for (final option in recommendationLabels.entries)
                ChoiceChip(
                  label: Text(option.value),
                  selected: _recommendation == option.key,
                  onSelected: (_) => setState(() {
                    _recommendation = option.key;
                    _touched = true;
                  }),
                ),
            ],
          ),
        ),
        gap,
        SectionCard(
          title: 'Tiêu chí (thang 1 đến 5)',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final name in _scores.keys.toList()) ...[
                Text(name, style: context.text.titleSmall),
                Wrap(
                  spacing: AppSpace.sm,
                  children: [
                    for (var score = 1; score <= 5; score++)
                      ChoiceChip(
                        label: Text('$score'),
                        showCheckmark: false,
                        selected: _scores[name] == score,
                        onSelected: (selected) => setState(() {
                          _scores[name] = selected ? score : 0;
                          _touched = true;
                        }),
                      ),
                  ],
                ),
                gap,
              ],
            ],
          ),
        ),
        gap,
        TextField(
          controller: _notes,
          onChanged: (_) {
            if (!_touched) setState(() => _touched = true);
          },
          minLines: 3,
          maxLines: 8,
          maxLength: 4000,
          decoration: const InputDecoration(
            labelText: 'Nhận xét',
            alignLabelWithHint: true,
          ),
        ),
        for (final other in _others) ...[
          gap,
          SectionCard(
            title: other.authorName ?? 'Người phỏng vấn khác',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  recommendationLabels[other.recommendation] ?? 'Chưa kết luận',
                  style: context.text.titleSmall,
                ),
                for (final c in other.competencies)
                  Text(
                    '${c.name}: ${c.score}/5',
                    style: context.text.bodyMedium,
                  ),
                if (other.notes != null) ...[
                  const SizedBox(height: AppSpace.sm),
                  Text(other.notes!, style: context.text.bodyMedium),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
