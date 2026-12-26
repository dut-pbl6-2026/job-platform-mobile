import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/error/error_mapper.dart';
import '../../../core/error/failures.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_parts.dart';
import '../../../core/utils/password_validator.dart';
import '../data/repositories/api_auth_repository.dart';
import '../domain/repositories/auth_repository.dart';
import 'widgets/auth_layout.dart';
import 'widgets/expired_link_view.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key, this.authRepository, this.token});
  final IAuthRepository? authRepository;
  final String? token;
  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tokenController = TextEditingController();
  final _pwd = TextEditingController();
  final _confirm = TextEditingController();
  late final IAuthRepository _repo;
  bool _loading = false;
  bool _submitted = false;
  String? _error;

  /// The server rejected the token that came with the link.
  bool _linkExpired = false;

  @override
  void initState() {
    super.initState();
    _repo = widget.authRepository ?? ApiAuthRepository();
    if (widget.token != null && widget.token!.trim().isNotEmpty) {
      _tokenController.text = widget.token!.trim();
    }
  }

  @override
  void dispose() {
    _tokenController.dispose();
    _pwd.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String? _validatePwd(String? v) {
    if (v == null || v.isEmpty) return 'Vui lòng nhập mật khẩu';
    if (!isPasswordStrong(v)) {
      return 'Mật khẩu tối thiểu 8 ký tự, gồm 1 chữ hoa và 1 chữ số';
    }
    return null;
  }

  String? get _routeOrPropToken {
    if (widget.token != null && widget.token!.trim().isNotEmpty) {
      return widget.token!.trim();
    }
    final state = GoRouter.maybeOf(context) != null
        ? GoRouterState.of(context)
        : null;
    final queryToken = state?.uri.queryParameters['token']?.trim();
    return (queryToken != null && queryToken.isNotEmpty) ? queryToken : null;
  }

  String? get _effectiveToken =>
      _routeOrPropToken ??
      (_tokenController.text.trim().isNotEmpty
          ? _tokenController.text.trim()
          : null);

  Future<void> _submit() async {
    if (_loading) return;
    setState(() {
      _submitted = true;
      _error = null;
    });
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final t = _effectiveToken;
    if (t == null || t.isEmpty) {
      setState(() => _error = 'Token không hợp lệ');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      await _repo.resetPassword(token: t, newPassword: _pwd.text);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Đặt lại mật khẩu thành công, vui lòng đăng nhập'),
          backgroundColor: context.palette.success.ink,
        ),
      );
      context.go(AppRoutes.login);
    } catch (e) {
      // auth-svc answers 401 for a used or expired reset token.
      final rejected =
          e is AuthFailure &&
          (e.statusCode == 401 || e.code == AuthFailure.invalidToken);
      if (mounted && rejected) {
        setState(() {
          if (_routeOrPropToken != null) {
            _linkExpired = true;
          } else {
            _error = 'Mã khôi phục không đúng hoặc đã hết hạn.';
          }
        });
      } else if (mounted) {
        setState(
          () => _error = failureMessage(
            e,
            fallback: 'Không đặt lại được mật khẩu. Vui lòng thử lại.',
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_linkExpired) {
      return ExpiredLinkView(
        send: (email) => _repo.forgotPassword(email: email),
        sentMessage: 'Nếu email tồn tại, liên kết đặt lại đã được gửi tới',
      );
    }
    final hasPresetToken = _routeOrPropToken != null;
    return AuthLayout(
      title: 'Đặt lại mật khẩu',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            ErrorNote(_error!),
            const SizedBox(height: AppSpace.sm),
          ],
          ElevatedButton(
            onPressed: _loading ? null : _submit,
            child: _loading ? const ButtonSpinner() : const Text('Đặt lại'),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        autovalidateMode: _submitted
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!hasPresetToken) ...[
              AuthField(
                label: 'Mã khôi phục trong email',
                child: TextFormField(
                  controller: _tokenController,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Vui lòng nhập mã khôi phục từ email'
                      : null,
                  decoration: const InputDecoration(hintText: 'Dán mã vào đây'),
                ),
              ),
              const SizedBox(height: AppSpace.md),
            ],
            PasswordField(
              label: 'Mật khẩu mới',
              controller: _pwd,
              validator: _validatePwd,
              textInputAction: TextInputAction.next,
            ),
            PasswordRule(_pwd),
            const SizedBox(height: AppSpace.md),
            PasswordField(
              label: 'Xác nhận mật khẩu',
              controller: _confirm,
              validator: (v) =>
                  v != _pwd.text ? 'Mật khẩu xác nhận không khớp' : null,
              onSubmitted: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
