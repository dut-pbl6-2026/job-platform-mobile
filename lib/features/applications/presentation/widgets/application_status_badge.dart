import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_parts.dart';
import '../../domain/models/application_model.dart';

extension ApplicationStatusStyle on ApplicationStatus {
  AppTone get tone => switch (this) {
    ApplicationStatus.pending => AppTone.warning,
    ApplicationStatus.reviewed => AppTone.info,
    ApplicationStatus.shortlisted => AppTone.info,
    ApplicationStatus.accepted => AppTone.success,
    ApplicationStatus.rejected => AppTone.danger,
    ApplicationStatus.cancelled => AppTone.neutral,
  };
}

/// Status pill of a job application (MOB-01-06).
class ApplicationStatusBadge extends StatelessWidget {
  const ApplicationStatusBadge({super.key, required this.status});

  final ApplicationStatus status;

  @override
  Widget build(BuildContext context) =>
      StatusPill(status.displayName, tone: status.tone, icon: status.icon);
}
