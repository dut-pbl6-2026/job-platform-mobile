import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/save_failure.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/file_saver.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../core/widgets/app_parts.dart';
import '../../../core/widgets/entry_form.dart';
import '../../../core/widgets/state_view.dart';
import '../../profile/domain/models/profile_sections.dart';
import '../data/repositories/api_cv_repository.dart';
import '../domain/models/cv_model.dart';
import '../domain/repositories/cv_repository.dart';
import 'cv_labels.dart';
import 'cv_settings_screen.dart';

/// The candidate's CV assembled from the profile plus CV-only items
/// (CVB-02..CVB-06).
class CvScreen extends StatefulWidget {
  const CvScreen({
    super.key,
    this.repository,
    this.fileSaver = const DeviceFileSaver(),
  });

  final ICvRepository? repository;
  final IFileSaver fileSaver;

  @override
  State<CvScreen> createState() => _CvScreenState();
}

class _CvScreenState extends State<CvScreen> {
  late final ICvRepository _repository = widget.repository ?? ApiCvRepository();

  CvModel? _cv;
  String? _error;
  bool _loading = true;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final cv = await _repository.getCv();
      if (!mounted) return;
      setState(() {
        _cv = cv;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Không tải được CV.';
        _loading = false;
      });
    }
  }

  Future<void> _write(Future<void> Function() action, String success) async {
    try {
      await action();
      await _load();
      if (mounted) showAppSnack(context, success);
    } on SaveFailure catch (e) {
      if (mounted) showAppSnack(context, e.message);
    }
  }

  Future<CvSupplement?> _supplement(String id) async {
    try {
      final all = await _repository.getSupplements();
      for (final item in all) {
        if (item.id == id) return item;
      }
      if (mounted) showAppSnack(context, 'Mục này không còn tồn tại.');
      await _load();
    } catch (_) {
      if (mounted) showAppSnack(context, 'Không tải được nội dung để sửa.');
    }
    return null;
  }

  Future<void> _pickSectionAndAdd() async {
    var keys = cvSectionLabels.keys.toList();
    try {
      final catalog = await _repository.getTemplates();
      if (catalog.sections.isNotEmpty) keys = catalog.sections;
    } catch (_) {
      // The built-in keys are enough to add an item.
    }
    if (!mounted) return;
    final type = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      useSafeArea: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpace.lg),
              child: Text(
                'Thêm nội dung chỉ cho CV',
                style: context.text.titleLarge,
              ),
            ),
            for (final key in keys)
              if (key != 'summary')
                ListTile(
                  title: Text(cvSectionLabel(key)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).pop(key),
                ),
          ],
        ),
      ),
    );
    if (type != null) await _openSupplement(type);
  }

  Future<void> _openSupplement(
    String sectionType, [
    CvSupplement? existing,
  ]) async {
    final fields = supplementFields(sectionType);
    const bodyKeys = {
      'title',
      'subtitle',
      'startDate',
      'endDate',
      'isCurrent',
      'description',
      'url',
    };
    final saved = await EntryFormScreen.open(
      context,
      title: existing == null
          ? 'Thêm: ${cvSectionLabel(sectionType)}'
          : 'Sửa: ${cvSectionLabel(sectionType)}',
      fields: fields,
      initial: {...?existing?.values, ...?existing?.payload},
      onSubmit: (values) {
        final payload = {
          ...?existing?.payload,
          for (final field in fields)
            if (!bodyKeys.contains(field.key))
              field.key: values[field.key]?.toString() ?? '',
        }..removeWhere((_, value) => value.isEmpty);
        final body = <String, Object?>{
          ...?existing?.values,
          for (final entry in values.entries)
            if (bodyKeys.contains(entry.key)) entry.key: entry.value,
          'isCurrent':
              values['isCurrent'] ?? existing?.values['isCurrent'] ?? false,
          'sectionType': sectionType,
          'payloadJson': payload.isEmpty ? null : jsonEncode(payload),
        };
        return existing == null
            ? _repository.createSupplement(body)
            : _repository.updateSupplement(existing.id, body);
      },
    );
    if (saved && mounted) {
      await _load();
      if (mounted) showAppSnack(context, 'Đã lưu nội dung CV.');
    }
  }

  Future<void> _edit(CvEntry entry) async {
    final supplement = await _supplement(entry.id);
    if (supplement != null && mounted) {
      await _openSupplement(supplement.sectionType, supplement);
    }
  }

  Future<void> _delete(CvEntry entry) async {
    final confirmed = await confirmAction(
      context,
      title: 'Xóa khỏi CV?',
      message: '"${entry.title}" chỉ có trong CV và sẽ bị xóa hẳn.',
      confirmLabel: 'Xóa',
    );
    if (!confirmed || !mounted) return;
    await _write(
      () => _repository.deleteSupplement(entry.id),
      'Đã xóa nội dung.',
    );
  }

  Future<void> _openSettings() async {
    final cv = _cv;
    if (cv == null) return;
    await Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        builder: (_) => CvSettingsScreen(repository: _repository, cv: cv),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _export() async {
    final format = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: AppSpace.sm),
            for (final (value, title, subtitle, icon) in const [
              (
                'pdf',
                'PDF',
                'Để gửi nhà tuyển dụng',
                Icons.picture_as_pdf_outlined,
              ),
              (
                'markdown',
                'Markdown',
                'Văn bản dễ chỉnh sửa',
                Icons.notes_rounded,
              ),
              (
                'json',
                'JSON',
                'Dữ liệu có cấu trúc',
                Icons.data_object_rounded,
              ),
            ])
              ListTile(
                key: Key('export_$value'),
                leading: Icon(icon),
                title: Text(title),
                subtitle: Text(subtitle),
                onTap: () => Navigator.of(context).pop(value),
              ),
            const SizedBox(height: AppSpace.sm),
          ],
        ),
      ),
    );
    if (format == null || !mounted) return;
    setState(() => _exporting = true);
    try {
      final file = await _repository.export(format);
      final saved = await widget.fileSaver.save(file.name, file.bytes);
      if (saved && mounted) showAppSnack(context, 'Đã lưu ${file.name}');
    } on SaveFailure catch (e) {
      if (mounted) showAppSnack(context, e.message);
    } catch (_) {
      if (mounted) showAppSnack(context, 'Không lưu được tệp trên thiết bị.');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cv = _cv;
    return Scaffold(
      appBar: AppBar(
        title: const Text('CV của tôi'),
        actions: [
          if (cv != null)
            IconButton(
              key: const Key('cv_add'),
              tooltip: 'Thêm nội dung cho CV',
              icon: const Icon(Icons.add_rounded),
              onPressed: _pickSectionAndAdd,
            ),
        ],
      ),
      body: _body(),
      bottomNavigationBar: cv == null
          ? null
          : BottomActionBar(
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('cv_settings'),
                      onPressed: _openSettings,
                      icon: const Icon(Icons.tune_rounded, size: 18),
                      label: const Text('Tùy chỉnh'),
                    ),
                  ),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    child: FilledButton.icon(
                      key: const Key('cv_export'),
                      onPressed: _exporting ? null : _export,
                      icon: _exporting
                          ? const ButtonSpinner()
                          : const Icon(Icons.download_rounded, size: 18),
                      label: const Text('Xuất CV'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _body() {
    if (_loading && _cv == null) return const ListSkeleton();

    final cv = _cv;
    if (cv == null) {
      return StateView.error(
        title: _error ?? 'Không tải được CV.',
        onRetry: _load,
      );
    }

    if (cv.sections.isEmpty && cv.fullName.isEmpty) {
      return StateView(
        icon: Icons.description_outlined,
        title: 'Chưa có nội dung CV',
        message: 'CV được dựng từ hồ sơ của bạn. Hãy cập nhật hồ sơ trước.',
        action: FilledButton(
          onPressed: () async {
            await context.push(AppRoutes.profile);
            if (mounted) await _load();
          },
          child: const Text('Cập nhật hồ sơ'),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpace.lg),
        children: [
          if (_error != null) ...[
            ErrorNote(_error!),
            const SizedBox(height: AppSpace.md),
          ],
          _header(cv),
          for (final section in cv.sections) ...[
            const SizedBox(height: AppSpace.md),
            SectionCard(
              title: section.title,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < section.items.length; i++) ...[
                    if (i > 0) const Divider(height: AppSpace.xl),
                    _item(section, section.items[i], cv.locale),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _header(CvModel cv) {
    final template = cvTemplateLabel(cv.templateCode, cv.templateName);
    final language = cv.locale == 'en' ? 'Tiếng Anh' : 'Tiếng Việt';
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            cv.fullName.isEmpty ? 'CV của tôi' : cv.fullName,
            style: context.text.headlineSmall,
          ),
          if (cv.headline != null)
            Text(
              cv.headline!,
              style: context.text.bodyMedium?.copyWith(
                color: context.palette.muted,
              ),
            ),
          if (cv.phone != null ||
              cv.address != null ||
              cv.dateOfBirth != null) ...[
            const SizedBox(height: AppSpace.sm),
            Wrap(
              spacing: AppSpace.lg,
              runSpacing: AppSpace.xs,
              children: [
                if (cv.phone != null) MetaText(Icons.phone_outlined, cv.phone!),
                if (cv.address != null)
                  MetaText(Icons.location_on_outlined, cv.address!),
                if (cv.dateOfBirth != null)
                  MetaText(
                    Icons.cake_outlined,
                    FormatUtils.formatIsoText(cv.dateOfBirth!),
                  ),
              ],
            ),
          ],
          const Divider(height: AppSpace.xl),
          Text(
            [if (template.isNotEmpty) template, language].join(' · '),
            style: context.text.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _item(CvSection section, CvEntry item, String locale) {
    String day(String key) {
      final value = item.meta[key] ?? '';
      return value.isEmpty ? '' : FormatUtils.formatIsoText(value);
    }

    final subtitle = section.type == 'languages'
        ? languageLevels[item.subtitle ?? item.meta['level']] ?? item.subtitle
        : item.subtitle;
    final years = item.meta['yearsOfExperience'];
    final facts = [
      formatPeriod(
        item.startDate ?? '',
        item.endDate ?? '',
        isCurrent: item.isCurrent,
      ),
      if (day('issuedOn').isNotEmpty) 'Cấp ngày ${day('issuedOn')}',
      if (day('expiresOn').isNotEmpty) 'Hết hạn ${day('expiresOn')}',
      day('awardedOn'),
      if (years != null && years != '0') '$years năm kinh nghiệm',
      if (item.meta['grade'] != null) 'Xếp loại ${item.meta['grade']}',
      if (item.meta['credentialId'] != null) 'Mã ${item.meta['credentialId']}',
      if (item.meta['doi'] != null) 'DOI ${item.meta['doi']}',
    ].where((v) => v.isNotEmpty).join(' · ');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (item.title.isNotEmpty)
                Text(item.title, style: context.text.titleSmall),
              if (subtitle?.isNotEmpty == true)
                Text(subtitle!, style: context.text.bodyMedium),
              if (facts.isNotEmpty) Text(facts, style: context.text.bodySmall),
              if (item.description != null) ...[
                const SizedBox(height: AppSpace.xs),
                Text(item.description!, style: context.text.bodySmall),
              ],
              if (item.url != null)
                Text(
                  item.url!,
                  style: context.text.bodySmall?.copyWith(
                    color: context.palette.accent,
                  ),
                ),
              if (item.isSupplement) ...[
                const SizedBox(height: AppSpace.sm),
                const StatusPill('Chỉ trong CV', tone: AppTone.warning),
              ],
            ],
          ),
        ),
        if (item.isSupplement)
          PopupMenuButton<String>(
            key: Key('cv_item_menu_${item.id}'),
            tooltip: 'Tùy chọn ${item.title}',
            onSelected: (action) {
              switch (action) {
                case 'edit':
                  _edit(item);
                case 'promote':
                  _write(
                    () => _repository.promoteSupplement(item.id),
                    'Đã lưu vào hồ sơ.',
                  );
                case 'delete':
                  _delete(item);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'edit', child: Text('Chỉnh sửa')),
              PopupMenuItem(value: 'promote', child: Text('Lưu vào hồ sơ')),
              PopupMenuItem(value: 'delete', child: Text('Xóa')),
            ],
          ),
      ],
    );
  }
}
