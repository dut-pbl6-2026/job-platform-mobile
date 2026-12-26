import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/session/auth_session.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_parts.dart';
import 'auth_layout.dart';

const String expiredLinkTitle = 'Liên kết đã hết hạn';
const String expiredLinkHint = 'Nhập email để nhận liên kết mới.';
const String expiredLinkSubmit = 'Gửi liên kết mới';
const int _cooldownSeconds = 60;

/// The one screen for an email link that no longer works (verification and
/// password reset): ask for a new one, or go back to sign-in.
class ExpiredLinkView extends StatefulWidget {
  const ExpiredLinkView({
    super.key,
    required this.send,
    required this.sentMessage,
    this.loginPrompt,
  });

  /// Requests a new link. The server answers the same for every address.
  final Future<void> Function(String email) send;

  /// Shown after sending; worded with "if", never a promise.
  final String sentMessage;

  /// Question in front of the sign-in link, when signing in may be all that is
  /// left to do.
  final String? loginPrompt;

  @override
  State<ExpiredLinkView> createState() => _ExpiredLinkViewState();
}

class _ExpiredLinkViewState extends State<ExpiredLinkView> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(
    text: AuthSession.instance.currentUser?.email ?? '',
  );
  bool _sending = false;
  bool _tried = false;
  String? _error;
  String? _sentTo;
  int _cooldown = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    super.dispose();
  }

  String? _validate(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Vui lòng nhập email';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Email không hợp lệ';
    }
    return null;
  }

  Future<void> _send() async {
    if (_sending || _cooldown > 0) return;
    setState(() {
      _tried = true;
      _error = null;
    });
    if (_sentTo == null && !_formKey.currentState!.validate()) return;
    final email = _sentTo ?? _email.text.trim();
    FocusScope.of(context).unfocus();
    setState(() => _sending = true);
    try {
      await widget.send(email);
      if (!mounted) return;
      _timer?.cancel();
      setState(() {
        _sentTo = email;
        _cooldown = _cooldownSeconds;
      });
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted || _cooldown <= 1) timer.cancel();
        if (mounted) setState(() => _cooldown -= 1);
      });
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _error = e is AuthFailure && e.code == AuthFailure.rateLimited
            ? rateLimitedMessage
            : failureMessage(
                e,
                fallback: 'Chưa gửi được liên kết. Vui lòng thử lại.',
              ),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sentTo = _sentTo;
    final compact = keyboardOpen(context);
    final login = TextButton(
      onPressed: () => context.go(AppRoutes.login),
      child: const Text('Quay về đăng nhập'),
    );
    return AuthLayout(
      centered: true,
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            ErrorNote(_error!),
            const SizedBox(height: AppSpace.sm),
          ],
          ElevatedButton(
            onPressed: _sending || _cooldown > 0 ? null : _send,
            child: _sending
                ? const ButtonSpinner()
                : Text(
                    _cooldown > 0
                        ? 'Gửi lại sau $_cooldown giây'
                        : sentTo != null
                        ? 'Gửi lại'
                        : expiredLinkSubmit,
                  ),
          ),
          if (!compact) ...[
            const SizedBox(height: AppSpace.xs),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (widget.loginPrompt != null)
                  Text(widget.loginPrompt!, style: context.text.bodySmall),
                login,
              ],
            ),
          ],
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!compact) ...[
            const AuthBrand(),
            const SizedBox(height: AppSpace.xxl),
            Center(
              child: sentTo == null
                  ? const AuthStatusIcon(
                      Icons.schedule_rounded,
                      AppTone.warning,
                    )
                  : const AuthStatusIcon(
                      Icons.mark_email_read_outlined,
                      AppTone.success,
                    ),
            ),
            const SizedBox(height: AppSpace.lg),
          ],
          Semantics(
            header: true,
            child: Text(
              sentTo == null ? expiredLinkTitle : 'Kiểm tra email',
              textAlign: TextAlign.center,
              style: context.text.headlineSmall,
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          if (sentTo == null) ...[
            Text(
              expiredLinkHint,
              textAlign: TextAlign.center,
              style: context.text.bodyMedium,
            ),
            const SizedBox(height: AppSpace.xl),
            Form(
              key: _formKey,
              autovalidateMode: _tried
                  ? AutovalidateMode.onUserInteraction
                  : AutovalidateMode.disabled,
              child: AuthField(
                label: 'Email',
                child: TextFormField(
                  controller: _email,
                  validator: _validate,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  onFieldSubmitted: (_) => _send(),
                  decoration: const InputDecoration(
                    hintText: 'ten@example.com',
                    prefixIcon: Icon(Icons.email_outlined, size: 20),
                  ),
                ),
              ),
            ),
          ] else
            Semantics(
              liveRegion: true,
              child: Column(
                children: [
                  Text(
                    widget.sentMessage,
                    textAlign: TextAlign.center,
                    style: context.text.bodyMedium,
                  ),
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    sentTo,
                    textAlign: TextAlign.center,
                    style: context.text.titleSmall,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
