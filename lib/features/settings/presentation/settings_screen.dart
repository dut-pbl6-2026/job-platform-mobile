import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_controller.dart';

/// Local preferences: appearance (system/light/dark).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.controller});

  final ThemeController? controller;

  @override
  Widget build(BuildContext context) {
    final theme = controller ?? ThemeController.instance;

    return Scaffold(
      appBar: AppBar(title: const Text('Cài đặt')),
      body: ValueListenableBuilder<ThemeMode>(
        valueListenable: theme.mode,
        builder: (context, mode, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 8, 4, 8),
              child: Text(
                'Giao diện',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            Card(
              child: Column(
                children: [
                  RadioListTile<ThemeMode>(
                    value: ThemeMode.system,
                    groupValue: mode,
                    onChanged: (value) =>
                        theme.setMode(value ?? ThemeMode.system),
                    title: const Text('Theo hệ thống'),
                    subtitle: const Text(
                      'Tự đổi theo cài đặt sáng/tối của điện thoại',
                    ),
                    secondary: const Icon(Icons.brightness_auto_outlined),
                  ),
                  Divider(height: 1, color: context.palette.rule),
                  RadioListTile<ThemeMode>(
                    value: ThemeMode.light,
                    groupValue: mode,
                    onChanged: (value) =>
                        theme.setMode(value ?? ThemeMode.light),
                    title: const Text('Sáng'),
                    secondary: const Icon(Icons.light_mode_outlined),
                  ),
                  Divider(height: 1, color: context.palette.rule),
                  RadioListTile<ThemeMode>(
                    value: ThemeMode.dark,
                    groupValue: mode,
                    onChanged: (value) =>
                        theme.setMode(value ?? ThemeMode.dark),
                    title: const Text('Tối'),
                    secondary: const Icon(Icons.dark_mode_outlined),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
