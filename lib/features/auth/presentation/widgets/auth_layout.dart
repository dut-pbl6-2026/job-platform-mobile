import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/password_validator.dart';
import '../../../../core/widgets/app_content.dart';
import '../../../../core/widgets/app_parts.dart';
import '../../../../core/widgets/vialo_brand.dart';

/// Shared canvas of the whole sign-in family: white page, label-above fields and
/// one primary action in [bottom], which stays above the keyboard.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.child,
    this.bottom,
    this.title,
    this.progress,
    this.centered = false,
  });

  final Widget child;
  final Widget? bottom;

  /// Shows an app bar with a back button. Login has none.
  final String? title;

  /// Centres short status content in the space above the action.
  final bool centered;

  /// Step indicator under the app bar.
  final Widget? progress;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    // Reset and verify links open these screens with nothing to go back to.
    final orphan = !Navigator.of(context).canPop();
    final router = GoRouter.maybeOf(context);
    return Scaffold(
      backgroundColor: context.palette.surface,
      appBar: title == null
          ? null
          : AppBar(
              title: Text(title),
              shape: const Border(),
              leading: orphan && router != null
                  ? IconButton(
                      tooltip: 'Về đăng nhập',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => router.go(AppRoutes.login),
                    )
                  : null,
            ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: AppContent(
              child: Padding(
                padding: EdgeInsets.only(
                  top: title == null ? AppSpace.lg : AppSpace.xs,
                  bottom: AppSpace.md,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: centered
                        ? math.max(
                            0,
                            constraints.maxHeight - AppSpace.lg - AppSpace.md,
                          )
                        : 0,
                  ),
                  child: Column(
                    mainAxisAlignment: centered
                        ? MainAxisAlignment.center
                        : MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (progress != null) ...[
                        progress!,
                        const SizedBox(height: AppSpace.lg),
                      ],
                      child,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: bottom == null
          ? null
          : KeyboardSafe(child: BottomActionBar(child: bottom!)),
    );
  }
}

/// Whether the on-screen keyboard is up, so secondary content can step aside.
/// Call it above the [Scaffold], which consumes the inset for its body.
bool keyboardOpen(BuildContext context) =>
    MediaQuery.viewInsetsOf(context).bottom > 0;

/// Calm status mark in a soft circle.
class AuthStatusIcon extends StatelessWidget {
  const AuthStatusIcon(this.icon, this.tone, {super.key});

  final IconData icon;
  final AppTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.tone(tone);
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(color: colors.soft, shape: BoxShape.circle),
      child: Icon(icon, size: 34, color: colors.ink),
    );
  }
}

class AuthBrand extends StatelessWidget {
  const AuthBrand({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: VialoLogo(height: 40));
}

class AuthField extends StatelessWidget {
  const AuthField({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // The label names the field for screen readers and for `getByLabel`
      // style finders. It is excluded here so it is announced once, by the
      // field's own semantics node, and not as a separate sibling.
      ExcludeSemantics(child: Text(label, style: context.text.titleSmall)),
      const SizedBox(height: 6),
      Semantics(label: label, textField: true, child: child),
    ],
  );
}

/// Labelled password input with its own show/hide toggle.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.label,
    required this.controller,
    this.fieldKey,
    this.hint,
    this.enabled = true,
    this.validator,
    this.autofillHints = const [AutofillHints.newPassword],
    this.textInputAction = TextInputAction.done,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final Key? fieldKey;
  final String? hint;
  final bool enabled;
  final FormFieldValidator<String>? validator;
  final Iterable<String> autofillHints;
  final TextInputAction textInputAction;
  final VoidCallback? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) => AuthField(
    label: widget.label,
    child: TextFormField(
      key: widget.fieldKey,
      controller: widget.controller,
      enabled: widget.enabled,
      validator: widget.validator,
      obscureText: !_visible,
      autofillHints: widget.autofillHints,
      textInputAction: widget.textInputAction,
      onFieldSubmitted: (_) => widget.onSubmitted?.call(),
      decoration: InputDecoration(
        hintText: widget.hint,
        suffixIcon: IconButton(
          tooltip: _visible ? 'Ẩn mật khẩu' : 'Hiện mật khẩu',
          onPressed: () => setState(() => _visible = !_visible),
          icon: Icon(
            _visible
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            size: 20,
          ),
        ),
      ),
    ),
  );
}

/// The password rule of SRS AUTH-01-01 as one line that turns green.
class PasswordRule extends StatelessWidget {
  const PasswordRule(this.controller, {super.key});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: controller,
    builder: (context, value, _) {
      final ok = isPasswordStrong(value.text);
      final color = ok ? context.palette.success.ink : context.palette.muted;
      return Padding(
        padding: const EdgeInsets.only(top: AppSpace.sm),
        child: Semantics(
          value: ok ? 'Đạt' : 'Chưa đạt',
          child: Row(
            children: [
              Icon(
                ok ? Icons.check_circle_rounded : Icons.circle_outlined,
                size: 16,
                color: color,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Từ 8 ký tự, có chữ hoa và chữ số',
                  style: context.text.bodySmall?.copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
