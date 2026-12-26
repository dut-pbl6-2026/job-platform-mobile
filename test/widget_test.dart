import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_platform_mobile/app.dart';
import 'package:job_platform_mobile/features/auth/register_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('App renders splash and navigates to login screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const App());

    // Verify initial splash screen
    expect(find.text('vialo'), findsOneWidget);
    expect(find.text('Nền tảng Việc làm Việt Nam'), findsOneWidget);

    // Advance splash screen timer (2.5s)
    await tester.pumpAndSettle(const Duration(seconds: 3));

    // Should navigate to LoginScreen
    expect(find.text('Đăng nhập'), findsOneWidget);
    expect(find.text('Quên mật khẩu?'), findsOneWidget);
  });

  testWidgets('RegisterScreen validates inputs properly', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));

    // Initial state check
    expect(find.text('Tạo tài khoản'), findsOneWidget);
    expect(find.text('Ứng viên'), findsOneWidget);
    expect(find.text('Nhà tuyển dụng'), findsOneWidget);

    await tester.tap(find.byKey(const Key('register_role_user')));
    await tester.pumpAndSettle();

    // Each step validates only its own fields.
    await tester.tap(find.text('Tiếp tục'));
    await tester.pump();
    expect(find.text('Vui lòng nhập họ và tên'), findsOneWidget);
    expect(find.text('Vui lòng nhập email'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('register_name')), 'Nguyễn An');
    await tester.enterText(
      find.byKey(const Key('register_email')),
      'an@example.com',
    );
    await tester.tap(find.text('Tiếp tục'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Đăng ký Ứng viên'));
    await tester.pump();
    expect(find.text('Vui lòng nhập mật khẩu'), findsOneWidget);
    expect(find.text('Từ 8 ký tự, có chữ hoa và chữ số'), findsOneWidget);
  });
}
