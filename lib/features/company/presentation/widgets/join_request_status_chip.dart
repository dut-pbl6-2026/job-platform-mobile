import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_parts.dart';
import '../../domain/models/join_request.dart';

/// Status label of a join request: waiting is amber, final states green or red.
class JoinRequestStatusChip extends StatelessWidget {
  const JoinRequestStatusChip({super.key, required this.status});

  final JoinRequestStatus status;

  @override
  Widget build(BuildContext context) => StatusPill(
    status.label,
    tone: switch (status) {
      JoinRequestStatus.pending => AppTone.warning,
      JoinRequestStatus.approved ||
      JoinRequestStatus.supportApproved => AppTone.success,
      JoinRequestStatus.rejected ||
      JoinRequestStatus.supportRejected => AppTone.danger,
      JoinRequestStatus.escalated => AppTone.info,
      JoinRequestStatus.expired || JoinRequestStatus.unknown => AppTone.neutral,
    },
  );
}

/// Formats a join-request timestamp as `dd/MM/yyyy HH:mm` (SRS 4.1).
String formatJoinRequestDate(DateTime? date) {
  if (date == null) return '—';
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(date.day)}/${two(date.month)}/${date.year} '
      '${two(date.hour)}:${two(date.minute)}';
}
