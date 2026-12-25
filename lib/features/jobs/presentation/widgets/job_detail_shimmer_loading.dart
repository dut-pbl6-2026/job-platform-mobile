import 'package:flutter/material.dart';

import '../../../../core/widgets/state_view.dart';

/// Loading placeholder for the job detail screen.
class JobDetailShimmerLoading extends StatelessWidget {
  const JobDetailShimmerLoading({super.key});

  @override
  Widget build(BuildContext context) => const ListSkeleton(count: 3);
}
