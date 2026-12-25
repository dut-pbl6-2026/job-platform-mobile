import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/app_parts.dart';
import '../../domain/models/job_model.dart';

/// Title, company and key facts of a job posting (MOB-01-03).
class JobDetailHeader extends StatelessWidget {
  final JobModel job;

  const JobDetailHeader({super.key, required this.job});

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final salaryText = FormatUtils.formatSalaryRange(
      min: job.salaryMin,
      max: job.salaryMax,
      isNegotiable: job.isSalaryNegotiable,
      currency: job.salaryCurrency,
    );

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CompanyMark(
                name: job.companyName,
                logoUrl: job.companyLogo,
                size: 52,
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(job.title, style: text.headlineSmall),
                    const SizedBox(height: AppSpace.xs),
                    CompanyName(
                      maxLines: 2,
                      name: job.companyName,
                      verified: job.isCompanyVerified,
                      style: text.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.lg),
          const Divider(),
          const SizedBox(height: AppSpace.sm),
          InfoRow(
            icon: Icons.payments_outlined,
            label: 'Mức lương',
            value: salaryText,
          ),
          if (job.location.isNotEmpty)
            InfoRow(
              icon: Icons.location_on_outlined,
              label: 'Địa điểm',
              value: job.location,
            ),
          InfoRow(
            icon: Icons.work_outline_rounded,
            label: 'Hình thức',
            value: job.jobType.displayName,
          ),
          InfoRow(
            icon: Icons.trending_up_rounded,
            label: 'Cấp bậc',
            value: job.experienceLevel.displayName,
          ),
          InfoRow(
            icon: Icons.schedule_rounded,
            label: 'Đăng lúc',
            value: FormatUtils.timeAgo(job.postedAt),
          ),
        ],
      ),
    );
  }
}
