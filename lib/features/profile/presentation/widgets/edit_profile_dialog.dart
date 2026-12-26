import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/app_parts.dart';
import '../../../../core/widgets/flow_parts.dart';
import '../../domain/models/profile_model.dart';

/// Modal dialog for editing personal information (PROFILE-01-01)
class EditProfileDialog extends StatefulWidget {
  final ProfileModel profile;
  final ValueChanged<ProfileModel> onSave;

  const EditProfileDialog({
    super.key,
    required this.profile,
    required this.onSave,
  });

  @override
  State<EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<EditProfileDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _headlineController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _avatarUrlController;
  late final TextEditingController _summaryController;
  DateTime? _dateOfBirth;
  bool _submitted = false;

  List<TextEditingController> get _controllers => [
    _nameController,
    _headlineController,
    _phoneController,
    _addressController,
    _avatarUrlController,
    _summaryController,
  ];

  bool get _isDirty {
    final p = widget.profile;
    final initial = [
      p.fullName,
      p.headline ?? '',
      p.phone ?? '',
      p.address ?? '',
      p.avatarUrl ?? '',
      p.summary ?? '',
    ];
    final current = _controllers;
    for (var i = 0; i < initial.length; i++) {
      if (current[i].text != initial[i]) return true;
    }
    return _dateOfBirth != p.dateOfBirth;
  }

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.profile.fullName);
    _headlineController = TextEditingController(
      text: widget.profile.headline ?? '',
    );
    _phoneController = TextEditingController(text: widget.profile.phone ?? '');
    _addressController = TextEditingController(
      text: widget.profile.address ?? '',
    );
    _avatarUrlController = TextEditingController(
      text: widget.profile.avatarUrl ?? '',
    );
    _summaryController = TextEditingController(
      text: widget.profile.summary ?? '',
    );
    _dateOfBirth = widget.profile.dateOfBirth;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _headlineController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _avatarUrlController.dispose();
    _summaryController.dispose();
    super.dispose();
  }

  Future<void> _pickDateOfBirth() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateOfBirth ?? DateTime(now.year - 22, 1, 1),
      firstDate: DateTime(1940),
      lastDate: DateTime(now.year - 15, 12, 31),
    );
    if (picked != null && mounted) {
      setState(() => _dateOfBirth = picked);
    }
  }

  void _handleSave() {
    setState(() => _submitted = true);
    if (_formKey.currentState?.validate() ?? false) {
      final headline = _headlineController.text.trim();
      final phone = _phoneController.text.trim();
      final address = _addressController.text.trim();
      final avatarUrl = _avatarUrlController.text.trim();
      final summary = _summaryController.text.trim();

      final updated = ProfileModel(
        id: widget.profile.id,
        userId: widget.profile.userId,
        fullName: _nameController.text.trim(),
        phone: phone.isNotEmpty ? phone : null,
        address: address.isNotEmpty ? address : null,
        headline: headline.isNotEmpty ? headline : null,
        summary: summary.isNotEmpty ? summary : null,
        avatarUrl: avatarUrl.isNotEmpty ? avatarUrl : null,
        dateOfBirth: _dateOfBirth,
        skills: widget.profile.skills,
        experiences: widget.profile.experiences,
        educations: widget.profile.educations,
        sections: widget.profile.sections,
        createdAt: widget.profile.createdAt,
        updatedAt: DateTime.now(),
      );

      widget.onSave(updated);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final dob = _dateOfBirth;
    return FlowGuard(
      isDirty: () => _isDirty,
      listenable: Listenable.merge(_controllers),
      child: _buildDialog(context, dob),
    );
  }

  Widget _buildDialog(BuildContext context, DateTime? dob) {
    return Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Chỉnh sửa hồ sơ'),
          leading: IconButton(
            tooltip: 'Đóng',
            icon: const Icon(Icons.close_rounded),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ),
        body: Form(
          key: _formKey,
          autovalidateMode: _submitted
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpace.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _field(
                  _nameController,
                  'Họ và tên *',
                  validator: (v) => v?.trim().isEmpty == true
                      ? 'Vui lòng nhập họ và tên'
                      : null,
                ),
                _field(
                  _headlineController,
                  'Chức danh nghề nghiệp',
                  hint: 'VD: Lập trình viên Flutter',
                ),
                _field(
                  _phoneController,
                  'Số điện thoại',
                  hint: 'VD: 0905 123 456',
                  keyboardType: TextInputType.phone,
                  validator: (v) {
                    final raw = v?.trim() ?? '';
                    if (raw.isEmpty) return null;
                    final digits = raw.replaceAll(RegExp(r'[\s\-\.]'), '');
                    if (!RegExp(r'^(\+?84|0)\d{8,10}$').hasMatch(digits)) {
                      return 'Số điện thoại không đúng định dạng';
                    }
                    return null;
                  },
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.lg),
                  child: InkWell(
                    onTap: _pickDateOfBirth,
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    child: InputDecorator(
                      isEmpty: dob == null,
                      decoration: InputDecoration(
                        labelText: 'Ngày sinh',
                        suffixIcon: dob == null
                            ? const Icon(Icons.calendar_today_outlined)
                            : IconButton(
                                key: const Key('clear_dob_button'),
                                tooltip: 'Xóa ngày sinh',
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () =>
                                    setState(() => _dateOfBirth = null),
                              ),
                      ),
                      child: dob == null
                          ? null
                          : Text(FormatUtils.formatDate(dob)),
                    ),
                  ),
                ),
                _field(
                  _addressController,
                  'Địa chỉ nơi ở',
                  hint: 'VD: Hải Châu, Đà Nẵng',
                ),
                _field(
                  _avatarUrlController,
                  'Ảnh đại diện (URL HTTPS)',
                  hint: 'https://...',
                  keyboardType: TextInputType.url,
                  validator: (v) {
                    final trimmed = v?.trim() ?? '';
                    if (trimmed.isEmpty) return null;
                    final uri = Uri.tryParse(trimmed);
                    if (uri == null ||
                        uri.scheme.toLowerCase() != 'https' ||
                        uri.host.isEmpty) {
                      return 'Vui lòng nhập liên kết ảnh https:// hợp lệ';
                    }
                    return null;
                  },
                ),
                _field(
                  _summaryController,
                  'Giới thiệu bản thân',
                  hint: 'Kinh nghiệm, mục tiêu và định hướng nghề nghiệp',
                  maxLines: 4,
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: KeyboardSafe(
          child: BottomActionBar(
            child: ElevatedButton(
              onPressed: _handleSave,
              child: const Text('Lưu thay đổi'),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpace.lg),
    child: TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        alignLabelWithHint: true,
      ),
    ),
  );
}
