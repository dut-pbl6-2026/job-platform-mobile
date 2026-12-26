import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_parts.dart';

/// Keeps typed input safe on forms and multi-step flows. System back and the
/// app bar back button first go to [previousStep]; on the first step they ask
/// before discarding input that [isDirty] reports.
class FlowGuard extends StatelessWidget {
  const FlowGuard({
    super.key,
    required this.isDirty,
    required this.child,
    this.listenable,
    this.previousStep,
    this.busy = false,
  });

  final bool Function() isDirty;
  final Widget child;

  /// Text controllers and the like that change the answer of [isDirty].
  final Listenable? listenable;

  /// Set while the flow is past its first step.
  final VoidCallback? previousStep;

  /// A request is in flight: leaving now would lose its result.
  final bool busy;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: listenable ?? const _Never(),
    child: child,
    builder: (context, child) => PopScope<Object?>(
      canPop: !busy && previousStep == null && !isDirty(),
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop || busy) return;
        final back = previousStep;
        if (back != null) {
          back();
          return;
        }
        final discard = await confirmAction(
          context,
          title: 'Bỏ thay đổi?',
          message: 'Nội dung bạn đã nhập sẽ không được lưu.',
          confirmLabel: 'Bỏ thay đổi',
          cancelLabel: 'Tiếp tục nhập',
        );
        if (discard && context.mounted) Navigator.of(context).pop(result);
      },
      child: child!,
    ),
  );
}

class _Never implements Listenable {
  const _Never();

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}
}

/// Segmented progress of a short flow: where the user is, without a paragraph.
class StepProgress extends StatelessWidget {
  const StepProgress({
    super.key,
    required this.step,
    required this.total,
    required this.label,
  });

  /// Zero-based.
  final int step;
  final int total;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final caption = 'Bước ${step + 1}/$total · $label';
    return Semantics(
      label: caption,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (var i = 0; i < total; i++) ...[
                if (i > 0) const SizedBox(width: AppSpace.xs),
                Expanded(
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: i <= step ? p.accent : p.rule,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          Text(caption, style: context.text.labelSmall),
        ],
      ),
    );
  }
}
