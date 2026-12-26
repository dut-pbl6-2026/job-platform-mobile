import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/file_picker_service.dart';
import '../../../core/session/auth_session.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_parts.dart';
import '../../../core/widgets/flow_parts.dart';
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

      setState(() => _isSubmitting = false);

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          icon: Icon(
            Icons.check_circle_rounded,
            color: dialogContext.palette.success.ink,
            size: 40,
          ),
          title: const Text('Ứng tuyển thành công!'),
          content: Text(
            'Hồ sơ của bạn đã được gửi đến nhà tuyển dụng ${widget.companyName}.',
            textAlign: TextAlign.center,
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                Navigator.of(context).pop();
              },
              child: const Text('Quay lại việc làm'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                // `go`, not `push`: Back must never return to the sent form.
                context.go(AppRoutes.applications);
              },
              child: const Text('Xem lịch sử ứng tuyển'),
            ),
          ],
        ),
      );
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

  String _or(String? value) =>
      value == null || value.isEmpty ? 'Chưa cập nhật' : value;

  @override
  Widget build(BuildContext context) => FlowGuard(
    isDirty: () =>
        _selectedFile != null || _coverLetterController.text.trim().isNotEmpty,
    busy: _isSubmitting,
    listenable: _coverLetterController,
    child: _buildPage(context),
  );

  Widget _buildPage(BuildContext context) {
    const gap = SizedBox(height: AppSpace.md);
    final file = _selectedFile;

    return Scaffold(
      appBar: AppBar(title: const Text('Ứng tuyển việc làm')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.lg),
        children: [
          Row(
            children: [
              CompanyMark(
                name: widget.companyName,
                logoUrl: widget.companyLogo,
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.jobTitle, style: context.text.titleMedium),
                    Text(widget.companyName, style: context.text.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          gap,
          SectionCard(
            title: 'Tải lên hồ sơ CV *',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Hỗ trợ định dạng PDF, DOC, DOCX (Dung lượng tối đa 5MB)',
                  style: context.text.bodySmall,
                ),
                const SizedBox(height: AppSpace.sm),
                if (file == null)
                  OutlinedButton.icon(
                    onPressed: _handlePickCv,
                    icon: const Icon(Icons.upload_file_outlined),
                    label: const Text('Chọn file CV từ thiết bị'),
                  )
                else
                  Row(
                    children: [
                      Icon(
                        Icons.task_outlined,
                        color: context.palette.success.ink,
                      ),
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
                            Text(
                              file.formattedSize,
                              style: context.text.bodySmall,
                            ),
                          ],
                        ),
                      ),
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
                    ],
                  ),
              ],
            ),
          ),
          gap,
          SectionCard(
            title: 'Thông tin liên hệ ứng viên',
            child: Column(
              children: [
                InfoRow(
                  icon: Icons.person_outline_rounded,
                  value: _or(_candidateName),
                ),
                InfoRow(
                  icon: Icons.email_outlined,
                  value: _or(_candidateEmail),
                ),
                InfoRow(
                  icon: Icons.phone_outlined,
                  value: _or(_candidatePhone),
                ),
              ],
            ),
          ),
          gap,
          TextField(
            controller: _coverLetterController,
            minLines: 5,
            maxLines: 10,
            maxLength: 4000,
            decoration: const InputDecoration(
              labelText: 'Thư giới thiệu (Cover letter)',
              hintText: 'Xin chào, tôi quan tâm đến vị trí này vì...',
              floatingLabelBehavior: FloatingLabelBehavior.always,
              alignLabelWithHint: true,
            ),
          ),
        ],
      ),
      bottomNavigationBar: KeyboardSafe(
        child: BottomActionBar(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_errorMessage != null) ...[ErrorNote(_errorMessage!), gap],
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
              ElevatedButton(
                onPressed: _isSubmitting ? null : _handleSubmit,
                child: _isSubmitting
                    ? const ButtonSpinner()
                    : const Text('Nộp hồ sơ ứng tuyển'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
