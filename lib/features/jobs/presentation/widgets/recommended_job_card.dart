import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/app_parts.dart';
import '../../../../core/widgets/pressable_card.dart';
import '../../domain/models/recommended_job_model.dart';

/// Recommended job card with the recommendation strategy label and rationale (RECOMMEND-01, W13).
/// The backend sends no match score, so none is shown.
class RecommendedJobCard extends StatelessWidget {
  final RecommendedJob recommendation;
  final VoidCallback onTap;

  const RecommendedJobCard({
    super.key,
    required this.recommendation,
    required this.onTap,
  });

  IconData _getReasonIcon(String? matchType) {
    switch (matchType?.toLowerCase()) {
      case 'skills':
        return Icons.auto_awesome_rounded;
      case 'trending':
        return Icons.local_fire_department_rounded;
      case 'search_history':
      case 'history':
        return Icons.history_rounded;
      case 'location':
        return Icons.place_rounded;
      case 'saved_jobs':
        return Icons.bookmark_added_rounded;
      case 'collaborative':
        return Icons.people_alt_rounded;
      case 'content':
        return Icons.category_rounded;
      case 'popular':
        return Icons.local_fire_department_rounded;
      default:
        return Icons.auto_awesome_rounded;
    }
  }

  String _getReasonTag(String? matchType) {
    switch (matchType?.toLowerCase()) {
      case 'skills':
        return 'Kỹ năng tương thích';
      case 'trending':
        return 'Xu hướng tuần';
      case 'search_history':
      case 'history':
        return 'Tìm kiếm gần đây';
      case 'location':
        return 'Gần bạn';
      case 'saved_jobs':
        return 'Tương tự đã lưu';
      case 'collaborative':
        return 'Người dùng tương tự';
      case 'content':
        return 'Theo lĩnh vực bạn quan tâm';
      case 'popular':
        return 'Đang được quan tâm';
      default:
        return 'Gợi ý cho bạn';
    }
  }

  @override
  Widget build(BuildContext context) {
    final job = recommendation.job;
    final p = context.palette;
    final text = context.text;
    final salaryText = FormatUtils.formatSalaryRange(
      min: job.salaryMin,
      max: job.salaryMax,
      isNegotiable: job.isSalaryNegotiable,
      currency: job.salaryCurrency,
    );

    return PressableCard(
      onTap: onTap,
      child: SizedBox(
        width: 288,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusPill(
                  _getReasonTag(recommendation.matchType),
                  tone: AppTone.info,
                  icon: _getReasonIcon(recommendation.matchType),
                ),
                const SizedBox(height: AppSpace.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CompanyMark(
                      name: job.companyName,
                      logoUrl: job.companyLogo,
                      size: 40,
                    ),
                    const SizedBox(width: AppSpace.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            job.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          CompanyName(
                            name: job.companyName,
                            verified: job.isCompanyVerified,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.md),
                Text(
                  salaryText,
                  style: text.titleSmall?.copyWith(color: p.accent),
                ),
                const SizedBox(height: AppSpace.xs),
                Wrap(
                  spacing: AppSpace.md,
                  runSpacing: AppSpace.xs,
                  children: [
                    if (job.location.isNotEmpty)
                      MetaText(Icons.location_on_outlined, job.location),
                    MetaText(
                      Icons.work_outline_rounded,
                      job.jobType.displayName,
                    ),
                  ],
                ),
                if (recommendation.reason.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.md),
                  Text(
                    recommendation.reason,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
