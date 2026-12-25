import 'package:flutter/material.dart';

/// Semantic colours of one brightness, mirroring `job-platform-web/src/styles/tokens.css`.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.ground,
    required this.surface,
    required this.surfaceMuted,
    required this.ink,
    required this.muted,
    required this.rule,
    required this.control,
    required this.action,
    required this.onAction,
    required this.accent,
    required this.amber,
    required this.amberSoft,
    required this.onAmber,
    required this.newMark,
    required this.info,
    required this.success,
    required this.warning,
    required this.danger,
  });

  final Color ground;
  final Color surface;
  final Color surfaceMuted;
  final Color ink;
  final Color muted;
  final Color rule;

  /// Input, checkbox and select borders (3:1 on the surface).
  final Color control;

  /// Fill of the primary action; white text sits on it in both themes.
  final Color action;
  final Color onAction;

  /// Navy as text or icon; lightens in the dark theme to keep 4.5:1.
  final Color accent;

  /// "Your selection": fills and bands only, never text on the surface.
  final Color amber;
  final Color amberSoft;
  final Color onAmber;
  final Color newMark;

  final Tone info;
  final Tone success;
  final Tone warning;
  final Tone danger;

  static const light = AppPalette(
    ground: Color(0xFFF3F5F8),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF6F8FB),
    ink: Color(0xFF14202E),
    muted: Color(0xFF5A6878),
    rule: Color(0xFFDDE3EB),
    control: Color(0xFF8593A3),
    action: Color(0xFF133A6B),
    onAction: Color(0xFFFFFFFF),
    accent: Color(0xFF133A6B),
    amber: Color(0xFFF5B400),
    amberSoft: Color(0xFFFFF6D9),
    onAmber: Color(0xFF14202E),
    newMark: Color(0xFFD2232A),
    info: Tone(Color(0xFF133A6B), Color(0xFFEEF3FA), Color(0xFFCBD8EA)),
    success: Tone(Color(0xFF14532F), Color(0xFFEEF7F2), Color(0xFFBFDCCB)),
    warning: Tone(Color(0xFF5C3D00), Color(0xFFFCF6E6), Color(0xFFEAD9A6)),
    danger: Tone(Color(0xFFB42318), Color(0xFFFDF1F0), Color(0xFFF1C4C0)),
  );

  static const dark = AppPalette(
    ground: Color(0xFF0B1220),
    surface: Color(0xFF111A2A),
    surfaceMuted: Color(0xFF172236),
    ink: Color(0xFFE6EDF6),
    muted: Color(0xFFA7B4C6),
    rule: Color(0xFF253248),
    control: Color(0xFF55657C),
    action: Color(0xFF1D4B85),
    onAction: Color(0xFFFFFFFF),
    accent: Color(0xFF8FB6E8),
    amber: Color(0xFFF5B400),
    amberSoft: Color(0xFF3A2F0E),
    onAmber: Color(0xFF14202E),
    newMark: Color(0xFFFF6B6B),
    info: Tone(Color(0xFFB9D3F5), Color(0xFF16233A), Color(0xFF243A5C)),
    success: Tone(Color(0xFF8FE0B5), Color(0xFF102A20), Color(0xFF1F4A36)),
    warning: Tone(Color(0xFFF7CF6B), Color(0xFF2E2408), Color(0xFF4A3A12)),
    danger: Tone(Color(0xFFFFA8A0), Color(0xFF3A1512), Color(0xFF5B2620)),
  );

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) =>
      other is AppPalette && t >= 0.5 ? other : this;
}

/// Text, fill and outline of a status colour.
@immutable
class Tone {
  const Tone(this.ink, this.soft, this.line);

  final Color ink;
  final Color soft;
  final Color line;
}

enum AppTone { neutral, info, success, warning, danger }

extension AppPaletteContext on BuildContext {
  /// Falls back to the brightness so widgets also render under a bare `ThemeData`.
  AppPalette get palette {
    final theme = Theme.of(this);
    return theme.extension<AppPalette>() ??
        (theme.brightness == Brightness.dark
            ? AppPalette.dark
            : AppPalette.light);
  }

  TextTheme get text => Theme.of(this).textTheme;

  Tone tone(AppTone tone) {
    final p = palette;
    return switch (tone) {
      AppTone.neutral => Tone(p.muted, p.surfaceMuted, p.rule),
      AppTone.info => p.info,
      AppTone.success => p.success,
      AppTone.warning => p.warning,
      AppTone.danger => p.danger,
    };
  }
}
