import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_platform_mobile/core/theme/app_theme.dart';
import 'package:job_platform_mobile/core/widgets/entry_form.dart';
import 'package:job_platform_mobile/features/auth/register_screen.dart';
import 'package:job_platform_mobile/features/jobs/domain/models/job_model.dart';
import 'package:job_platform_mobile/features/jobs/presentation/widgets/job_detail_bottom_bar.dart';

Widget _app(Widget home) => MaterialApp(theme: AppTheme.lightTheme, home: home);

Future<void> _systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Future<void> _openEntryForm(WidgetTester tester) async {
  await tester.pumpWidget(
    _app(
      Builder(
        builder: (context) => TextButton(
          onPressed: () => EntryFormScreen.open(
            context,
            title: 'Biểu mẫu',
            fields: const [FieldSpec('name', 'Tên')],
            onSubmit: (_) async {},
          ),
          child: const Text('open'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

JobModel _job({String? status}) => JobModel(
  id: 'job-1',
  title: 'Flutter Developer',
  companyName: 'Vialo',
  location: 'Đà Nẵng',
  category: 'IT',
  description: '',
  requirements: '',
  postedAt: DateTime(2026),
  status: status,
);

void main() {
  testWidgets('back on an untouched form leaves at once', (tester) async {
    await _openEntryForm(tester);
    await _systemBack(tester);

    expect(find.byType(EntryFormScreen), findsNothing);
    expect(find.text('Bỏ thay đổi?'), findsNothing);
  });

  testWidgets('back on a filled form asks before discarding', (tester) async {
    await _openEntryForm(tester);
    await tester.enterText(find.byKey(const Key('field_name')), 'An');
    await tester.pump();

    await _systemBack(tester);
    expect(find.text('Bỏ thay đổi?'), findsOneWidget);
    await tester.tap(find.text('Tiếp tục nhập'));
    await tester.pumpAndSettle();
    expect(find.text('An'), findsOneWidget);

    await tester.tap(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bỏ thay đổi'));
    await tester.pumpAndSettle();
    expect(find.byType(EntryFormScreen), findsNothing);
  });

  testWidgets('system back in register returns to the role step', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const RegisterScreen()));
    await tester.tap(find.byKey(const Key('register_role_user')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('register_role_user')), findsNothing);

    await _systemBack(tester);

    expect(find.byKey(const Key('register_role_user')), findsOneWidget);
  });

  testWidgets('a closed or already-applied job does not offer apply', (
    tester,
  ) async {
    Widget bar({String? status, bool applied = false}) => _app(
      Scaffold(
        bottomNavigationBar: JobDetailBottomBar(
          job: _job(status: status),
          applied: applied,
          onShare: () {},
          onPrimaryAction: () {},
        ),
      ),
    );

    await tester.pumpWidget(bar(status: 'Closed'));
    expect(find.text('Ứng tuyển ngay'), findsNothing);
    expect(
      tester
          .widget<ElevatedButton>(
            find.byWidgetPredicate((w) => w is ElevatedButton),
          )
          .onPressed,
      isNull,
    );

    await tester.pumpWidget(bar(status: 'Active', applied: true));
    expect(find.text('Ứng tuyển ngay'), findsNothing);
    expect(find.text('Đã ứng tuyển · Xem trạng thái'), findsOneWidget);
  });
}
