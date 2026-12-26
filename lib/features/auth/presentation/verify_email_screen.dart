import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/error_mapper.dart';
import '../../../core/error/failures.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../data/repositories/api_auth_repository.dart';
import '../domain/repositories/auth_repository.dart';
import 'widgets/auth_layout.dart';
import 'widgets/expired_link_view.dart';

/// Vietnamese copy for the verify-email screen. The web app has the same states
/// in English; this copy is the Vietnamese equivalent.
const String verifyEmailTitle = 'Xác minh email';
const String verifyingMessage = 'Đang xác minh email của bạn…';
const String verifiedMessage =
    'Email của bạn đã được xác minh. Bạn có thể đăng nhập ngay bây giờ.';
const String genericVerifyFailedMessage =
    'Xác thực thất bại. Vui lòng thử lại.';
const String resendSentMessage =
    'Nếu email này đang chờ xác minh, một liên kết mới đã được gửi.';
const String retryLabel = 'Thử lại';
const String goToLoginLabel = 'Đăng nhập';
const String backToLoginLabel = 'Quay về đăng nhập';

enum _VerifyState { verifying, verified, invalid, retryable }

/// Landing screen for the verification link: `/verify-email?token=...`.
/// Redeems the token once, then shows one of four states. A `422`
/// (`VERIFICATION_TOKEN_INVALID`) means the link is invalid, expired or already
/// used; the older `400` is still treated the same way. Network and server
/// failures keep the user on a retry screen so they are not told the link expired.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key, this.token, this.authRepository});

  final String? token;
  final IAuthRepository? authRepository;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  late final IAuthRepository _repo;
  _VerifyState _state = _VerifyState.verifying;
  String? _retryMessage;
  bool _inFlight = false;

  String? get _token {
    final t = widget.token?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  @override
  void initState() {
    super.initState();
    _repo = widget.authRepository ?? ApiAuthRepository();
    // A missing token never reaches the server.
    if (_token == null) {
      _state = _VerifyState.invalid;
    } else {
      _verify();
    }
  }

  Future<void> _verify() async {
    final token = _token;
    if (token == null || _inFlight) return;
    _inFlight = true;
    setState(() {
      _state = _VerifyState.verifying;
      _retryMessage = null;
    });
    try {
      await _repo.verifyEmail(token: token);
      if (!mounted) return;
      setState(() => _state = _VerifyState.verified);
    } catch (e) {
      if (!mounted) return;
      setState(() => _applyFailure(e));
    } finally {
      _inFlight = false;
    }
  }

  /// Must run inside setState. Classifies by HTTP status, not by message text.
  void _applyFailure(Object error) {
    if (error is AuthFailure) {
      // AUTH-01-11: a bad, expired or used token is 422 (it used to be 400).
      if (error.statusCode == 422 || error.statusCode == 400) {
        _state = _VerifyState.invalid;
        return;
      }
      if (error.statusCode == 429) {
        _state = _VerifyState.retryable;
        _retryMessage = rateLimitedMessage;
        return;
      }
      if (error.code == AuthFailure.networkError) {
        _state = _VerifyState.retryable;
        _retryMessage = authFailureToMessage(error);
        return;
      }
    }
    _state = _VerifyState.retryable;
    _retryMessage = genericVerifyFailedMessage;
  }

  @override
  Widget build(BuildContext context) {
    if (_state == _VerifyState.invalid) {
      return ExpiredLinkView(
        send: (email) => _repo.resendVerification(email: email),
        sentMessage: resendSentMessage,
        loginPrompt: 'Đã xác minh rồi?',
      );
    }
    return AuthLayout(
      centered: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AuthBrand(),
          const SizedBox(height: AppSpace.xxl),
          switch (_state) {
            _VerifyState.verifying => _buildVerifying(),
            _VerifyState.verified => _buildVerified(),
            _ => _buildRetryable(),
          },
        ],
      ),
    );
  }

  Widget _buildVerifying() {
    return const Column(
      children: [
        SizedBox(height: 32),
        CircularProgressIndicator(),
        SizedBox(height: 16),
        Text(verifyingMessage, textAlign: TextAlign.center),
      ],
    );
  }

  Widget _buildVerified() {
    return Column(
      children: [
        const AuthStatusIcon(Icons.check_rounded, AppTone.success),
        const SizedBox(height: 16),
        const Text(verifiedMessage, textAlign: TextAlign.center),
        const SizedBox(height: 24),
        SizedBox(
          height: 52,
          child: ElevatedButton(
            onPressed: () => context.go(AppRoutes.login),
            child: const Text(goToLoginLabel),
          ),
        ),
      ],
    );
  }

  Widget _buildRetryable() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(
          child: AuthStatusIcon(Icons.cloud_off_outlined, AppTone.warning),
        ),
        const SizedBox(height: 16),
        Text(
          _retryMessage ?? genericVerifyFailedMessage,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 52,
          child: OutlinedButton(
            onPressed: _verify,
            child: const Text(retryLabel),
          ),
        ),
        const SizedBox(height: 16),
        TextButton(
          onPressed: () => context.go(AppRoutes.login),
          child: const Text(backToLoginLabel),
        ),
      ],
    );
  }
}
