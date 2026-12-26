import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/error/error_mapper.dart';
import '../../core/router/app_router.dart';
import '../../core/services/push_notification_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_parts.dart';
import 'data/repositories/api_auth_repository.dart';
import 'domain/repositories/auth_repository.dart';
import 'presentation/widgets/auth_layout.dart';
import 'presentation/widgets/resend_verification_button.dart';
import 'register_screen.dart' show registrationPendingVerificationMessage;

/// Login Screen - Email/password form per SRS AUTH-01-02
/// Features:
/// - Email input with format validation
/// - Password input with visibility toggle
/// - "Quên mật khẩu?" link
/// - Login button with 2s mock latency
/// - Navigation to Register and Home
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.authRepository,
    this.verificationEmail,
    this.notice,
    this.returnTo,
  });

  /// Where the guest was heading, for example the job they wanted to apply to.
  final String? returnTo;

  final IAuthRepository? authRepository;

  /// Set after a candidate registration: the address that must be verified
  /// before login.
  final String? verificationEmail;

  /// Set after a recruiter registration, whose account is active at once and
  /// gets no verification mail. Takes precedence over [verificationEmail].
  final String? notice;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  late final IAuthRepository _authRepository;
  bool _rememberMe = false;
  bool _isLoading = false;
  bool _submitted = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _authRepository = widget.authRepository ?? ApiAuthRepository();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Validate email format — accepts long TLDs and + tags.
  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Vui lòng nhập email';
    }
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Email không đúng định dạng';
    }
    return null;
  }

  /// Validate password presence on login (strength rules apply only on registration/reset).
  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Vui lòng nhập mật khẩu';
    }
    return null;
  }

  /// Handle login submission
  Future<void> _handleLogin() async {
    if (_isLoading) return;
    setState(() {
      _submitted = true;
      _error = null;
    });
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    try {
      final result = await _authRepository.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        rememberMe: _rememberMe,
      );
      unawaited(PushNotificationService.instance.syncTokenWithBackend());

      if (mounted) {
        setState(() => _isLoading = false);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Đăng nhập thành công! Chào ${result.user.name}'),
            backgroundColor: context.palette.success.ink,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );

        context.go(widget.returnTo ?? AppRoutes.home);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error =
              'Đăng nhập thất bại: '
              '${failureMessage(e, fallback: genericFailureMessage)}';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final compact = keyboardOpen(context);
    return AuthLayout(
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            ErrorNote(_error!),
            const SizedBox(height: AppSpace.sm),
          ],
          ElevatedButton(
            onPressed: _isLoading ? null : _handleLogin,
            child: _isLoading ? const ButtonSpinner() : const Text('Đăng nhập'),
          ),
        ],
      ),
      child: _buildForm(context, compact),
    );
  }

  Widget _buildForm(BuildContext context, bool compact) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (!compact) ...[const AuthBrand(), const SizedBox(height: AppSpace.xl)],
      if (widget.notice != null) ...[
        _Banner(widget.notice!),
        const SizedBox(height: AppSpace.md),
      ] else if (widget.verificationEmail != null) ...[
        _Banner(
          registrationPendingVerificationMessage,
          action: ResendVerificationButton(
            email: widget.verificationEmail!,
            authRepository: _authRepository,
            compact: true,
          ),
        ),
        const SizedBox(height: AppSpace.md),
      ],
      AutofillGroup(
        child: Form(
          key: _formKey,
          autovalidateMode: _submitted
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            children: [
              AuthField(
                label: 'Email',
                child: TextFormField(
                  controller: _emailController,
                  autofillHints: const [AutofillHints.username],
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: _validateEmail,
                  enabled: !_isLoading,
                  decoration: const InputDecoration(
                    hintText: 'Nhập email của bạn',
                    prefixIcon: Icon(Icons.email_outlined, size: 20),
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.md),
              PasswordField(
                label: 'Mật khẩu',
                hint: 'Nhập mật khẩu',
                controller: _passwordController,
                autofillHints: const [AutofillHints.password],
                validator: _validatePassword,
                enabled: !_isLoading,
                onSubmitted: _handleLogin,
              ),
            ],
          ),
        ),
      ),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpace.sm,
        children: [
          MergeSemantics(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Checkbox(
                  value: _rememberMe,
                  onChanged: _isLoading
                      ? null
                      : (value) => setState(() => _rememberMe = value ?? false),
                ),
                Text('Ghi nhớ đăng nhập', style: context.text.bodySmall),
              ],
            ),
          ),
          TextButton(
            onPressed: () => context.push(AppRoutes.forgotPassword),
            child: const Text('Quên mật khẩu?'),
          ),
        ],
      ),
      if (!compact) ...[
        const SizedBox(height: AppSpace.sm),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Chưa có tài khoản?', style: context.text.bodySmall),
            TextButton(
              onPressed: () => context.push(AppRoutes.register),
              child: const Text('Đăng ký'),
            ),
          ],
        ),
        Center(
          child: TextButton(
            key: const Key('login_company_signup_link'),
            onPressed: () => context.push(AppRoutes.companySignUp),
            child: const Text(
              'Doanh nghiệp? Đăng ký công ty',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    ],
  );
}

/// One compact notice above the form, with an optional text action.
class _Banner extends StatelessWidget {
  const _Banner(this.message, {this.action});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.palette.info;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      decoration: BoxDecoration(
        color: colors.soft,
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: colors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: context.text.bodySmall?.copyWith(color: colors.ink),
          ),
          if (action != null) action! else const SizedBox(height: 6),
        ],
      ),
    );
  }
}
