import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/error/error_mapper.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_parts.dart';
import '../data/repositories/api_auth_repository.dart';
import '../domain/repositories/auth_repository.dart';
import 'widgets/auth_layout.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.authRepository});
  final IAuthRepository? authRepository;
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  late final IAuthRepository _repo;
  bool _loading = false;
  bool _submitted = false;
  String? _error;

  /// The address the link was requested for, once the request went through.
  String? _sentTo;
  int _cooldown = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _repo = widget.authRepository ?? ApiAuthRepository();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    super.dispose();
  }

  String? _validate(String? v) {
    if (v == null || v.trim().isEmpty) {
      return 'Vui lòng nhập email';
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())) {
      return 'Email không đúng định dạng';
    }
    return null;
  }

  Future<void> _submit() async {
    if (_loading) return;
    setState(() {
      _submitted = true;
      _error = null;
    });
    if (_sentTo == null && !_formKey.currentState!.validate()) return;
    final address = _sentTo ?? _email.text.trim();
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      await _repo.forgotPassword(email: address);
      if (!mounted) return;
      _timer?.cancel();
      setState(() {
        _sentTo = address;
        _cooldown = 60;
      });
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted || _cooldown <= 1) timer.cancel();
        if (mounted) setState(() => _cooldown -= 1);
      });
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = failureMessage(
            e,
            fallback:
                'Không gửi được liên kết đặt lại mật khẩu. Vui lòng thử lại.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sentTo = _sentTo;
    return AuthLayout(
      title: 'Quên mật khẩu',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            ErrorNote(_error!),
            const SizedBox(height: AppSpace.sm),
          ],
          ElevatedButton(
            onPressed: _loading || _cooldown > 0 ? null : _submit,
            child: _loading
                ? const ButtonSpinner()
                : Text(
                    sentTo == null
                        ? 'Gửi liên kết'
                        : _cooldown > 0
                        ? 'Gửi lại sau $_cooldown giây'
                        : 'Gửi lại liên kết',
                  ),
          ),
        ],
      ),
      child: sentTo == null ? _buildForm(context) : _buildSent(context, sentTo),
    );
  }

  Widget _buildForm(BuildContext context) => Form(
    key: _formKey,
    autovalidateMode: _submitted
        ? AutovalidateMode.onUserInteraction
        : AutovalidateMode.disabled,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AuthField(
          label: 'Email đã đăng ký',
          child: TextFormField(
            controller: _email,
            validator: _validate,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            onFieldSubmitted: (_) => _submit(),
            decoration: const InputDecoration(
              hintText: 'Nhập email của bạn',
              prefixIcon: Icon(Icons.email_outlined, size: 20),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.md),
        Center(
          child: TextButton(
            onPressed: () => context.push(AppRoutes.resetPassword),
            child: const Text('Đã có mã khôi phục?'),
          ),
        ),
      ],
    ),
  );

  Widget _buildSent(BuildContext context, String address) => Semantics(
    liveRegion: true,
    child: Column(
      children: [
        const SizedBox(height: AppSpace.xxl),
        Icon(
          Icons.mark_email_read_outlined,
          size: 56,
          color: context.palette.success.ink,
        ),
        const SizedBox(height: AppSpace.lg),
        Text('Kiểm tra email', style: context.text.headlineSmall),
        const SizedBox(height: AppSpace.sm),
        // The server answers the same for every address: say "if".
        Text(
          'Nếu email tồn tại, liên kết đặt lại đã được gửi tới',
          textAlign: TextAlign.center,
          style: context.text.bodyMedium,
        ),
        Text(
          address,
          textAlign: TextAlign.center,
          style: context.text.titleSmall,
        ),
        const SizedBox(height: AppSpace.lg),
        TextButton(
          onPressed: () => context.go(AppRoutes.login),
          child: const Text('Quay về đăng nhập'),
        ),
      ],
    ),
  );
}
