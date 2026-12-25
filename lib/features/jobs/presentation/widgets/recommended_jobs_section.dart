import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_parts.dart';
import '../../../../core/widgets/state_view.dart';
import '../../domain/models/recommended_job_model.dart';
import 'recommended_job_card.dart';

/// Horizontal personalized recommendations section with refresh and shimmer (RECOMMEND-01, W13)
class RecommendedJobsSection extends StatefulWidget {
  final List<RecommendedJob> recommendations;
  final bool isLoading;
  final String? errorMessage;
  final Future<void> Function() onRefresh;
  final ValueChanged<RecommendedJob> onJobTap;

  const RecommendedJobsSection({
    super.key,
    required this.recommendations,
    required this.isLoading,
    this.errorMessage,
    required this.onRefresh,
    required this.onJobTap,
  });

  @override
  State<RecommendedJobsSection> createState() => _RecommendedJobsSectionState();
}

class _RecommendedJobsSectionState extends State<RecommendedJobsSection>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinController;
  bool _isManualRefreshing = false;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
  }

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
  }

  Future<void> _handleRefresh() async {
    if (_isManualRefreshing || widget.isLoading) return;
    setState(() => _isManualRefreshing = true);
    _spinController.repeat();
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) {
        _spinController.stop();
        _spinController.reset();
        setState(() => _isManualRefreshing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isLoading &&
        widget.errorMessage == null &&
        widget.recommendations.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          'Việc làm gợi ý cho bạn',
          subtitle: 'Cá nhân hóa theo hồ sơ và kỹ năng của bạn',
          trailing: IconButton(
            key: const Key('refresh_recommendations_button'),
            tooltip: 'Làm mới gợi ý',
            icon: RotationTransition(
              turns: _spinController,
              child: const Icon(Icons.refresh_rounded),
            ),
            onPressed: (_isManualRefreshing || widget.isLoading)
                ? null
                : _handleRefresh,
          ),
        ),

        // Section Content
        if (widget.isLoading)
          const RecommendedJobsShimmer()
        else if (widget.errorMessage != null)
          _buildErrorCard()
        else
          _buildRecommendationsList(),
      ],
    );
  }

  Widget _buildRecommendationsList() => SingleChildScrollView(
    key: const Key('recommended_jobs_list'),
    scrollDirection: Axis.horizontal,
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < widget.recommendations.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpace.md),
            RecommendedJobCard(
              key: Key('recommended_job_${widget.recommendations[i].job.id}'),
              recommendation: widget.recommendations[i],
              onTap: () => widget.onJobTap(widget.recommendations[i]),
            ),
          ],
        ],
      ),
    ),
  );

  Widget _buildErrorCard() => Card(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.lg,
        AppSpace.sm,
        AppSpace.sm,
        AppSpace.sm,
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: context.palette.danger.ink),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Text(widget.errorMessage!, style: context.text.bodySmall),
          ),
          TextButton(onPressed: _handleRefresh, child: const Text('Thử lại')),
        ],
      ),
    ),
  );
}

/// Loading placeholder for the recommendation row.
class RecommendedJobsShimmer extends StatelessWidget {
  const RecommendedJobsShimmer({super.key});

  @override
  Widget build(BuildContext context) =>
      const ListSkeleton(count: 1, padding: EdgeInsets.zero);
}
