import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_platform_mobile/core/theme/app_theme.dart';
import 'package:job_platform_mobile/core/theme/theme_controller.dart';
import 'package:job_platform_mobile/features/settings/presentation/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ThemeController.instance.mode.value = ThemeMode.system;
  });

  testWidgets('selecting dark applies and persists the mode', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const SettingsScreen()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tối'));
    await tester.pumpAndSettle();

    expect(ThemeController.instance.mode.value, ThemeMode.dark);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(ThemeController.storageKey), 'dark');
  });

  testWidgets('load restores the saved mode', (tester) async {
    SharedPreferences.setMockInitialValues({
      ThemeController.storageKey: 'light',
    });

    await ThemeController.instance.load();

    expect(ThemeController.instance.mode.value, ThemeMode.light);
  });

  testWidgets('the system option is the default', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const SettingsScreen()),
    );
    await tester.pumpAndSettle();

    expect(ThemeController.instance.mode.value, ThemeMode.system);
    expect(find.text('Theo hệ thống'), findsOneWidget);
    expect(find.text('Sáng'), findsOneWidget);
    expect(find.text('Tối'), findsOneWidget);
  });
}
