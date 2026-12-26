import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Small status label. Colour never carries the meaning alone: the text does.
class StatusPill extends StatelessWidget {
  const StatusPill(
    this.label, {
    super.key,
    this.tone = AppTone.neutral,
    this.icon,
  });

  final String label;
  final AppTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.tone(tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: colors.soft,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: colors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: colors.ink),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              style: context.text.labelSmall?.copyWith(color: colors.ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// Heading above a group, with an optional action on the right.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpace.sm),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(title, style: context.text.titleLarge),
              ),
              if (subtitle != null)
                Text(subtitle!, style: context.text.bodySmall),
            ],
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// A titled card: the unit of detail and form screens.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    this.title,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.lg),
  });

  final String? title;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(title!, style: context.text.titleLarge),
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: AppSpace.md),
          ],
          child,
        ],
      ),
    ),
  );
}

/// Icon, optional label and value on one line that wraps.
class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.icon,
    this.label,
    required this.value,
  });

  final IconData icon;
  final String? label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 18, color: context.palette.muted),
        ),
        const SizedBox(width: AppSpace.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (label != null) Text(label!, style: context.text.bodySmall),
              Text(value, style: context.text.bodyMedium),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Square initial or logo of a company.
class CompanyMark extends StatelessWidget {
  const CompanyMark({
    super.key,
    required this.name,
    this.logoUrl,
    this.size = 44,
  });

  final String name;
  final String? logoUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final initial = name.trim().isEmpty
        ? null
        : name.trim().characters.first.toUpperCase();
    final fallback = Center(
      child: initial == null
          ? Icon(Icons.apartment_rounded, size: size * 0.5, color: p.accent)
          : Text(
              initial,
              textScaler: TextScaler.noScaling,
              style: context.text.titleLarge?.copyWith(
                fontSize: size * 0.4,
                color: p.accent,
              ),
            ),
    );
    final url = logoUrl?.trim() ?? '';

    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: p.info.soft,
          borderRadius: BorderRadius.circular(AppRadius.control),
          border: Border.all(color: p.info.line),
        ),
        child: url.startsWith('http')
            ? Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              )
            : fallback,
      ),
    );
  }
}

/// One-line company name with the verified mark when the backend confirms it.
class CompanyName extends StatelessWidget {
  const CompanyName({
    super.key,
    required this.name,
    this.verified = false,
    this.style,
    this.maxLines = 1,
  });

  final String name;
  final bool verified;
  final TextStyle? style;
  final int maxLines;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Flexible(
        child: Text(
          name,
          maxLines: maxLines,
          overflow: TextOverflow.ellipsis,
          style: style ?? context.text.bodySmall,
        ),
      ),
      if (verified) ...[
        const SizedBox(width: 4),
        Icon(
          Icons.verified_rounded,
          size: 14,
          color: context.palette.accent,
          semanticLabel: 'Công ty đã xác minh',
        ),
      ],
    ],
  );
}

/// Muted icon and text used in metadata lines.
class MetaText extends StatelessWidget {
  const MetaText(this.icon, this.text, {super.key});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 15, color: context.palette.muted),
      const SizedBox(width: 4),
      Flexible(child: Text(text, style: context.text.bodySmall)),
    ],
  );
}

/// Actions pinned under a scrolling page.
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.palette.surface,
      border: Border(top: BorderSide(color: context.palette.rule)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.lg,
          AppSpace.md,
          AppSpace.lg,
          AppSpace.md,
        ),
        child: child,
      ),
    ),
  );
}

/// A failure shown in place, above the form or list it concerns.
class ErrorNote extends StatelessWidget {
  const ErrorNote(this.message, {super.key, this.action});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.palette.danger;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpace.md),
        decoration: BoxDecoration(
          color: colors.soft,
          borderRadius: BorderRadius.circular(AppRadius.control),
          border: Border.all(color: colors.line),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline_rounded, size: 20, color: colors.ink),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: Text(
                message,
                style: context.text.bodyMedium?.copyWith(color: colors.ink),
              ),
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}

/// Lifts a bottom bar above the on-screen keyboard.
class KeyboardSafe extends StatelessWidget {
  const KeyboardSafe({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: child,
  );
}

/// Inline button spinner that keeps the button's size.
class ButtonSpinner extends StatelessWidget {
  const ButtonSpinner({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 18,
    height: 18,
    child: CircularProgressIndicator(
      strokeWidth: 2,
      color: context.palette.muted,
    ),
  );
}

void showAppSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// The one confirmation before a destructive or irreversible action.
/// [extra] holds an optional input such as a reason.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Hủy',
  Key? confirmKey,
  Widget? extra,
  bool destructive = true,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final p = dialogContext.palette;
      return AlertDialog(
        title: Text(title),
        scrollable: true,
        content: extra == null
            ? Text(message)
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(message),
                  const SizedBox(height: AppSpace.lg),
                  extra,
                ],
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(cancelLabel),
          ),
          FilledButton(
            key: confirmKey,
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: p.danger.ink,
                    foregroundColor: Theme.of(
                      dialogContext,
                    ).colorScheme.onError,
                  )
                : null,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
  return result ?? false;
}
