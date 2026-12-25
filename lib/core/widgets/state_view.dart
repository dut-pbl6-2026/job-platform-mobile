import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Empty and error states. Scrollable, so it also works under a `RefreshIndicator`.
class StateView extends StatelessWidget {
  const StateView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
    this.tone = AppTone.neutral,
  });

  StateView.error({
    Key? key,
    required String title,
    String? message,
    required VoidCallback onRetry,
    Key? retryKey,
  }) : this(
         key: key,
         icon: Icons.error_outline_rounded,
         title: title,
         message: message,
         tone: AppTone.danger,
         action: FilledButton(
           key: retryKey,
           onPressed: onRetry,
           child: const Text('Thử lại'),
         ),
       );

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;
  final AppTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.tone(tone);
    final content = Padding(
      padding: const EdgeInsets.all(AppSpace.xxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: colors.soft,
              shape: BoxShape.circle,
              border: Border.all(color: colors.line),
            ),
            child: Icon(icon, size: 26, color: colors.ink),
          ),
          const SizedBox(height: AppSpace.lg),
          Text(
            title,
            textAlign: TextAlign.center,
            style: context.text.titleMedium,
          ),
          if (message != null) ...[
            const SizedBox(height: AppSpace.xs),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: context.text.bodyMedium?.copyWith(
                color: context.palette.muted,
              ),
            ),
          ],
          if (action != null) ...[const SizedBox(height: AppSpace.lg), action!],
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        // Inside another scroll view the parent already scrolls.
        if (!constraints.hasBoundedHeight) return Center(child: content);
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(child: content),
          ),
        );
      },
    );
  }
}

/// Placeholder rows shown while a list loads.
class ListSkeleton extends StatefulWidget {
  const ListSkeleton({super.key, this.count = 4, this.padding});

  final int count;
  final EdgeInsetsGeometry? padding;

  @override
  State<ListSkeleton> createState() => _ListSkeletonState();
}

class _ListSkeletonState extends State<ListSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    lowerBound: 0.5,
    value: 1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final block = context.palette.rule;
    Widget bar(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: block,
        borderRadius: BorderRadius.circular(4),
      ),
    );

    return Semantics(
      label: 'Đang tải',
      child: FadeTransition(
        opacity: _controller,
        child: ListView.separated(
          shrinkWrap: true,
          padding: widget.padding ?? const EdgeInsets.all(AppSpace.lg),
          physics: const NeverScrollableScrollPhysics(),
          itemCount: widget.count,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpace.md),
          itemBuilder: (context, index) => Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FractionallySizedBox(
                    widthFactor: 0.7,
                    child: bar(double.infinity, 14),
                  ),
                  const SizedBox(height: AppSpace.md),
                  FractionallySizedBox(
                    widthFactor: 0.45,
                    child: bar(double.infinity, 12),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  bar(96, 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
