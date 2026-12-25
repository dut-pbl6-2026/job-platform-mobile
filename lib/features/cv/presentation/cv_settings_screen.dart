import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/error/save_failure.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_parts.dart';
import '../../../core/widgets/reorder_sheet.dart';
import '../../../core/widgets/state_view.dart';
import '../domain/models/cv_model.dart';
import '../domain/repositories/cv_repository.dart';
import 'cv_labels.dart';

/// Accent colours offered for the exported CV. They are document colours, so
/// they do not follow the app theme.
const cvAccents = {
  '#133A6B': 'Xanh navy',
  '#1F5F8B': 'Xanh biển',
  '#1F6F50': 'Xanh lá đậm',
  '#7A2E3A': 'Đỏ rượu',
  '#3D3D45': 'Than chì',
};

/// Template, language, style and section order of the CV.
class CvSettingsScreen extends StatefulWidget {
  const CvSettingsScreen({
    super.key,
    required this.repository,
    required this.cv,
  });

  final ICvRepository repository;
  final CvModel cv;

  @override
  State<CvSettingsScreen> createState() => _CvSettingsScreenState();
}

class _CvSettingsScreenState extends State<CvSettingsScreen> {
  late String _template = widget.cv.templateCode;
  late String _locale = widget.cv.locale == 'en' ? 'en' : 'vi';
  late final Map<String, Object?> _style = widget.cv.style;
  late String _accent = '${_style['accent'] ?? '#133A6B'}'.toUpperCase();
  late double _fontSize = _number('fontSizePt', 10, 8, 14);
  late double _margin = _number('marginCm', 1.5, 0.5, 3);
  late List<String> _order = [...widget.cv.sectionOrder];
  CvCatalog? _catalog;
  bool _loadFailed = false;
  bool _saving = false;
  String? _error;

  double _number(String key, double fallback, double min, double max) {
    final value = _style[key];
    return value is num ? value.toDouble().clamp(min, max) : fallback;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loadFailed = false);
    try {
      final catalog = await widget.repository.getTemplates();
      if (mounted) setState(() => _catalog = catalog);
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.repository.updateConfig(
        templateCode: _template.isEmpty ? null : _template,
        locale: _locale,
        sectionOrder: _order,
        styleJson: jsonEncode({
          ..._style,
          'accent': _accent,
          'fontSizePt': _fontSize,
          'marginCm': double.parse(_margin.toStringAsFixed(1)),
        }),
        version: widget.cv.documentVersion,
      );
      if (mounted) Navigator.of(context).pop();
    } on SaveFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.message;
      });
    }
  }

  Future<void> _reorder() async {
    final ids = await showReorderSheet(
      context,
      title: 'Thứ tự các mục',
      items: [for (final key in _order) (id: key, label: cvSectionLabel(key))],
    );
    if (ids != null && mounted) setState(() => _order = ids);
  }

  @override
  Widget build(BuildContext context) {
    final catalog = _catalog;
    return Scaffold(
      appBar: AppBar(title: const Text('Tùy chỉnh CV')),
      body: catalog == null
          ? (_loadFailed
                ? StateView.error(
                    title: 'Không tải được danh sách mẫu CV.',
                    onRetry: _load,
                  )
                : const ListSkeleton(count: 3))
          : _form(catalog),
      bottomNavigationBar: catalog == null
          ? null
          : BottomActionBar(
              child: FilledButton(
                key: const Key('cv_settings_save'),
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const ButtonSpinner()
                    : const Text('Lưu thiết lập'),
              ),
            ),
    );
  }

  Widget _form(CvCatalog catalog) {
    final keys = [
      ..._order,
      for (final key in catalog.sections)
        if (!_order.contains(key)) key,
    ];
    const gap = SizedBox(height: AppSpace.md);

    return ListView(
      padding: const EdgeInsets.all(AppSpace.lg),
      children: [
        if (_error != null) ...[ErrorNote(_error!), gap],
        SectionCard(
          title: 'Mẫu CV',
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            children: [
              for (final template in catalog.templates)
                RadioListTile<String>(
                  contentPadding: EdgeInsets.zero,
                  value: template.code,
                  groupValue: _template,
                  onChanged: (value) => setState(() => _template = value!),
                  title: Text(cvTemplateLabel(template.code, template.name)),
                ),
            ],
          ),
        ),
        gap,
        SectionCard(
          title: 'Ngôn ngữ tiêu đề',
          child: SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'vi', label: Text('Tiếng Việt')),
              ButtonSegment(value: 'en', label: Text('Tiếng Anh')),
            ],
            selected: {_locale},
            onSelectionChanged: (value) =>
                setState(() => _locale = value.first),
          ),
        ),
        gap,
        SectionCard(
          title: 'Kiểu trình bày',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Màu nhấn', style: context.text.titleSmall),
              Wrap(
                children: [
                  for (final accent in cvAccents.entries)
                    IconButton(
                      tooltip: accent.value,
                      isSelected: _accent == accent.key,
                      onPressed: () => setState(() => _accent = accent.key),
                      icon: CircleAvatar(
                        radius: 14,
                        backgroundColor: Color(
                          0xFF000000 |
                              int.parse(accent.key.substring(1), radix: 16),
                        ),
                        child: _accent == accent.key
                            ? const Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    ),
                ],
              ),
              gap,
              Text(
                'Cỡ chữ: ${_fontSize.toStringAsFixed(1)} pt',
                style: context.text.titleSmall,
              ),
              Slider(
                value: _fontSize,
                min: 8,
                max: 14,
                divisions: 12,
                label: '${_fontSize.toStringAsFixed(1)} pt',
                onChanged: (value) => setState(() => _fontSize = value),
              ),
              Text(
                'Lề trang: ${_margin.toStringAsFixed(1)} cm',
                style: context.text.titleSmall,
              ),
              Slider(
                value: _margin,
                min: 0.5,
                max: 3,
                divisions: 25,
                label: '${_margin.toStringAsFixed(1)} cm',
                onChanged: (value) => setState(() => _margin = value),
              ),
            ],
          ),
        ),
        gap,
        SectionCard(
          title: 'Các mục hiển thị',
          trailing: TextButton(
            onPressed: _order.length < 2 ? null : _reorder,
            child: const Text('Sắp xếp'),
          ),
          child: Column(
            children: [
              for (final key in keys)
                SwitchListTile(
                  key: Key('cv_section_$key'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(cvSectionLabel(key)),
                  value: _order.contains(key),
                  onChanged: (show) => setState(() {
                    _order = show
                        ? [..._order, key]
                        : _order.where((k) => k != key).toList();
                  }),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
