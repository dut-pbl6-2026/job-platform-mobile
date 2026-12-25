import 'package:flutter/material.dart';

import '../../../../core/session/auth_session.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_parts.dart';
import '../../../auth/domain/models/user_model.dart';
import '../../domain/models/job_model.dart';

/// Role-aware primary action of the job detail screen (MOB-01-03).
class JobDetailBottomBar extends StatelessWidget {
  final JobModel job;
  final VoidCallback onShare;
  final VoidCallback onPrimaryAction;

  const JobDetailBottomBar({
    super.key,
    required this.job,
    required this.onShare,
    required this.onPrimaryAction,
  });

  @override
  Widget build(BuildContext context) {
    final role = AuthSession.instance.resolvedRole;
    final isRecruiter = role == UserRole.recruiter;
    final isAdmin = role == UserRole.admin;
    final isExternalDisabled =
        !isRecruiter && !isAdmin && job.isExternalCrawledJob;

    final (icon, label) = switch (null) {
      _ when isRecruiter => (
        Icons.people_outline_rounded,
        'Xem ứng viên (${job.applicationCount})',
      ),
      _ when isAdmin => (Icons.admin_panel_settings_outlined, 'Kiểm duyệt tin'),
      _ when isExternalDisabled => (
        Icons.public_rounded,
        'Tin tổng hợp ngoài hệ thống',
      ),
      _ => (Icons.send_rounded, 'Ứng tuyển ngay'),
    };

    return BottomActionBar(
      child: Row(
        children: [
          IconButton.outlined(
            tooltip: 'Chia sẻ',
            onPressed: onShare,
            icon: const Icon(Icons.share_outlined),
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: isExternalDisabled ? null : onPrimaryAction,
              icon: Icon(icon, size: 18),
              label: Text(label, textAlign: TextAlign.center),
            ),
          ),
        ],
      ),
    );
  }
}
