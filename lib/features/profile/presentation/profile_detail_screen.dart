import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/save_failure.dart';
import '../../../core/router/app_router.dart';
import '../../../core/session/auth_session.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../core/widgets/app_parts.dart';
import '../../../core/widgets/entry_form.dart';
import '../../../core/widgets/reorder_sheet.dart';
import '../../../core/widgets/state_view.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../auth/domain/models/user_model.dart';
import '../data/repositories/api_profile_repository.dart';
import '../domain/models/profile_model.dart';
import '../domain/models/profile_sections.dart';
import '../domain/repositories/profile_repository.dart';
import 'widgets/add_skill_screen.dart';
import 'widgets/edit_profile_dialog.dart';
import 'widgets/profile_parts.dart';

/// The signed-in user's profile: personal details and every profile section
/// (PROFILE-01, MOB-01-05).
class ProfileDetailScreen extends StatefulWidget {
  final IProfileRepository? profileRepository;

  const ProfileDetailScreen({super.key, this.profileRepository});

  @override
  State<ProfileDetailScreen> createState() => _ProfileDetailScreenState();
}

class _ProfileDetailScreenState extends State<ProfileDetailScreen> {
  late final IProfileRepository _repository;
  ProfileModel? _profile;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _repository = widget.profileRepository ?? ApiProfileRepository();
    _fetchProfile();
  }

  Future<void> _fetchProfile() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final p = await _repository.getOrCreateProfile();
      if (mounted) {
        setState(() {
          _profile = p;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Không thể tải hồ sơ cá nhân. Vui lòng thử lại.';
          _isLoading = false;
        });
      }
    }
  }

  /// Re-reads the profile after a change without blanking the page.
  Future<void> _reload() async {
    try {
      final p = await _repository.getOrCreateProfile();
      if (mounted) setState(() => _profile = p);
    } catch (_) {
      if (mounted) {
        showAppSnack(context, 'Đã lưu nhưng chưa tải lại được hồ sơ.');
      }
    }
  }

  /// Runs a repository write and reports how it ended.
  Future<void> _write(
    Future<Object?> Function() action, {
    required String success,
    required String failure,
  }) async {
    try {
      await action();
      await _reload();
      if (mounted) showAppSnack(context, success);
    } on SaveFailure catch (e) {
      if (mounted) showAppSnack(context, e.message);
    } catch (_) {
      if (mounted) showAppSnack(context, failure);
    }
  }

  Future<void> _openForm({
    required String title,
    required List<FieldSpec> fields,
    required Future<Object?> Function(Map<String, Object?> values) save,
    required String failure,
    Map<String, Object?> initial = const {},
  }) async {
    final saved = await EntryFormScreen.open(
      context,
      title: title,
      fields: fields,
      initial: initial,
      onSubmit: (values) async {
        try {
          await save(values);
        } on SaveFailure {
          rethrow;
        } catch (_) {
          throw SaveFailure(failure);
        }
      },
    );
    if (saved && mounted) {
      await _reload();
      if (mounted) showAppSnack(context, 'Đã lưu hồ sơ.');
    }
  }

  Future<void> _delete(String what, Future<void> Function() action) async {
    final confirmed = await confirmAction(
      context,
      title: 'Xóa $what?',
      message: 'Thao tác này không thể hoàn tác.',
      confirmLabel: 'Xóa',
    );
    if (!confirmed || !mounted) return;
    await _write(
      action,
      success: 'Đã xóa $what.',
      failure: 'Không thể xóa $what. Vui lòng thử lại.',
    );
  }

  void _openEditProfile() {
    final profile = _profile;
    if (profile == null) return;
    showDialog<void>(
      context: context,
      useSafeArea: false,
      builder: (context) => EditProfileDialog(
        profile: profile,
        onSave: (updated) => _write(
          () => _repository.updateProfile(updated),
          success: 'Đã cập nhật thông tin hồ sơ.',
          failure: 'Không thể cập nhật thông tin hồ sơ. Vui lòng thử lại.',
        ),
      ),
    );
  }

  void _openAddSkill() {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (context) => AddSkillScreen(
          onAdd: (skill) => _write(
            () => _repository.addSkill(skill),
            success: 'Đã thêm kỹ năng.',
            failure: 'Không thể thêm kỹ năng mới. Vui lòng thử lại.',
          ),
        ),
      ),
    );
  }

  void _openExperience([WorkExperienceModel? existing]) {
    _openForm(
      title: existing == null ? 'Thêm kinh nghiệm' : 'Sửa kinh nghiệm',
      failure: 'Không thể lưu kinh nghiệm làm việc. Vui lòng thử lại.',
      initial: existing == null
          ? const {}
          : {
              'title': existing.title,
              'company': existing.company,
              'startDate': FormatUtils.formatIsoDateOnly(existing.startDate),
              'endDate': existing.endDate == null
                  ? null
                  : FormatUtils.formatIsoDateOnly(existing.endDate!),
              'isCurrent': existing.isCurrent,
              'description': existing.description,
            },
      fields: const [
        FieldSpec('title', 'Chức danh', required: true),
        FieldSpec('company', 'Công ty', required: true),
        FieldSpec(
          'startDate',
          'Ngày bắt đầu',
          kind: FieldKind.date,
          required: true,
        ),
        FieldSpec('endDate', 'Ngày kết thúc', kind: FieldKind.date),
        FieldSpec('isCurrent', 'Đang làm việc tại đây', kind: FieldKind.toggle),
        FieldSpec('description', 'Mô tả công việc', kind: FieldKind.multiline),
      ],
      save: (values) {
        final entry = WorkExperienceModel(
          id: existing?.id ?? '',
          title: values['title'] as String,
          company: values['company'] as String,
          startDate: DateTime.parse(values['startDate'] as String),
          endDate: DateTime.tryParse(values['endDate'] as String? ?? ''),
          isCurrent: values['isCurrent'] == true,
          description: values['description'] as String?,
        );
        return existing == null
            ? _repository.addExperience(entry)
            : _repository.updateExperience(entry);
      },
    );
  }

  void _openEducation([EducationModel? existing]) {
    _openForm(
      title: existing == null ? 'Thêm học vấn' : 'Sửa học vấn',
      failure: 'Không thể lưu thông tin học vấn. Vui lòng thử lại.',
      initial: existing == null
          ? const {}
          : {
              'institution': existing.institution,
              'degree': existing.degree,
              'field': existing.field,
              'startDate': FormatUtils.formatIsoDateOnly(existing.startDate),
              'endDate': existing.endDate == null
                  ? null
                  : FormatUtils.formatIsoDateOnly(existing.endDate!),
              'grade': existing.grade,
              'description': existing.description,
            },
      fields: const [
        FieldSpec('institution', 'Trường / cơ sở đào tạo', required: true),
        FieldSpec('degree', 'Bằng cấp', required: true),
        FieldSpec('field', 'Chuyên ngành', required: true),
        FieldSpec(
          'startDate',
          'Ngày bắt đầu',
          kind: FieldKind.date,
          required: true,
        ),
        FieldSpec('endDate', 'Ngày tốt nghiệp', kind: FieldKind.date),
        FieldSpec('grade', 'Xếp loại / GPA'),
        FieldSpec(
          'description',
          'Mô tả',
          kind: FieldKind.multiline,
          maxLength: 2000,
        ),
      ],
      save: (values) {
        final entry = EducationModel(
          id: existing?.id ?? '',
          institution: values['institution'] as String,
          degree: values['degree'] as String,
          field: values['field'] as String,
          startDate: DateTime.parse(values['startDate'] as String),
          endDate: DateTime.tryParse(values['endDate'] as String? ?? ''),
          grade: values['grade'] as String?,
          description: values['description'] as String?,
        );
        return existing == null
            ? _repository.addEducation(entry)
            : _repository.updateEducation(entry);
      },
    );
  }

  void _openItem(ProfileSectionType type, [ProfileEntry? existing]) {
    _openForm(
      title: existing == null ? 'Thêm ${type.noun}' : 'Sửa ${type.noun}',
      fields: type.fields,
      initial: existing?.values ?? const {},
      failure: 'Không lưu được hồ sơ. Vui lòng thử lại.',
      save: (values) => existing == null
          ? _repository.createItem(type.path, values)
          : _repository.updateItem(type.path, existing.id, values),
    );
  }

  void _openCustomSection([ProfileEntry? existing]) {
    _openForm(
      title: existing == null ? 'Thêm mục tùy chỉnh' : 'Đổi tên mục',
      fields: customSectionFields,
      initial: existing?.values ?? const {},
      failure: 'Không lưu được hồ sơ. Vui lòng thử lại.',
      save: (values) => existing == null
          ? _repository.createItem(customSectionsPath, values)
          : _repository.updateItem(customSectionsPath, existing.id, values),
    );
  }

  Future<void> _reorder(
    String path,
    String title,
    List<ProfileEntry> items,
    String Function(ProfileEntry) label,
  ) async {
    final ids = await showReorderSheet(
      context,
      title: title,
      items: [for (final item in items) (id: item.id, label: label(item))],
    );
    if (ids == null || !mounted) return;
    await _write(
      () => _repository.reorderItems(path, ids),
      success: 'Đã lưu thứ tự.',
      failure: 'Không lưu được thứ tự. Vui lòng thử lại.',
    );
  }

  Future<void> _copyLink(String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) showAppSnack(context, 'Đã sao chép liên kết.');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Hồ sơ cá nhân'),
      actions: [
        IconButton(
          icon: const Icon(Icons.edit_outlined),
          tooltip: 'Chỉnh sửa hồ sơ',
          onPressed: _profile != null ? _openEditProfile : null,
        ),
      ],
    ),
    body: _buildBody(),
  );

  Widget _buildBody() {
    if (_isLoading) return const ListSkeleton();

    final profile = _profile;
    if (_errorMessage != null || profile == null) {
      return StateView.error(
        title: _errorMessage ?? 'Không thể tải hồ sơ.',
        onRetry: _fetchProfile,
      );
    }

    final filled = [
      for (final type in profileSectionTypes)
        if (profile.section(type.key).isNotEmpty) type,
    ];
    final custom = profile.section(customSectionsKey);
    const gap = SizedBox(height: AppSpace.md);

    return RefreshIndicator(
      onRefresh: _fetchProfile,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(profile),
            if (AuthSession.instance.resolvedRole == UserRole.user) ...[
              gap,
              _shortcuts(),
            ],
            if (profile.completionPercentage < 100) ...[
              gap,
              _completion(profile),
            ],
            if (profile.summary?.isNotEmpty == true) ...[
              gap,
              SectionCard(
                title: 'Giới thiệu bản thân',
                child: Text(profile.summary!, style: context.text.bodyMedium),
              ),
            ],
            gap,
            _skills(profile),
            gap,
            _experiences(profile),
            gap,
            _educations(profile),
            for (final type in filled) ...[
              gap,
              _optionalSection(type, profile.section(type.key)),
            ],
            for (final section in custom) ...[gap, _customSection(section)],
            gap,
            _addSections(profile, custom),
          ],
        ),
      ),
    );
  }

  Widget _header(ProfileModel profile) => SectionCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            UserAvatar(
              name: profile.fullName,
              imageUrl: profile.avatarUrl,
              radius: 30,
            ),
            const SizedBox(width: AppSpace.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(profile.fullName, style: context.text.headlineSmall),
                  if (profile.headline?.isNotEmpty == true)
                    Text(
                      profile.headline!,
                      style: context.text.bodyMedium?.copyWith(
                        color: context.palette.muted,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (profile.phone != null ||
            profile.address != null ||
            profile.dateOfBirth != null) ...[
          const Divider(height: AppSpace.xl),
          if (profile.phone != null)
            InfoRow(icon: Icons.phone_outlined, value: profile.phone!),
          if (profile.address != null)
            InfoRow(icon: Icons.location_on_outlined, value: profile.address!),
          if (profile.dateOfBirth != null)
            InfoRow(
              icon: Icons.cake_outlined,
              value:
                  'Ngày sinh: ${FormatUtils.formatDate(profile.dateOfBirth!)}',
            ),
        ],
      ],
    ),
  );

  Widget _shortcuts() => Card(
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        ListTile(
          leading: const Icon(Icons.description_outlined),
          title: const Text('CV của tôi'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.push(AppRoutes.cv),
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.send_outlined),
          title: const Text('Lịch sử ứng tuyển'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.go(AppRoutes.applications),
        ),
      ],
    ),
  );

  Widget _completion(ProfileModel profile) {
    final percent = profile.completionPercentage;
    final missing = [
      if ((profile.phone ?? '').isEmpty) 'số điện thoại',
      if ((profile.address ?? '').isEmpty) 'địa chỉ',
      if ((profile.headline ?? '').isEmpty) 'chức danh',
      if ((profile.summary ?? '').isEmpty) 'phần giới thiệu',
      if (profile.skills.isEmpty) 'kỹ năng',
      if (profile.experiences.isEmpty) 'kinh nghiệm',
      if (profile.educations.isEmpty) 'học vấn',
    ];
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Độ hoàn thiện hồ sơ',
                  style: context.text.titleSmall,
                ),
              ),
              Text('$percent%', style: context.text.titleSmall),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: percent / 100, minHeight: 6),
          ),
          if (missing.isNotEmpty) ...[
            const SizedBox(height: AppSpace.sm),
            Text(
              'Còn thiếu: ${missing.join(', ')}.',
              style: context.text.bodySmall,
            ),
          ],
        ],
      ),
    );
  }

  Widget _skills(ProfileModel profile) => ProfileSectionCard(
    title: 'Kỹ năng chuyên môn (${profile.skills.length})',
    onAdd: _openAddSkill,
    emptyText: 'Chưa có kỹ năng nào.',
    children: [
      if (profile.skills.isNotEmpty)
        Wrap(
          spacing: AppSpace.sm,
          children: [
            for (final skill in profile.skills)
              InputChip(
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(skill.name, overflow: TextOverflow.ellipsis),
                    ),
                    if (skill.yearsOfExperience > 0)
                      Text(
                        ' · ${skill.yearsOfExperience} năm',
                        style: context.text.bodySmall,
                      ),
                  ],
                ),
                deleteButtonTooltipMessage: 'Xóa kỹ năng ${skill.name}',
                onDeleted: () =>
                    _delete('kỹ năng', () => _repository.deleteSkill(skill.id)),
              ),
          ],
        ),
    ],
  );

  Widget _experiences(ProfileModel profile) => ProfileSectionCard(
    title: 'Kinh nghiệm làm việc (${profile.experiences.length})',
    onAdd: _openExperience,
    emptyText: 'Chưa có kinh nghiệm làm việc nào.',
    children: [
      for (final item in profile.experiences)
        ProfileEntryTile(
          title: item.title,
          subtitle: item.company,
          period: item.formattedPeriod,
          description: item.description,
          onEdit: () => _openExperience(item),
          onDelete: () => _delete(
            'kinh nghiệm',
            () => _repository.deleteExperience(item.id),
          ),
        ),
    ],
  );

  Widget _educations(ProfileModel profile) => ProfileSectionCard(
    title: 'Học vấn & Bằng cấp (${profile.educations.length})',
    onAdd: _openEducation,
    emptyText: 'Chưa có thông tin học vấn.',
    children: [
      for (final item in profile.educations)
        ProfileEntryTile(
          title: item.institution,
          subtitle: [
            item.degree,
            item.field,
          ].where((v) => v.isNotEmpty).join(' · '),
          period: [
            item.formattedPeriod,
            if ((item.grade ?? '').isNotEmpty) item.grade!,
          ].join(' · '),
          description: item.description,
          onEdit: () => _openEducation(item),
          onDelete: () =>
              _delete('học vấn', () => _repository.deleteEducation(item.id)),
        ),
    ],
  );

  List<Widget> _items(ProfileSectionType type, List<ProfileEntry> items) => [
    for (final item in items)
      ProfileEntryTile(
        title: item.text(type.primary),
        subtitle: type.subtitleOf(item),
        period: type.dateOf(item),
        description: item.text('description'),
        link: type.url == null ? null : item.text(type.url!),
        onCopyLink: _copyLink,
        onEdit: () => _openItem(type, item),
        onDelete: () => _delete(
          type.noun,
          () => _repository.deleteItem(type.path, item.id),
        ),
      ),
  ];

  Widget _optionalSection(ProfileSectionType type, List<ProfileEntry> items) =>
      ProfileSectionCard(
        title: '${type.title} (${items.length})',
        onAdd: () => _openItem(type),
        onReorder: items.length < 2
            ? null
            : () => _reorder(
                type.path,
                'Sắp xếp ${type.title.toLowerCase()}',
                items,
                (item) => item.text(type.primary),
              ),
        children: _items(type, items),
      );

  Widget _customSection(ProfileEntry section) {
    final type = customSectionType(section);
    return ProfileSectionCard(
      title: type.title,
      onAdd: () => _openItem(type),
      onReorder: section.entries.length < 2
          ? null
          : () => _reorder(
              type.path,
              'Sắp xếp ${type.title}',
              section.entries,
              (item) => item.text('title'),
            ),
      onRename: () => _openCustomSection(section),
      onRemove: () => _delete(
        'mục "${type.title}"',
        () => _repository.deleteItem(customSectionsPath, section.id),
      ),
      emptyText: 'Chưa có nội dung trong mục này.',
      children: _items(type, section.entries),
    );
  }

  Widget _addSections(ProfileModel profile, List<ProfileEntry> custom) =>
      SectionCard(
        title: 'Bổ sung hồ sơ',
        child: Wrap(
          spacing: AppSpace.sm,
          children: [
            for (final type in profileSectionTypes)
              if (profile.section(type.key).isEmpty)
                ActionChip(
                  key: Key('add_section_${type.key}'),
                  avatar: Icon(type.icon, size: 18),
                  label: Text(type.title),
                  onPressed: () => _openItem(type),
                ),
            ActionChip(
              key: const Key('add_custom_section'),
              avatar: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Mục tùy chỉnh'),
              onPressed: _openCustomSection,
            ),
            if (custom.length > 1)
              ActionChip(
                avatar: const Icon(Icons.swap_vert_rounded, size: 18),
                label: const Text('Sắp xếp mục tùy chỉnh'),
                onPressed: () => _reorder(
                  customSectionsPath,
                  'Sắp xếp mục tùy chỉnh',
                  custom,
                  (item) => item.text('title'),
                ),
              ),
          ],
        ),
      );
}
