import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_parts.dart';
import '../../domain/models/job_model.dart';

/// Description, requirements, skills, benefits and company of a job (MOB-01-03).
class JobDetailContent extends StatelessWidget {
  final JobModel job;

  const JobDetailContent({super.key, required this.job});

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    Widget prose(String title, String content) => SectionCard(
      title: title,
      child: Text(content, style: text.bodyLarge),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        prose('Mô tả công việc', job.description),
        const SizedBox(height: AppSpace.md),
        prose('Yêu cầu ứng viên', job.requirements),
        if (job.skills.isNotEmpty) ...[
          const SizedBox(height: AppSpace.md),
          SectionCard(
            title: 'Kỹ năng chuyên môn',
            child: Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.sm,
              children: [for (final skill in job.skills) StatusPill(skill)],
            ),
          ),
        ],
        if (job.benefits.isNotEmpty) ...[
          const SizedBox(height: AppSpace.md),
          prose('Quyền lợi & Phúc lợi', job.benefits),
        ],
        const SizedBox(height: AppSpace.md),
        SectionCard(
          title: 'Về công ty tuyển dụng',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(job.companyName, style: text.titleMedium),
              const SizedBox(height: AppSpace.xs),
              InfoRow(
                icon: Icons.category_outlined,
                label: 'Lĩnh vực',
                value: job.category,
              ),
              const Divider(height: AppSpace.xl),
              Wrap(
                spacing: AppSpace.lg,
                runSpacing: AppSpace.xs,
                children: [
                  MetaText(
                    Icons.visibility_outlined,
                    '${job.viewCount} lượt xem',
                  ),
                  MetaText(
                    Icons.people_outline_rounded,
                    '${job.applicationCount} hồ sơ đã nộp',
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
