import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/file_picker_service.dart';
import '../../../core/session/auth_session.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_content.dart';
import '../../../core/widgets/app_parts.dart';
import '../../../core/widgets/flow_parts.dart';
import '../../../core/widgets/state_view.dart';
import '../data/repositories/api_application_repository.dart';
import '../../profile/data/repositories/api_profile_repository.dart';
import '../../profile/domain/repositories/profile_repository.dart';
import '../domain/models/application_model.dart';
import '../domain/repositories/application_repository.dart';

/// Screen for applying to a job with CV upload and cover letter (MOB-01-04, APP-01-01)
class ApplyJobScreen extends StatefulWidget {
  final String jobId;
  final String jobTitle;
  final String companyName;
  final String? companyLogo;
  final IApplicationRepository? applicationRepository;
  final ICvPickerService? cvPickerService;
  final IProfileRepository? profileRepository;

  const ApplyJobScreen({
    super.key,
    required this.jobId,
    required this.jobTitle,
    required this.companyName,
    this.companyLogo,
    this.applicationRepository,
    this.cvPickerService,
    this.profileRepository,
  });

  @override
  State<ApplyJobScreen> createState() => _ApplyJobScreenState();
}

class _ApplyJobScreenState extends State<ApplyJobScreen> {
  late final IApplicationRepository _repository;
  late final ICvPickerService _cvPicker;
  late final IProfileRepository? _profileRepository;

  final TextEditingController _coverLetterController = TextEditingController();
  SelectedCvFile? _selectedFile;
  bool _isSubmitting = false;
  double? _uploadProgress;
  String? _errorMessage;

  /// 0: CV, 1: cover letter, 2: review and send.
  int _step = 0;
  bool _sent = false;
  bool _alreadyApplied = false;

  String? _candidateName;
  String? _candidateEmail;
  String? _candidatePhone;

  @override
  void initState() {
    super.initState();
    _repository = widget.applicationRepository ?? ApiApplicationRepository();
    _cvPicker = widget.cvPickerService ?? const DeviceCvPickerService();
    _profileRepository =
        widget.profileRepository ??
        (widget.applicationRepository != null
            ? null
            : (AuthSession.instance.isAuthenticated
                  ? ApiProfileRepository()
                  : null));

    final user = AuthSession.instance.currentUser;
    _candidateName = user?.name;
    _candidateEmail = user?.email;
    _loadProfileContact();
    _checkApplied();
  }

  /// A deep link can open this screen for a job that was already applied to.
  Future<void> _checkApplied() async {
    try {
      final applied = await _repository.hasApplied(widget.jobId);
      if (mounted && applied && !_sent) setState(() => _alreadyApplied = true);
    } catch (_) {
      // Unknown: the server still refuses a second application.
    }
  }

  Future<void> _loadProfileContact() async {
    final repo = _profileRepository;
    if (repo == null) return;
    try {
      final profile = await repo.getMyProfile();
      if (mounted) {
        setState(() {
          if (_candidateName == null || _candidateName!.isEmpty) {
            _candidateName = profile.fullName;
          }
          if (profile.phone != null && profile.phone!.isNotEmpty) {
            _candidatePhone = profile.phone;
          }
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _coverLetterController.dispose();
    super.dispose();
  }

  String? _validateCvFile(SelectedCvFile file) {
    if (!file.isValidCvFormat) {
      return 'Định dạng file không được hỗ trợ. Vui lòng chọn tệp PDF, DOC hoặc DOCX.';
    }
    if (file.size <= 0) {
      return 'File CV trống hoặc không hợp lệ. Vui lòng chọn tệp khác.';
    }
    if (!file.isWithinSizeLimit) {
      return 'Dung lượng file CV vượt quá giới hạn 5MB (${file.formattedSize}). Vui lòng chọn tệp nhỏ hơn 5MB.';
    }
    final hasReadableData =
        (file.bytes != null && file.bytes!.isNotEmpty) ||
        (file.path != null && file.path!.isNotEmpty);
    if (!hasReadableData) {
      return 'Không thể đọc dữ liệu file CV từ thiết bị. Vui lòng chọn lại.';
    }
    return null;
  }

  Future<void> _handlePickCv() async {
    try {
      final file = await _cvPicker.pickCvFile();
      if (file != null && mounted) {
        final validationError = _validateCvFile(file);
        if (validationError != null) {
          setState(() {
            _selectedFile = null;
            _errorMessage = validationError;
          });
          return;
        }
        setState(() {
          _selectedFile = file;
          _errorMessage = null;
        });
      }
    } catch (_) {
      if (mounted) {
        showAppSnack(
          context,
          'Không thể chọn file CV lúc này. Vui lòng thử lại.',
        );
      }
    }
  }

  Future<void> _handleSubmit() async {
    if (_selectedFile == null) {
      setState(() {
        _errorMessage = 'Vui lòng tải lên file CV (PDF, DOC, DOCX) của bạn.';
      });
      return;
    }

    final fileError = _validateCvFile(_selectedFile!);
    if (fileError != null) {
      setState(() {
        _errorMessage = fileError;
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _uploadProgress = 0.0;
      _errorMessage = null;
    });

    try {
      final params = ApplyJobParams(
        jobId: widget.jobId,
        jobTitle: widget.jobTitle,
        companyName: widget.companyName,
        companyLogo: widget.companyLogo,
        coverLetter: _coverLetterController.text.trim(),
        cvFileName: _selectedFile!.name,
        cvFilePath: _selectedFile!.path,
        cvFileSize: _selectedFile!.size,
        cvBytes: _selectedFile!.bytes,
        onUploadProgress: (sent, total) {
          if (mounted && total > 0) {
            setState(() {
              _uploadProgress = (sent / total).clamp(0.0, 1.0);
            });
          }
        },
      );

      await _repository.applyJob(params);

      if (!mounted) return;
      // The form is replaced, so Back leaves the flow instead of reopening it.
      setState(() => _sent = true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (e is ApplicationRepositoryException) {
          _errorMessage = e.message;
        } else {
          final cleaned = e.toString().replaceFirst('Exception: ', '').trim();
          _errorMessage =
              cleaned.isNotEmpty && !cleaned.contains('DioException')
              ? cleaned
              : 'Đã có lỗi xảy ra khi nộp hồ sơ. Vui lòng thử lại.';
        }
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _uploadProgress = null;
        });
      }
    }
  }

  static const _stepNames = ['CV', 'Thư giới thiệu', 'Xem lại'];

  bool get _hasLetter => _coverLetterController.text.trim().isNotEmpty;

  void _goTo(int step) {
    FocusScope.of(context).unfocus();
    setState(() {
      _step = step;
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_sent || _alreadyApplied) return _buildDone(context);
    return FlowGuard(
      isDirty: () => _selectedFile != null || _hasLetter,
      busy: _isSubmitting,
      listenable: _coverLetterController,
      previousStep: _step == 0 ? null : () => _goTo(_step - 1),
      child: _buildFlow(context),
    );
  }

  Widget _buildFlow(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final content = switch (_step) {
      0 => _cvStep(context),
      1 => _letterStep(),
      _ => _reviewStep(context),
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Ứng tuyển việc làm')),
      body: SafeArea(
        child: AppContent(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpace.md),
              StepProgress(step: _step, total: 3, label: _stepNames[_step]),
              const SizedBox(height: AppSpace.md),
              Expanded(
                // The letter fills what is left above the keyboard.
                child: _step == 1
                    ? content
                    : SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (!keyboard) ...[
                              _jobHeader(context),
                              const SizedBox(height: AppSpace.md),
                            ],
                            content,
                          ],
                        ),
                      ),
              ),
              const SizedBox(height: AppSpace.sm),
            ],
          ),
        ),
      ),
      bottomNavigationBar: KeyboardSafe(
        child: BottomActionBar(child: _buildActions(context)),
      ),
    );
  }

  Widget _buildActions(BuildContext context) {
    const gap = SizedBox(height: AppSpace.md);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_step == 2 && _errorMessage != null) ...[
          ErrorNote(_errorMessage!),
          gap,
        ],
        if (_isSubmitting && _uploadProgress != null) ...[
          LinearProgressIndicator(
            value: _uploadProgress! > 0 ? _uploadProgress : null,
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            _uploadProgress! > 0
                ? 'Đang tải lên CV... ${(_uploadProgress! * 100).round()}%'
                : 'Đang gửi hồ sơ ứng tuyển...',
            style: context.text.bodySmall,
          ),
          gap,
        ],
        ListenableBuilder(
          listenable: _coverLetterController,
          builder: (context, _) => ElevatedButton(
            key: const Key('apply_primary'),
            onPressed: switch (_step) {
              0 => _selectedFile == null ? null : () => _goTo(1),
              1 => () => _goTo(2),
              _ => _isSubmitting ? null : _handleSubmit,
            },
            child: _isSubmitting
                ? const ButtonSpinner()
                : Text(switch (_step) {
                    0 => 'Tiếp tục',
                    1 => _hasLetter ? 'Tiếp tục' : 'Bỏ qua',
                    _ => 'Nộp hồ sơ ứng tuyển',
                  }),
          ),
        ),
      ],
    );
  }

  Widget _jobHeader(BuildContext context) => Row(
    children: [
      CompanyMark(name: widget.companyName, logoUrl: widget.companyLogo),
      const SizedBox(width: AppSpace.md),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.jobTitle,
              style: context.text.titleMedium,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            Text(widget.companyName, style: context.text.bodySmall),
          ],
        ),
      ),
    ],
  );

  Widget _cvStep(BuildContext context) {
    final file = _selectedFile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (file == null)
          SectionCard(
            child: Column(
              children: [
                Icon(
                  Icons.upload_file_outlined,
                  size: 40,
                  color: context.palette.accent,
                ),
                const SizedBox(height: AppSpace.sm),
                Text(
                  'PDF, DOC, DOCX · tối đa 5MB',
                  style: context.text.bodySmall,
                ),
                const SizedBox(height: AppSpace.md),
                OutlinedButton(
                  onPressed: _handlePickCv,
                  child: const Text('Chọn file CV từ thiết bị'),
                ),
              ],
            ),
          )
        else
          SectionCard(
            child: _fileRow(context, file, [
              IconButton(
                icon: const Icon(Icons.refresh_rounded),
                tooltip: 'Đổi file khác',
                onPressed: _handlePickCv,
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded),
                tooltip: 'Xóa file',
                onPressed: () => setState(() => _selectedFile = null),
              ),
            ]),
          ),
        if (_errorMessage != null) ...[
          const SizedBox(height: AppSpace.md),
          ErrorNote(_errorMessage!),
        ],
      ],
    );
  }

  Widget _fileRow(
    BuildContext context,
    SelectedCvFile file,
    List<Widget> actions,
  ) => Row(
    children: [
      Icon(Icons.task_outlined, color: context.palette.success.ink),
      const SizedBox(width: AppSpace.md),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              file.name,
              style: context.text.titleSmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(file.formattedSize, style: context.text.bodySmall),
          ],
        ),
      ),
      ...actions,
    ],
  );

  Widget _letterStep() => TextField(
    controller: _coverLetterController,
    expands: true,
    maxLines: null,
    maxLength: 4000,
    textAlignVertical: TextAlignVertical.top,
    decoration: const InputDecoration(
      labelText: 'Thư giới thiệu (không bắt buộc)',
      hintText: 'Xin chào, tôi quan tâm đến vị trí này vì...',
      floatingLabelBehavior: FloatingLabelBehavior.always,
      alignLabelWithHint: true,
    ),
  );

  Widget _reviewStep(BuildContext context) {
    final file = _selectedFile!;
    final contact = [
      for (final (icon, value) in [
        (Icons.person_outline_rounded, _candidateName),
        (Icons.email_outlined, _candidateEmail),
        (Icons.phone_outlined, _candidatePhone),
      ])
        if (value != null && value.isNotEmpty) (icon, value),
    ];
    Widget edit(int step, String tooltip) => IconButton(
      tooltip: tooltip,
      icon: const Icon(Icons.edit_outlined, size: 20),
      onPressed: _isSubmitting ? null : () => _goTo(step),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionCard(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: _fileRow(context, file, [edit(0, 'Đổi CV')]),
        ),
        // Only what the profile holds: empty placeholders say nothing.
        if (contact.isNotEmpty) ...[
          const SizedBox(height: AppSpace.sm),
          SectionCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                for (final (icon, value) in contact)
                  InfoRow(icon: icon, value: value),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpace.sm),
        SectionCard(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _hasLetter
                      ? _coverLetterController.text.trim()
                      : 'Không kèm thư giới thiệu',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: _hasLetter
                      ? context.text.bodyMedium
                      : context.text.bodySmall,
                ),
              ),
              edit(1, 'Sửa thư giới thiệu'),
            ],
          ),
        ),
      ],
    );
  }

  /// The one screen after sending (or instead of a second application).
  Widget _buildDone(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Đóng',
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).maybePop(true),
        ),
      ),
      body: StateView(
        icon: Icons.check_circle_rounded,
        tone: AppTone.success,
        title: _sent ? 'Ứng tuyển thành công!' : 'Bạn đã ứng tuyển vị trí này',
        message: '${widget.jobTitle} · ${widget.companyName}',
      ),
      bottomNavigationBar: BottomActionBar(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton(
              onPressed: router == null
                  ? () => Navigator.of(context).maybePop(true)
                  // `go`, not `push`: Back must never return to the sent form.
                  : () => router.go(AppRoutes.applications),
              child: const Text('Xem lịch sử ứng tuyển'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).maybePop(true),
              child: const Text('Quay lại việc làm'),
            ),
          ],
        ),
      ),
    );
  }
}
