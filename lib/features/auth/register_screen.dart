import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_parts.dart';
import '../../core/widgets/flow_parts.dart';
import '../../core/error/error_mapper.dart';
import 'data/repositories/api_auth_repository.dart';
import 'domain/models/user_model.dart';
import 'domain/repositories/auth_repository.dart';
import 'presentation/widgets/auth_layout.dart';

/// Shown after a successful candidate registration. The user is not signed in
/// until the verification link in the email is used. Mirrors the web client's
/// `auth.register.verifyNotice`.
const String registrationPendingVerificationMessage =
    'Kiểm tra email để xác minh tài khoản của bạn.';

/// Shown after a successful recruiter registration. auth-svc activates an
/// invited recruiter in the same transaction and sends no verification mail, so
/// the notice must not ask for one. Mirrors `auth.register.recruiterReadyNotice`.
const String recruiterReadyNotice =
    'Tài khoản nhà tuyển dụng đã sẵn sàng. Hãy đăng nhập.';

/// Register Screen - Create new candidate or recruiter account
/// Features:
/// - Full name input with validation
/// - Email input with format validation
/// - Steps: role, identity (name, email, invite code), password with toggle
/// - Client-side validation
/// - MockAuthRepository integration (with simulated 2s delay)
/// - Navigation to Home on success
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, this.authRepository});

  final IAuthRepository? authRepository;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKeys = [GlobalKey<FormState>(), GlobalKey<FormState>()];
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _inviteCodeController = TextEditingController();

  late final IAuthRepository _authRepository;
  UserRole _selectedRole = UserRole.user;
  bool _isLoading = false;

  /// Null on the role step, then 0 (who you are) and 1 (password).
  int? _step;
  final _tried = [false, false];
  String? _error;

  @override
  void initState() {
    super.initState();
    _authRepository = widget.authRepository ?? ApiAuthRepository();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _inviteCodeController.dispose();
    super.dispose();
  }

  bool get _isDirty => [
    _nameController,
    _emailController,
    _passwordController,
    _inviteCodeController,
  ].any((c) => c.text.isNotEmpty);

  void _previousStep() => setState(() {
    _step = _step == 0 ? null : _step! - 1;
    _error = null;
  });

  /// Primary action of both form steps.
  Future<void> _next() async {
    final step = _step!;
    setState(() {
      _tried[step] = true;
      _error = null;
    });
    if (!_formKeys[step].currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    if (step == 0) {
      setState(() => _step = 1);
    } else {
      await _handleRegister();
    }
  }

  /// Validate full name
  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Vui lòng nhập họ và tên';
    }
    if (value.trim().length < 2) {
      return 'Họ và tên phải có ít nhất 2 ký tự';
    }
    return null;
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

  /// Validate password per SRS AUTH-01-01:
  /// Minimum 8 characters, at least 1 uppercase letter and 1 digit.
  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Vui lòng nhập mật khẩu';
    }
    final passwordRegex = RegExp(r'^(?=.*[A-Z])(?=.*\d).{8,}$');
    if (!passwordRegex.hasMatch(value)) {
      return 'Mật khẩu tối thiểu 8 ký tự, gồm ít nhất 1 chữ hoa và 1 chữ số';
    }
    return null;
  }

  /// Validate the invite code for recruiter (SRS AUTH-01-09). Dashes and case are ignored.
  String? _validateInviteCode(String? value) {
    if (_selectedRole != UserRole.recruiter) return null;
    final code = (value ?? '').replaceAll(RegExp(r'[\s-]'), '');
    if (code.isEmpty) return 'Vui lòng nhập mã mời của công ty';
    if (code.length != 12) return 'Mã mời gồm 12 ký tự, dạng XXXX-XXXX-XXXX';
    return null;
  }

  /// Handle register submit
  Future<void> _handleRegister() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      await _authRepository.register(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        role: _selectedRole,
        inviteCode: _inviteCodeController.text.trim().isEmpty
            ? null
            : _inviteCodeController.text.trim(),
        // AUTH-01-15: the invite code only redeems with the address it was
        // issued to, and that address is the registration email.
        inviteEmail: _selectedRole == UserRole.recruiter
            ? _emailController.text.trim()
            : null,
      );

      if (mounted) {
        setState(() => _isLoading = false);

        final isRecruiter = _selectedRole == UserRole.recruiter;
        final notice = isRecruiter
            ? recruiterReadyNotice
            : registrationPendingVerificationMessage;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(notice),
            backgroundColor: context.palette.success.ink,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );

        // No session is created here. A candidate signs in after verifying, and
        // the address travels with the navigation so login can offer a new link.
        // A recruiter is already active: the notice must not offer a resend.
        context.go(
          AppRoutes.login,
          extra: isRecruiter
              ? {'notice': notice}
              : _emailController.text.trim(),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error =
              'Đăng ký thất bại: '
              '${failureMessage(e, fallback: genericFailureMessage)}';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => FlowGuard(
    isDirty: () => _isDirty,
    listenable: Listenable.merge([
      _nameController,
      _emailController,
      _passwordController,
      _inviteCodeController,
    ]),
    busy: _isLoading,
    previousStep: _step == null ? null : _previousStep,
    child: _buildPage(context),
  );

  Widget _buildPage(BuildContext context) {
    final step = _step;
    final compact = keyboardOpen(context);
    return AuthLayout(
      title: step == null
          ? 'Tạo tài khoản'
          : _selectedRole == UserRole.user
          ? 'Đăng ký ứng viên'
          : 'Đăng ký nhà tuyển dụng',
      progress: step == null
          ? null
          : StepProgress(
              step: step,
              total: 2,
              label: step == 0 ? 'Thông tin' : 'Mật khẩu',
            ),
      bottom: step == null ? null : _buildSubmitButton(step),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (step == null)
            _buildRoleSelector()
          else if (step == 0)
            _buildIdentityForm()
          else
            _buildPasswordForm(),
          if (step != 1 && !compact) ...[
            const SizedBox(height: AppSpace.sm),
            _buildLoginLink(),
            Center(
              child: TextButton(
                key: const Key('register_company_signup_link'),
                onPressed: () => context.push(AppRoutes.companySignUp),
                child: const Text(
                  'Doanh nghiệp? Đăng ký công ty',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRoleSelector() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final role in [UserRole.user, UserRole.recruiter]) ...[
        Material(
          color: context.palette.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.panel),
            side: BorderSide(color: context.palette.control),
          ),
          child: InkWell(
            key: Key('register_role_${role.name}'),
            borderRadius: BorderRadius.circular(AppRadius.panel),
            onTap: () => setState(() {
              _selectedRole = role;
              _step = 0;
            }),
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.lg),
              child: Row(
                children: [
                  Icon(
                    role == UserRole.user
                        ? Icons.person_search_outlined
                        : Icons.business_center_outlined,
                    size: 28,
                    color: context.palette.accent,
                  ),
                  const SizedBox(width: AppSpace.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(role.displayName, style: context.text.titleMedium),
                        Text(
                          role == UserRole.user ? 'Tìm việc làm' : 'Tuyển dụng',
                          style: context.text.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: context.palette.muted),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.md),
      ],
    ],
  );

  Widget _form(int step, List<Widget> children) => AutofillGroup(
    child: Form(
      key: _formKeys[step],
      autovalidateMode: _tried[step]
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );

  Widget _buildIdentityForm() => _form(0, [
    AuthField(
      label: 'Họ và tên',
      child: TextFormField(
        key: const Key('register_name'),
        controller: _nameController,
        autofillHints: const [AutofillHints.name],
        textInputAction: TextInputAction.next,
        validator: _validateName,
        decoration: const InputDecoration(hintText: 'Nhập họ và tên'),
      ),
    ),
    const SizedBox(height: AppSpace.md),
    AuthField(
      label: 'Email',
      child: TextFormField(
        key: const Key('register_email'),
        controller: _emailController,
        autofillHints: const [AutofillHints.email],
        keyboardType: TextInputType.emailAddress,
        textInputAction: _selectedRole == UserRole.recruiter
            ? TextInputAction.next
            : TextInputAction.done,
        validator: _validateEmail,
        onFieldSubmitted: (_) {
          if (_selectedRole != UserRole.recruiter) _next();
        },
        decoration: const InputDecoration(hintText: 'Nhập email của bạn'),
      ),
    ),
    if (_selectedRole == UserRole.recruiter) ...[
      const SizedBox(height: AppSpace.md),
      AuthField(
        label: 'Mã mời của công ty',
        child: TextFormField(
          key: const Key('register_invite_code'),
          controller: _inviteCodeController,
          textCapitalization: TextCapitalization.characters,
          validator: _validateInviteCode,
          onFieldSubmitted: (_) => _next(),
          decoration: const InputDecoration(
            hintText: 'XXXX-XXXX-XXXX',
            helperText: 'Mã gắn với email ở trên',
          ),
        ),
      ),
    ],
  ]);

  Widget _buildPasswordForm() => _form(1, [
    PasswordField(
      fieldKey: const Key('register_password'),
      label: 'Mật khẩu',
      hint: 'Tạo mật khẩu',
      controller: _passwordController,
      validator: _validatePassword,
      enabled: !_isLoading,
      onSubmitted: _next,
    ),
    PasswordRule(_passwordController),
  ]);

  Widget _buildSubmitButton(int step) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (_error != null) ...[
        ErrorNote(_error!),
        const SizedBox(height: AppSpace.sm),
      ],
      ElevatedButton(
        onPressed: _isLoading ? null : _next,
        child: _isLoading
            ? const ButtonSpinner()
            : Text(
                step == 0
                    ? 'Tiếp tục'
                    : _selectedRole == UserRole.recruiter
                    ? 'Đăng ký Nhà tuyển dụng'
                    : 'Đăng ký Ứng viên',
              ),
      ),
    ],
  );

  Widget _buildLoginLink() {
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'Đã có tài khoản? ',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          TextButton(
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(AppRoutes.login);
              }
            },
            child: const Text(
              'Đăng nhập ngay',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
