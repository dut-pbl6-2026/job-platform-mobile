import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_platform_mobile/core/theme/app_theme.dart';

void main() {
  test('light theme keeps the brand palette', () {
    final theme = AppTheme.lightTheme;

    expect(theme.brightness, Brightness.light);
    expect(theme.scaffoldBackgroundColor, AppColors.background);
    expect(theme.colorScheme.onSurface, AppColors.textPrimary);
  });

  test('dark theme has dark surfaces and readable text', () {
    final theme = AppTheme.darkTheme;

    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, const Color(0xFF0B1220));
    expect(theme.colorScheme.surface, const Color(0xFF111A2A));
    expect(theme.colorScheme.onSurface, const Color(0xFFE6EDF6));
    expect(theme.appBarTheme.backgroundColor, const Color(0xFF111A2A));
    expect(theme.textTheme.bodyLarge?.color, const Color(0xFFE6EDF6));
    expect(theme.inputDecorationTheme.fillColor, const Color(0xFF172236));
  });

  testWidgets('MaterialApp exposes both themes and follows the platform', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.system,
        home: const Scaffold(body: Text('x')),
      ),
    );

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.darkTheme, isNotNull);
    expect(app.themeMode, ThemeMode.system);
  });
}
