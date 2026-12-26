import 'package:flutter/material.dart';

import '../../../core/session/auth_session.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_parts.dart';
import '../../../core/widgets/flow_parts.dart';
import '../data/repositories/api_recruiter_repository.dart';
import '../domain/models/recruiter_models.dart';
import '../domain/repositories/recruiter_repository.dart';

/// Post / Edit Job Screen — Faithful implementation of Figma #2178:6364
/// ("SRS / iPhone 390 / Đăng / sửa tin tuyển dụng")
class PostJobScreen extends StatefulWidget {
  final IRecruiterRepository? repository;
  final bool isPrototypeMode;
  final RecruiterJob? initialJob;

  const PostJobScreen({
    super.key,
    this.repository,
    this.isPrototypeMode = false,
    this.initialJob,
  });

  @override
  State<PostJobScreen> createState() => _PostJobScreenState();
}

class _PostJobScreenState extends State<PostJobScreen> {
  final _formKey = GlobalKey<FormState>();

  late final IRecruiterRepository _repository;

  final _titleController = TextEditingController();
  final _locationController = TextEditingController();
  final _industryController = TextEditingController();
  final _salaryController = TextEditingController();
  final _descController = TextEditingController();
  final _benefitsController = TextEditingController();

  String _employmentType = 'Toàn thời gian';
  // No default: the backend has no "Junior" level, so the user must pick one.
  String? _experienceLevel;
  List<JobCategoryItem> _categories = const [];
  JobCategoryItem? _selectedCategory;
  bool _isSubmitting = false;

  bool get _isEditMode => widget.initialJob != null;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ApiRecruiterRepository();
    final job = widget.initialJob;
    if (job != null) {
      _titleController.text = job.title;
      _locationController.text = job.location;
      _salaryController.text = job.salary;
      _descController.text = job.description ?? '';
      _industryController.text = job.requirements ?? '';
      _benefitsController.text = job.benefits ?? '';
      _employmentType = _normalizeEmploymentUi(job.employmentType);
      _experienceLevel = _normalizeExperienceUi(job.experienceLevel);
    }
    _loadCategories();
  }

  static String _normalizeEmploymentUi(String? raw) {
    switch (raw?.trim().toLowerCase()) {
      case 'parttime':
      case 'part-time':
      case 'bán thời gian':
        return 'Bán thời gian';
      case 'contract':
      case 'hợp đồng':
        return 'Hợp đồng';
      case 'internship':
      case 'thực tập':
        return 'Thực tập';
      default:
        return 'Toàn thời gian';
    }
  }

  static String? _normalizeExperienceUi(String? raw) {
    for (final level in const ['Entry', 'Mid', 'Senior', 'Lead']) {
      if (raw?.trim().toLowerCase() == level.toLowerCase()) return level;
    }
    return null;
  }

  Future<void> _loadCategories() async {
    final cats = await _repository.getCategories();
    if (!mounted) return;
    setState(() {
      _categories = cats;
      final initialCategoryId = widget.initialJob?.categoryId;
      if (initialCategoryId != null && initialCategoryId.isNotEmpty) {
        for (final cat in cats) {
          if (cat.id == initialCategoryId) {
            _selectedCategory = cat;
            break;
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _industryController.dispose();
    _salaryController.dispose();
    _descController.dispose();
    _benefitsController.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    if (!_formKey.currentState!.validate()) return;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          _isEditMode ? 'Xác nhận cập nhật tin' : 'Xác nhận đăng tin',
        ),
        content: Text(
          _isEditMode
              ? 'Cập nhật tin tuyển dụng "${_titleController.text}" ngay bây giờ?'
              : 'Tin tuyển dụng "${_titleController.text}" sẽ được xuất bản ngay sau khi xác nhận.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Xem lại'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext); // Close dialog
              await _submitJob();
            },
            child: Text(_isEditMode ? 'Lưu thay đổi' : 'Xuất bản'),
          ),
        ],
      ),
    );
  }

  Future<void> _submitJob() async {
    setState(() => _isSubmitting = true);

    try {
      final salaryText = _salaryController.text.trim();
      final parsedSalary = PostJobParams.parseSalaryInput(salaryText);
      final params = PostJobParams(
        title: _titleController.text.trim(),
        companyId:
            AuthSession.instance.currentUser?.companyId ??
            AuthSession.instance.companyId,
        categoryId: _selectedCategory?.id ?? widget.initialJob?.categoryId,
        location: _locationController.text.trim(),
        employmentType: _employmentType,
        experienceLevel: _experienceLevel,
        salaryText: salaryText,
        salaryMin: parsedSalary.min,
        salaryMax: parsedSalary.max,
        salaryCurrency: parsedSalary.currency,
        description: _descController.text.trim(),
        requirements: _industryController.text.trim().isNotEmpty
            ? _industryController.text.trim()
            : null,
        benefits: _benefitsController.text.trim().isNotEmpty
            ? _benefitsController.text.trim()
            : null,
      );

      if (_isEditMode) {
        await _repository.updateJob(widget.initialJob!.id, params);
      } else {
        await _repository.postJob(params);
      }

      if (!mounted) return;
      showAppSnack(
        context,
        _isEditMode
            ? 'Đã cập nhật tin tuyển dụng thành công!'
            : 'Tin tuyển dụng đã được đăng thành công!',
      );
      // `pop`, not `maybePop`: the saved form must not ask to be discarded.
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      final rawMsg = e.toString().replaceFirst('Exception: ', '').trim();
      final safeMsg = rawMsg.isNotEmpty && !rawMsg.contains('DioException')
          ? rawMsg
          : 'Không thể gửi tin tuyển dụng lúc này. Vui lòng thử lại.';
      showAppSnack(context, safeMsg);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Widget _dropdown({
    required String label,
    required String? value,
    required Map<String, String> items,
    required ValueChanged<String?> onChanged,
    String? Function(String?)? validator,
  }) => DropdownButtonFormField<String>(
    // ignore: deprecated_member_use
    value: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    validator: validator,
    items: [
      for (final item in items.entries)
        DropdownMenuItem(value: item.key, child: Text(item.value)),
    ],
    onChanged: onChanged,
  );

  bool get _isDirty {
    final job = widget.initialJob;
    return _titleController.text != (job?.title ?? '') ||
        _locationController.text != (job?.location ?? '') ||
        _salaryController.text != (job?.salary ?? '') ||
        _descController.text != (job?.description ?? '') ||
        _industryController.text != (job?.requirements ?? '') ||
        _benefitsController.text != (job?.benefits ?? '');
  }

  @override
  Widget build(BuildContext context) => FlowGuard(
    isDirty: () => _isDirty,
    busy: _isSubmitting,
    listenable: Listenable.merge([
      _titleController,
      _locationController,
      _salaryController,
      _descController,
      _industryController,
      _benefitsController,
    ]),
    child: _buildPage(context),
  );

  Widget _buildPage(BuildContext context) {
    const gap = SizedBox(height: AppSpace.lg);
    return Scaffold(
      appBar: AppBar(title: const Text('Đăng / sửa tin tuyển dụng')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpace.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.isPrototypeMode) ...[
                const Align(
                  alignment: Alignment.centerLeft,
                  child: StatusPill(
                    'Bản thử nghiệm (Beta): tin được gửi lên hệ thống',
                    tone: AppTone.warning,
                  ),
                ),
                gap,
              ],
              _buildField(
                label: 'Tiêu đề vị trí',
                controller: _titleController,
                hint: 'Ví dụ: Senior UI/UX Designer',
                validator: (v) =>
                    v?.trim().isEmpty == true ? 'Vui lòng nhập tiêu đề' : null,
              ),
              gap,
              _buildField(
                label: 'Địa điểm làm việc',
                controller: _locationController,
                hint: 'Ví dụ: Đà Nẵng · Hybrid',
                validator: (v) =>
                    v?.trim().isEmpty == true ? 'Vui lòng nhập địa điểm' : null,
              ),
              gap,
              if (_categories.isNotEmpty) ...[
                DropdownButtonFormField<JobCategoryItem>(
                  key: const Key('post_job_category_dropdown'),
                  // ignore: deprecated_member_use
                  value: _selectedCategory,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Ngành nghề tuyển dụng',
                  ),
                  items: [
                    for (final category in _categories)
                      DropdownMenuItem(
                        value: category,
                        child: Text(category.name),
                      ),
                  ],
                  onChanged: (val) => setState(() => _selectedCategory = val),
                ),
                gap,
              ],
              _dropdown(
                label: 'Loại hình làm việc',
                value: _employmentType,
                items: const {
                  'Toàn thời gian': 'Toàn thời gian',
                  'Bán thời gian': 'Bán thời gian',
                  'Hợp đồng': 'Hợp đồng',
                  'Thực tập': 'Thực tập',
                },
                onChanged: (v) =>
                    setState(() => _employmentType = v ?? _employmentType),
              ),
              gap,
              _dropdown(
                label: 'Cấp độ kinh nghiệm',
                value: _experienceLevel,
                items: const {
                  'Entry': 'Mới ra trường (Entry)',
                  'Mid': 'Trung cấp (Mid)',
                  'Senior': 'Cao cấp (Senior)',
                  'Lead': 'Trưởng nhóm (Lead)',
                },
                validator: (v) => v == null ? 'Vui lòng chọn cấp độ' : null,
                onChanged: (v) =>
                    setState(() => _experienceLevel = v ?? _experienceLevel),
              ),
              gap,
              _buildField(
                label: 'Mức lương & Tiền tệ',
                controller: _salaryController,
                hint: '15.000.000 – 25.000.000 ₫ hoặc Thỏa thuận',
                validator: (v) {
                  final trimmed = v?.trim() ?? '';
                  if (trimmed.isEmpty) {
                    return 'Vui lòng nhập mức lương';
                  }
                  final parsed = PostJobParams.parseSalaryInput(trimmed);
                  if (parsed.isInvalidRange) {
                    return 'Mức lương tối đa phải lớn hơn hoặc bằng mức lương tối thiểu';
                  }
                  return null;
                },
              ),
              gap,
              _buildField(
                label: 'Mô tả công việc',
                controller: _descController,
                hint: 'Trách nhiệm công việc hằng ngày',
                maxLines: 4,
                validator: (v) =>
                    v?.trim().isEmpty == true ? 'Vui lòng nhập mô tả' : null,
              ),
              gap,
              _buildField(
                label: 'Yêu cầu ứng viên',
                controller: _industryController,
                hint: 'Kỹ năng, công cụ, kinh nghiệm...',
                maxLines: 3,
              ),
              gap,
              _buildField(
                label: 'Chế độ đãi ngộ & Phúc lợi',
                controller: _benefitsController,
                hint: 'Bảo hiểm, thưởng, ngày phép, đào tạo...',
                maxLines: 3,
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: KeyboardSafe(
        child: BottomActionBar(
          child: ElevatedButton(
            onPressed: _isSubmitting ? null : _handleSubmit,
            child: _isSubmitting
                ? const ButtonSpinner()
                : const Text('Xem trước & Xuất bản tin'),
          ),
        ),
      ),
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) => TextFormField(
    controller: controller,
    minLines: maxLines,
    maxLines: maxLines == 1 ? 1 : maxLines * 3,
    validator: validator,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      alignLabelWithHint: true,
      floatingLabelBehavior: FloatingLabelBehavior.always,
    ),
  );
}
