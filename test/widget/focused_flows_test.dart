import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_platform_mobile/core/services/file_picker_service.dart';
import 'package:job_platform_mobile/core/theme/app_theme.dart';
import 'package:job_platform_mobile/features/applications/data/repositories/mock_application_repository.dart';
import 'package:job_platform_mobile/features/applications/presentation/apply_job_screen.dart';
import 'package:job_platform_mobile/features/auth/login_screen.dart';
import 'package:job_platform_mobile/features/auth/presentation/company_sign_up_screen.dart';
import 'package:job_platform_mobile/features/auth/register_screen.dart';

import '../support/fake_cv_repository.dart';
import '../support/load_fonts.dart';

const _keyboard = 270.0;

void _phone(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.padding = const FakeViewPadding(top: 24);
  addTearDown(tester.view.reset);
}

/// Nothing to scroll: the whole step is on screen.
void _expectFits(WidgetTester tester, String step) {
  expect(tester.takeException(), isNull, reason: step);
  for (final state in tester.stateList<ScrollableState>(
    find.byType(Scrollable),
  )) {
    final position = state.position;
    if (position.axis == Axis.vertical) {
      expect(position.maxScrollExtent, 0, reason: step);
    }
  }
}

/// With the keyboard up the focused field and the primary button stay in view.
Future<void> _expectUsableWithKeyboard(
  WidgetTester tester,
  Finder field,
  String step,
) async {
  await tester.showKeyboard(field);
  tester.view.viewInsets = const FakeViewPadding(bottom: _keyboard);
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull, reason: step);

  final visible = tester.view.physicalSize.height - _keyboard;
  final button = tester.getRect(find.byType(ElevatedButton));
  expect(button.bottom, lessThanOrEqualTo(visible), reason: step);
  final focused = tester.getRect(field);
  expect(focused.top, greaterThanOrEqualTo(24), reason: step);
  expect(focused.top + 40, lessThanOrEqualTo(button.top), reason: step);

  tester.view.viewInsets = FakeViewPadding.zero;
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

Widget _app(Widget home) => MaterialApp(theme: AppTheme.lightTheme, home: home);

Future<void> _continue(WidgetTester tester) async {
  await tester.tap(find.byType(ElevatedButton));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  for (final size in const [Size(360, 640), Size(390, 844)]) {
    final at = '${size.width.toInt()}x${size.height.toInt()}';

    testWidgets('login fits $at, also with errors and keyboard', (
      tester,
    ) async {
      _phone(tester, size);
      await tester.pumpWidget(
        _app(const LoginScreen(verificationEmail: 'an@example.com')),
      );
      await tester.pumpAndSettle();
      _expectFits(tester, 'login with notice');

      await tester.pumpWidget(_app(const LoginScreen(key: Key('plain'))));
      await _continue(tester);
      _expectFits(tester, 'login errors');
      await _expectUsableWithKeyboard(
        tester,
        find.byType(TextFormField).last,
        'login password',
      );
    });

    for (final role in ['user', 'recruiter']) {
      testWidgets('register $role fits $at', (tester) async {
        _phone(tester, size);
        await tester.pumpWidget(_app(const RegisterScreen()));
        _expectFits(tester, 'role');
        await tester.tap(find.byKey(Key('register_role_$role')));
        await tester.pumpAndSettle();
        _expectFits(tester, 'identity');
        await _continue(tester);
        _expectFits(tester, 'identity errors');

        await tester.enterText(find.byKey(const Key('register_name')), 'An Lê');
        await tester.enterText(
          find.byKey(const Key('register_email')),
          'an@example.com',
        );
        if (role == 'recruiter') {
          await tester.enterText(
            find.byKey(const Key('register_invite_code')),
            'ABCD-EFGH-JKLM',
          );
        }
        await _expectUsableWithKeyboard(
          tester,
          find.byKey(const Key('register_email')),
          'identity keyboard',
        );
        await _continue(tester);
        await _continue(tester);
        _expectFits(tester, 'password errors');
        await _expectUsableWithKeyboard(
          tester,
          find.byKey(const Key('register_password')),
          'password keyboard',
        );
      });
    }

    testWidgets('company sign-up fits $at in every step', (tester) async {
      _phone(tester, size);
      await tester.pumpWidget(_app(const CompanySignUpScreen()));
      await _continue(tester);
      _expectFits(tester, 'company errors');
      await tester.enterText(
        find.byKey(const Key('company_signup_company_name')),
        'Acme',
      );
      await _continue(tester);
      await _continue(tester);
      _expectFits(tester, 'admin errors');
      await tester.enterText(
        find.byKey(const Key('company_signup_full_name')),
        'Nguyễn An',
      );
      await tester.enterText(
        find.byKey(const Key('company_signup_email')),
        'hr@acme.vn',
      );
      await _expectUsableWithKeyboard(
        tester,
        find.byKey(const Key('company_signup_email')),
        'work email keyboard',
      );
      await _continue(tester);
      await _continue(tester);
      _expectFits(tester, 'password errors');
      await _expectUsableWithKeyboard(
        tester,
        find.byKey(const Key('company_signup_password')),
        'password keyboard',
      );
    });

    testWidgets('apply fits $at in all three steps', (tester) async {
      _phone(tester, size);
      await tester.pumpWidget(
        _app(
          ApplyJobScreen(
            jobId: 'job-fit',
            jobTitle: 'Senior Flutter Developer (Mobile Platform)',
            companyName: 'FPT Software',
            applicationRepository: MockApplicationRepository()..clear(),
            cvPickerService: MockCvPickerService(),
            cvRepository: FakeCvRepository(empty: true),
          ),
        ),
      );
      await tester.pumpAndSettle();
      _expectFits(tester, 'cv, no builder content');
      await tester.tap(find.text('Chọn file CV từ thiết bị'));
      await tester.pumpAndSettle();
      _expectFits(tester, 'cv chosen');
      await _continue(tester);
      await tester.enterText(find.byType(TextField), 'Xin chào. ' * 40);
      await _expectUsableWithKeyboard(
        tester,
        find.byType(TextField),
        'letter keyboard',
      );
      await _continue(tester);
      _expectFits(tester, 'review');
    });

    testWidgets('apply with the builder CV fits $at', (tester) async {
      _phone(tester, size);
      await tester.pumpWidget(
        _app(
          ApplyJobScreen(
            jobId: 'job-fit-cv',
            jobTitle: 'Senior Flutter Developer (Mobile Platform)',
            companyName: 'FPT Software',
            applicationRepository: MockApplicationRepository()..clear(),
            cvRepository: FakeCvRepository(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      _expectFits(tester, 'builder preselected');
      await _continue(tester);
      await _continue(tester);
      _expectFits(tester, 'review');
    });
  }
}
