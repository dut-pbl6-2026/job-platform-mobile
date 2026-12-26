import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/company_self_serve_strings.dart';
import '../../../core/error/error_mapper.dart';
import '../../../core/error/failures.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_parts.dart';
import '../../../core/widgets/flow_parts.dart';
import '../data/repositories/api_auth_repository.dart';
import '../domain/repositories/auth_repository.dart';
import 'widgets/auth_layout.dart';

/// Company self-serve sign-up (SRS AUTH-01-10, AUTH-01-11).
///
/// The server answers `202` with one fixed message for a new sign-up, an
/// existing email, a taken company name or tax code, and a work domain that
/// already belongs to a company. The screen therefore shows one response for
/// all of them and never tells the user which case applied. Only a free public
/// email domain (`422 WORK_EMAIL_REQUIRED`) and a failed lookup (`503`) are
/// shown as errors; the `503` is retryable.
class CompanySignUpScreen extends StatefulWidget {
  const CompanySignUpScreen({super.key, this.authRepository});

  final IAuthRepository? authRepository;

  @override
  State<CompanySignUpScreen> createState() => _CompanySignUpScreenState();
}

class _CompanySignUpScreenState extends State<CompanySignUpScreen> {
  final _formKeys = [for (var i = 0; i < 3; i++) GlobalKey<FormState>()];
  final _tried = [false, false, false];
  int _step = 0;
  final _companyNameController = TextEditingController();
  final _taxCodeController = TextEditingController();
  final _emailController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _passwordController = TextEditingController();

  late final IAuthRepository _authRepository =
      widget.authRepository ?? ApiAuthRepository();

  bool _isLoading = false;

  /// Server-side error for the email field (`422 WORK_EMAIL_REQUIRED`).
  String? _emailServerError;

  /// Retryable failure (`503`). The form stays filled and can be submitted again.
  String? _retryableError;

  @override
  void initState() {
    super.initState();
    _emailController.addListener(_clearEmailServerError);
  }

  @override
  void dispose() {
    _emailController.removeListener(_clearEmailServerError);
    _companyNameController.dispose();
    _taxCodeController.dispose();
    _emailController.dispose();
    _fullNameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _clearEmailServerError() {
    if (_emailServerError == null) return;
    setState(() => _emailServerError = null);
  }

  String? _validateCompanyName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return CompanySignUpStrings.companyNameRequired;
    }
    return null;
  }

  String? _validateTaxCode(String? value) {
    if (value != null && value.trim().length > 32) {
      return CompanySignUpStrings.taxCodeTooLong;
    }
    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return CompanySignUpStrings.emailRequired;
    }
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(value.trim())) {
      return CompanySignUpStrings.emailInvalid;
    }
    return _emailServerError;
  }

  String? _validateFullName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return CompanySignUpStrings.fullNameRequired;
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return CompanySignUpStrings.passwordRequired;
    }
    // Same rule as registration (SRS AUTH-01-01).
    final passwordRegex = RegExp(r'^(?=.*[A-Z])(?=.*\d).{8,}$');
    if (!passwordRegex.hasMatch(value)) {
      return CompanySignUpStrings.passwordTooWeak;
    }
    return null;
  }

  /// Primary action of every step; the last one sends the sign-up.
  Future<void> _submit() async {
    if (_isLoading) return;
    setState(() {
      _retryableError = null;
      _tried[_step] = true;
    });
    if (!_formKeys[_step].currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    if (_step < 2) {
      setState(() => _step++);
      return;
    }

    setState(() => _isLoading = true);
    try {
      await _authRepository.registerCompany(
        companyName: _companyNameController.text.trim(),
        taxCode: _taxCodeController.text.trim().isEmpty
            ? null
            : _taxCodeController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        fullName: _fullNameController.text.trim(),
      );
      if (!mounted) return;
      setState(() => _isLoading = false);
      await _showAcceptedDialog();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        if (error is AuthFailure) {
          if (error.code == AuthFailure.workEmailRequired) {
            _emailServerError = authFailureToMessage(error);
            _step = 1;
          } else if (error.code == AuthFailure.serviceUnavailable) {
            _retryableError = CompanySignUpStrings.serviceUnavailable;
          } else if (error.code == AuthFailure.rateLimited) {
            _retryableError = rateLimitedMessage;
          } else {
            // A 422 here can only be WORK_EMAIL_REQUIRED or a validation
            // failure. Neither is an invite-code problem: this screen has no
            // invite code field, so unknown failures get the screen's copy.
            _retryableError = CompanySignUpStrings.failed;
          }
        } else {
          _retryableError = CompanySignUpStrings.failed;
        }
      });
      // Re-run validation so the server-side email error appears inline, once
      // the step holding the field is on screen.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _emailServerError != null) {
          _formKeys[1].currentState?.validate();
        }
      });
    }
  }

  /// One response for every outcome: a new sign-up, an existing email, a taken
  /// company name or tax code, or a domain match.
  Future<void> _showAcceptedDialog() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text(CompanySignUpStrings.title),
        content: const Text(CompanySignUpStrings.accepted),
        actions: [
          TextButton(
            key: const Key('company_signup_accepted_continue'),
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text(CompanySignUpStrings.backToLogin),
          ),
        ],
      ),
    );
    if (!mounted) return;
    context.go(AppRoutes.login, extra: _emailController.text.trim());
  }

  static const _stepNames = ['Công ty', 'Quản trị viên', 'Mật khẩu'];

  List<TextEditingController> get _controllers => [
    _companyNameController,
    _taxCodeController,
    _emailController,
    _fullNameController,
    _passwordController,
  ];

  @override
  Widget build(BuildContext context) => FlowGuard(
    isDirty: () => _controllers.any((c) => c.text.isNotEmpty),
    listenable: Listenable.merge(_controllers),
    busy: _isLoading,
    previousStep: _step == 0 ? null : () => setState(() => _step--),
    child: AuthLayout(
      title: CompanySignUpStrings.title,
      progress: StepProgress(step: _step, total: 3, label: _stepNames[_step]),
      bottom: ElevatedButton(
        key: const Key('company_signup_submit'),
        onPressed: _isLoading ? null : _submit,
        child: _isLoading
            ? const ButtonSpinner()
            : Text(_step < 2 ? 'Tiếp tục' : CompanySignUpStrings.submit),
      ),
      child: AutofillGroup(
        child: Form(
          key: _formKeys[_step],
          autovalidateMode: _tried[_step]
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: switch (_step) {
              0 => _companyStep(context),
              1 => _adminStep(),
              _ => _passwordStep(),
            },
          ),
        ),
      ),
    ),
  );

  List<Widget> _companyStep(BuildContext context) => [
    AuthField(
      label: CompanySignUpStrings.companyNameLabel,
      child: TextFormField(
        key: const Key('company_signup_company_name'),
        controller: _companyNameController,
        textInputAction: TextInputAction.next,
        validator: _validateCompanyName,
        decoration: const InputDecoration(
          hintText: CompanySignUpStrings.companyNameHint,
        ),
      ),
    ),
    const SizedBox(height: AppSpace.md),
    AuthField(
      label: CompanySignUpStrings.taxCodeLabel,
      child: TextFormField(
        key: const Key('company_signup_tax_code'),
        controller: _taxCodeController,
        textInputAction: TextInputAction.done,
        validator: _validateTaxCode,
        onFieldSubmitted: (_) => _submit(),
        decoration: const InputDecoration(
          hintText: CompanySignUpStrings.taxCodeHint,
        ),
      ),
    ),
    if (!keyboardOpen(context)) ...[
      const SizedBox(height: AppSpace.md),
      Center(
        child: TextButton(
          onPressed: () => context.go(AppRoutes.login),
          child: const Text(CompanySignUpStrings.backToLogin),
        ),
      ),
    ],
  ];

  List<Widget> _adminStep() => [
    AuthField(
      label: CompanySignUpStrings.fullNameLabel,
      child: TextFormField(
        key: const Key('company_signup_full_name'),
        controller: _fullNameController,
        autofillHints: const [AutofillHints.name],
        textInputAction: TextInputAction.next,
        validator: _validateFullName,
        decoration: const InputDecoration(
          hintText: CompanySignUpStrings.fullNameHint,
        ),
      ),
    ),
    const SizedBox(height: AppSpace.md),
    AuthField(
      label: CompanySignUpStrings.emailLabel,
      child: TextFormField(
        key: const Key('company_signup_email'),
        controller: _emailController,
        autofillHints: const [AutofillHints.email],
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.done,
        validator: _validateEmail,
        onFieldSubmitted: (_) => _submit(),
        decoration: const InputDecoration(
          hintText: CompanySignUpStrings.emailHint,
          helperText: CompanySignUpStrings.emailHelper,
          helperMaxLines: 2,
        ),
      ),
    ),
  ];

  List<Widget> _passwordStep() => [
    PasswordField(
      fieldKey: const Key('company_signup_password'),
      label: CompanySignUpStrings.passwordLabel,
      hint: CompanySignUpStrings.passwordHint,
      controller: _passwordController,
      enabled: !_isLoading,
      validator: _validatePassword,
      onSubmitted: _submit,
    ),
    PasswordRule(_passwordController),
    if (_retryableError != null) ...[
      const SizedBox(height: AppSpace.md),
      _ErrorNotice(
        message: _retryableError!,
        onRetry: _isLoading ? null : _submit,
      ),
    ],
  ];
}

/// Retryable error banner (`503`, network). The form keeps its values.
class _ErrorNotice extends StatelessWidget {
  const _ErrorNotice({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: context.palette.danger.ink.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(AppRadius.control),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(message, style: TextStyle(color: context.palette.danger.ink)),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const Key('company_signup_retry'),
          onPressed: onRetry,
          child: const Text(CompanySignUpStrings.retry),
        ),
      ],
    ),
  );
}
