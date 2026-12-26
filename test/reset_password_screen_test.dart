import 'package:flutter/material.dart';
import 'package:job_platform_mobile/core/error/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_platform_mobile/core/widgets/app_parts.dart';
import 'package:go_router/go_router.dart';
import 'package:job_platform_mobile/core/router/app_router.dart';
import 'package:job_platform_mobile/core/theme/app_theme.dart';
import 'package:job_platform_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:job_platform_mobile/features/auth/presentation/reset_password_screen.dart';

class _FakeAuthRepository implements IAuthRepository {
  _FakeAuthRepository({this.fail = false});

  final bool fail;
  String? token;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    if (fail) throw StateError('expired');
    this.token = token;
  }
}

class _ExpiredRepository extends _FakeAuthRepository {
  @override
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) async => throw const AuthFailure(
    code: AuthFailure.invalidToken,
    statusCode: 401,
    rawMessage: 'Invalid or expired token',
  );
}

Future<void> _open(WidgetTester tester, IAuthRepository repository) async {
  tester.view.physicalSize = const Size(1200, 3000);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => ResetPasswordScreen(authRepository: repository),
          ),
          GoRoute(
            path: AppRoutes.login,
            builder: (_, _) => const Scaffold(body: Text('login page')),
          ),
        ],
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _fill(WidgetTester tester, String confirm) async {
  await tester.enterText(find.byType(TextFormField).at(0), 'token-1');
  await tester.enterText(find.byType(TextFormField).at(1), 'Abc12345');
  await tester.enterText(find.byType(TextFormField).at(2), confirm);
  await tester.tap(find.text('Đặt lại'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('refuses a confirmation that does not match', (tester) async {
    final repository = _FakeAuthRepository();
    await _open(tester, repository);

    await _fill(tester, 'Abc99999');

    expect(find.text('Mật khẩu xác nhận không khớp'), findsOneWidget);
    expect(repository.token, isNull);
  });

  testWidgets('resets the password and returns to sign-in', (tester) async {
    final repository = _FakeAuthRepository();
    await _open(tester, repository);

    await _fill(tester, 'Abc12345');

    expect(repository.token, 'token-1');
    expect(find.text('login page'), findsOneWidget);
  });

  testWidgets('stays on the form when the reset fails', (tester) async {
    await _open(tester, _FakeAuthRepository(fail: true));

    await _fill(tester, 'Abc12345');

    // Inline, above the button, where it does not time out.
    expect(find.byType(ErrorNote), findsOneWidget);
    expect(find.text('login page'), findsNothing);
  });

  testWidgets('a rejected link token becomes the expired-link screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: ResetPasswordScreen(
          token: 'used',
          authRepository: _ExpiredRepository(),
        ),
      ),
    );
    await tester.enterText(find.byType(TextFormField).at(0), 'Abc12345');
    await tester.enterText(find.byType(TextFormField).at(1), 'Abc12345');
    await tester.tap(find.text('Đặt lại'));
    await tester.pumpAndSettle();

    expect(find.text('Liên kết đã hết hạn'), findsOneWidget);
    expect(find.text('Gửi liên kết mới'), findsOneWidget);
    expect(find.text('Quay về đăng nhập'), findsOneWidget);
  });
}
