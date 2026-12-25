import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/app_parts.dart';
import '../../domain/models/job_model.dart';

/// Job posting summary used by every job list (MOB-01-02).
class JobCard extends StatelessWidget {
  final JobModel job;
  final VoidCallback? onTap;

  const JobCard({super.key, required this.job, this.onTap});

  static const _maxSkills = 3;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = context.text;
    final salaryText = FormatUtils.formatSalaryRange(
      min: job.salaryMin,
      max: job.salaryMax,
      isNegotiable: job.isSalaryNegotiable,
      currency: job.salaryCurrency,
    );
    final hiddenSkills = job.skills.length - _maxSkills;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CompanyMark(name: job.companyName, logoUrl: job.companyLogo),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          job.title,
                          style: text.titleMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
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
                  MetaText(Icons.work_outline_rounded, job.jobType.displayName),
                  MetaText(
                    Icons.trending_up_rounded,
                    job.experienceLevel.displayName,
                  ),
                ],
              ),
              if (job.skills.isNotEmpty) ...[
                const SizedBox(height: AppSpace.md),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final skill in job.skills.take(_maxSkills))
                      StatusPill(skill),
                    if (hiddenSkills > 0) StatusPill('+$hiddenSkills'),
                  ],
                ),
              ],
              const SizedBox(height: AppSpace.md),
              const Divider(),
              const SizedBox(height: AppSpace.sm),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: AppSpace.md,
                runSpacing: AppSpace.xs,
                children: [
                  Text(
                    FormatUtils.timeAgo(job.postedAt),
                    style: text.bodySmall,
                  ),
                  if (job.applicationCount > 0)
                    Text(
                      '${job.applicationCount} người đã ứng tuyển',
                      style: text.bodySmall,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
