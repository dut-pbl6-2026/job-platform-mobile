import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_content.dart';
import '../../../../core/widgets/app_parts.dart';
import '../../../../core/widgets/vialo_brand.dart';

/// Shared canvas of the sign-in family. [bottom] stays above the keyboard so the
/// primary action of a long form is always in view.
class AuthLayout extends StatelessWidget {
  const AuthLayout({super.key, required this.child, this.bottom});

  final Widget child;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.palette.surface,
    body: SafeArea(
      child: SingleChildScrollView(
        child: AppContent(
          child: Padding(
            padding: const EdgeInsets.only(top: 24, bottom: 24),
            child: child,
          ),
        ),
      ),
    ),
    bottomNavigationBar: bottom == null
        ? null
        : KeyboardSafe(child: BottomActionBar(child: bottom!)),
  );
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
