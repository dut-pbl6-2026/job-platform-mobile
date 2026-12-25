import 'package:flutter/material.dart';

import 'app_palette.dart';

export 'app_palette.dart';

/// Light-theme constants for code that has no `BuildContext`.
/// Widgets read `context.palette` so both themes work.
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF133A6B);
  static const Color primaryLight = Color(0xFFEEF3FA);
  static const Color primaryDark = Color(0xFF0E2C52);

  static const Color secondary = Color(0xFF1F7A4D);
  static const Color secondaryLight = Color(0xFFEEF7F2);

  static const Color background = Color(0xFFF3F5F8);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF6F8FB);

  static const Color textPrimary = Color(0xFF14202E);
  static const Color textSecondary = Color(0xFF5A6878);
  static const Color textHint = Color(0xFF5A6878);

  static const Color error = Color(0xFFB42318);
  static const Color success = Color(0xFF1F7A4D);
  static const Color warning = Color(0xFF9A6700);

  static const Color border = Color(0xFFDDE3EB);
  static const Color divider = Color(0xFFE8ECF1);
}

class AppSpace {
  AppSpace._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

class AppRadius {
  AppRadius._();

  static const double control = 8;
  static const double panel = 12;
}

class AppDimensions {
  AppDimensions._();

  static const double screenPadding = 16;
  static const double searchHeight = 48;
  static const double navigationHeight = 72;
  static const double buttonHeight = 48;
}

/// Material 3 themes built from [AppPalette].
class AppTheme {
  AppTheme._();

  static const String fontFamily = 'BeVietnamPro';
  static const List<String> fontFallback = ['NotoSymbols'];

  static final ThemeData lightTheme = _build(
    AppPalette.light,
    Brightness.light,
  );
  static final ThemeData darkTheme = _build(AppPalette.dark, Brightness.dark);

  static TextStyle _style(
    double size,
    FontWeight weight,
    Color color, {
    double height = 1.4,
  }) => TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFallback,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static ThemeData _build(AppPalette p, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final controlRadius = BorderRadius.circular(AppRadius.control);
    final panelRadius = BorderRadius.circular(AppRadius.panel);

    final textTheme = TextTheme(
      displayLarge: _style(30, FontWeight.w800, p.ink, height: 1.25),
      displayMedium: _style(26, FontWeight.w700, p.ink, height: 1.25),
      displaySmall: _style(24, FontWeight.w700, p.ink, height: 1.25),
      headlineLarge: _style(22, FontWeight.w700, p.ink, height: 1.3),
      headlineMedium: _style(20, FontWeight.w700, p.ink, height: 1.3),
      headlineSmall: _style(18, FontWeight.w700, p.ink, height: 1.3),
      titleLarge: _style(17, FontWeight.w700, p.ink, height: 1.35),
      titleMedium: _style(15, FontWeight.w600, p.ink),
      titleSmall: _style(14, FontWeight.w600, p.ink),
      bodyLarge: _style(15, FontWeight.w400, p.ink, height: 1.5),
      bodyMedium: _style(14, FontWeight.w400, p.ink, height: 1.5),
      bodySmall: _style(13, FontWeight.w400, p.muted, height: 1.45),
      labelLarge: _style(14, FontWeight.w600, p.ink),
      labelMedium: _style(13, FontWeight.w600, p.ink),
      labelSmall: _style(12, FontWeight.w600, p.muted),
    );

    final scheme = ColorScheme(
      brightness: brightness,
      primary: p.accent,
      onPrimary: dark ? p.ground : p.onAction,
      primaryContainer: p.info.soft,
      onPrimaryContainer: p.info.ink,
      secondary: p.accent,
      onSecondary: dark ? p.ground : p.onAction,
      secondaryContainer: p.amberSoft,
      onSecondaryContainer: p.ink,
      tertiary: p.amber,
      onTertiary: p.onAmber,
      error: p.danger.ink,
      onError: dark ? p.ground : Colors.white,
      errorContainer: p.danger.soft,
      onErrorContainer: p.danger.ink,
      surface: p.surface,
      onSurface: p.ink,
      onSurfaceVariant: p.muted,
      surfaceContainerLowest: p.surface,
      surfaceContainerLow: p.surface,
      surfaceContainer: p.surface,
      surfaceContainerHigh: p.surfaceMuted,
      surfaceContainerHighest: p.surfaceMuted,
      outline: p.control,
      outlineVariant: p.rule,
      inverseSurface: p.ink,
      onInverseSurface: p.surface,
      inversePrimary: p.amber,
      surfaceTint: Colors.transparent,
    );

    OutlineInputBorder input(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: BorderSide(color: color, width: width),
        );

    final buttonShape = RoundedRectangleBorder(borderRadius: controlRadius);
    final buttonText = _style(15, FontWeight.w600, p.ink, height: 1.3);
    const buttonPadding = EdgeInsets.symmetric(horizontal: 20, vertical: 12);

    final filled = ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled) ? p.rule : p.action,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.disabled) ? p.muted : p.onAction,
      ),
      overlayColor: WidgetStatePropertyAll(
        Colors.white.withValues(alpha: 0.12),
      ),
      elevation: const WidgetStatePropertyAll(0),
      shape: WidgetStatePropertyAll(buttonShape),
      padding: const WidgetStatePropertyAll(buttonPadding),
      textStyle: WidgetStatePropertyAll(buttonText),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      extensions: [p],
      scaffoldBackgroundColor: p.ground,
      canvasColor: p.surface,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFallback,
      textTheme: textTheme,
      iconTheme: IconThemeData(color: p.ink, size: 22),
      appBarTheme: AppBarTheme(
        backgroundColor: p.surface,
        foregroundColor: p.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 16,
        titleTextStyle: textTheme.titleLarge,
        shape: Border(bottom: BorderSide(color: p.rule)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: filled.copyWith(
          minimumSize: const WidgetStatePropertyAll(
            Size(double.infinity, AppDimensions.buttonHeight),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: filled.copyWith(
          minimumSize: const WidgetStatePropertyAll(
            Size(64, AppDimensions.buttonHeight),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.accent,
          backgroundColor: p.surface,
          disabledForegroundColor: p.muted,
          minimumSize: const Size(64, AppDimensions.buttonHeight),
          padding: buttonPadding,
          side: BorderSide(color: p.control),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.accent,
          disabledForegroundColor: p.muted,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.action,
        foregroundColor: p.onAction,
        elevation: 2,
        highlightElevation: 2,
        shape: RoundedRectangleBorder(borderRadius: panelRadius),
        extendedTextStyle: buttonText,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? p.surfaceMuted : p.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: input(p.control),
        enabledBorder: input(p.control),
        disabledBorder: input(p.rule),
        focusedBorder: input(p.accent, 2),
        errorBorder: input(p.danger.ink),
        focusedErrorBorder: input(p.danger.ink, 2),
        hintStyle: textTheme.bodyMedium?.copyWith(color: p.muted),
        labelStyle: textTheme.bodyMedium?.copyWith(color: p.muted),
        floatingLabelStyle: textTheme.labelLarge?.copyWith(color: p.accent),
        helperStyle: textTheme.bodySmall,
        helperMaxLines: 3,
        errorStyle: textTheme.bodySmall?.copyWith(color: p.danger.ink),
        errorMaxLines: 3,
        prefixIconColor: p.muted,
        suffixIconColor: p.muted,
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: panelRadius,
          side: BorderSide(color: p.rule),
        ),
      ),
      dividerTheme: DividerThemeData(color: p.rule, thickness: 1, space: 1),
      listTileTheme: ListTileThemeData(
        iconColor: p.muted,
        titleTextStyle: textTheme.titleMedium,
        subtitleTextStyle: textTheme.bodySmall,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        minVerticalPadding: 10,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surface,
        selectedColor: p.amberSoft,
        disabledColor: p.surfaceMuted,
        checkmarkColor: p.ink,
        deleteIconColor: p.muted,
        labelStyle: textTheme.bodySmall?.copyWith(
          color: p.ink,
          fontWeight: FontWeight.w500,
        ),
        secondaryLabelStyle: textTheme.labelMedium,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        side: WidgetStateBorderSide.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.selected) ? p.amber : p.rule,
          ),
        ),
        shape: buttonShape,
        showCheckmark: false,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: p.surface,
          foregroundColor: p.ink,
          selectedBackgroundColor: p.amberSoft,
          selectedForegroundColor: p.ink,
          side: BorderSide(color: p.control),
          shape: buttonShape,
          textStyle: textTheme.labelMedium,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        side: BorderSide(color: p.control, width: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        indicatorColor: p.amberSoft,
        elevation: 0,
        height: AppDimensions.navigationHeight,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => textTheme.labelSmall?.copyWith(
            color: states.contains(WidgetState.selected) ? p.ink : p.muted,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected) ? p.ink : p.muted,
          ),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: p.ink,
        unselectedLabelColor: p.muted,
        labelStyle: textTheme.labelLarge,
        unselectedLabelStyle: textTheme.labelLarge,
        indicatorColor: p.amber,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: p.rule,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: panelRadius),
        titleTextStyle: textTheme.headlineSmall,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: p.muted),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        modalBackgroundColor: p.surface,
        dragHandleColor: p.control,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.surface,
        textStyle: textTheme.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: controlRadius,
          side: BorderSide(color: p.rule),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.ink,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: p.surface),
        actionTextColor: dark ? p.action : p.amber,
        shape: RoundedRectangleBorder(borderRadius: controlRadius),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.accent,
        linearTrackColor: p.rule,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: p.ink, borderRadius: controlRadius),
        textStyle: textTheme.bodySmall?.copyWith(color: p.surface),
      ),
    );
  }
}
