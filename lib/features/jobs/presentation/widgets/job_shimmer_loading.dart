import 'package:flutter/material.dart';

import '../../../../core/widgets/state_view.dart';

/// Loading placeholder for job lists.
class JobShimmerLoading extends StatelessWidget {
  final int itemCount;
  final EdgeInsetsGeometry? padding;

  const JobShimmerLoading({super.key, this.itemCount = 4, this.padding});

  @override
  Widget build(BuildContext context) =>
      ListSkeleton(count: itemCount, padding: padding);
}
