import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../error/save_failure.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart';
import 'app_parts.dart';
import 'flow_parts.dart';

enum FieldKind { text, multiline, url, number, date, toggle, choice }

/// One input of an [EntryFormScreen]. Dates are `yyyy-MM-dd` strings.
class FieldSpec {
  const FieldSpec(
    this.key,
    this.label, {
    this.kind = FieldKind.text,
    this.required = false,
    this.maxLength,
    this.choices = const {},
    this.hint,
  });

  final String key;
  final String label;
  final FieldKind kind;
  final bool required;
  final int? maxLength;

  /// Value to label, for [FieldKind.choice].
  final Map<String, String> choices;
  final String? hint;
}

/// Full-screen add/edit form. It stays open while [onSubmit] runs and keeps the
/// input when the server rejects it. Pops `true` after a successful save.
class EntryFormScreen extends StatefulWidget {
  const EntryFormScreen({
    super.key,
    required this.title,
    required this.fields,
    required this.onSubmit,
    this.initial = const {},
    this.submitLabel = 'Lưu',
  });

  final String title;
  final List<FieldSpec> fields;
  final Map<String, Object?> initial;
  final String submitLabel;

  /// Receives every field of [fields]; throw [SaveFailure] to report a problem.
  final Future<void> Function(Map<String, Object?> values) onSubmit;

  static Future<bool> open(
    BuildContext context, {
    required String title,
    required List<FieldSpec> fields,
    required Future<void> Function(Map<String, Object?> values) onSubmit,
    Map<String, Object?> initial = const {},
    String submitLabel = 'Lưu',
  }) async {
    final saved = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => EntryFormScreen(
          title: title,
          fields: fields,
          initial: initial,
          submitLabel: submitLabel,
          onSubmit: onSubmit,
        ),
      ),
    );
    return saved ?? false;
  }

  @override
  State<EntryFormScreen> createState() => _EntryFormScreenState();
}

class _EntryFormScreenState extends State<EntryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, Object?> _values = {};
  Map<String, String> _serverErrors = const {};
  String? _error;
  bool _saving = false;
  bool _submitted = false;
  late final Map<String, Object?> _initialValues;

  bool get _hasCurrentToggle => widget.fields.any((f) => f.key == 'isCurrent');

  @override
  void initState() {
    super.initState();
    for (final field in widget.fields) {
      final value = widget.initial[field.key];
      switch (field.kind) {
        case FieldKind.toggle:
          _values[field.key] = value == true;
        case FieldKind.date:
          final text = value?.toString() ?? '';
          _values[field.key] = text.length >= 10 ? text.substring(0, 10) : null;
        case FieldKind.choice:
          final text = value?.toString();
          _values[field.key] = field.choices.containsKey(text) ? text : null;
        default:
          _controllers[field.key] = TextEditingController(
            text: value?.toString() ?? '',
          );
      }
    }
    _initialValues = _collect();
  }

  bool get _isDirty => !mapEquals(_collect(), _initialValues);

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Map<String, Object?> _collect() => {
    for (final field in widget.fields)
      field.key: switch (field.kind) {
        FieldKind.toggle || FieldKind.choice => _values[field.key],
        FieldKind.date =>
          field.key == 'endDate' && _values['isCurrent'] == true
              ? null
              : _values[field.key],
        _ => _nullIfBlank(_controllers[field.key]!.text),
      },
  };

  static String? _nullIfBlank(String text) =>
      text.trim().isEmpty ? null : text.trim();

  String? _validate(FieldSpec field, String? raw) {
    final text = raw?.trim() ?? '';
    if (text.isEmpty) {
      return field.required
          ? 'Vui lòng nhập ${field.label.toLowerCase()}'
          : null;
    }
    if (field.maxLength != null && text.length > field.maxLength!) {
      return 'Tối đa ${field.maxLength} ký tự';
    }
    if (field.kind == FieldKind.url) {
      final uri = Uri.tryParse(text);
      if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
        return 'Nhập liên kết bắt đầu bằng https://';
      }
    }
    if (field.kind == FieldKind.number && int.tryParse(text) == null) {
      return 'Nhập một số nguyên';
    }
    return null;
  }

  String? _validateDate(FieldSpec field) {
    final value = _values[field.key] as String?;
    if (value == null) {
      return field.required
          ? 'Vui lòng chọn ${field.label.toLowerCase()}'
          : null;
    }
    if (field.key == 'endDate') {
      final start = _values['startDate'] as String?;
      if (start != null && value.compareTo(start) < 0) {
        return 'Phải sau ngày bắt đầu';
      }
    }
    return null;
  }

  Future<void> _submit() async {
    setState(() {
      _serverErrors = const {};
      _error = null;
      _submitted = true;
    });
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.onSubmit(_collect());
      if (mounted) Navigator.of(context).pop(true);
    } on SaveFailure catch (failure) {
      if (!mounted) return;
      final known = {for (final f in widget.fields) f.key.toLowerCase()};
      final unplaced = [
        for (final entry in failure.fields.entries)
          if (!known.contains(entry.key)) entry.value,
      ];
      setState(() {
        _saving = false;
        _serverErrors = failure.fields;
        _error = unplaced.isNotEmpty
            ? unplaced.join('\n')
            : (failure.fields.isEmpty ? failure.message : null);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Không lưu được. Vui lòng thử lại.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => FlowGuard(
    isDirty: () => _isDirty,
    busy: _saving,
    listenable: Listenable.merge(_controllers.values),
    child: _buildPage(context),
  );

  Widget _buildPage(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.title),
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
            if (_error != null) ...[
              ErrorNote(_error!),
              const SizedBox(height: AppSpace.lg),
            ],
            for (final field in widget.fields) ...[
              _buildField(field),
              const SizedBox(height: AppSpace.lg),
            ],
          ],
        ),
      ),
    ),
    bottomNavigationBar: KeyboardSafe(
      child: BottomActionBar(
        child: ElevatedButton(
          key: const Key('entry_form_submit'),
          onPressed: _saving ? null : _submit,
          child: _saving ? const ButtonSpinner() : Text(widget.submitLabel),
        ),
      ),
    ),
  );

  Widget _buildField(FieldSpec field) {
    final label = field.required ? '${field.label} *' : field.label;
    final serverError = _serverErrors[field.key.toLowerCase()];

    switch (field.kind) {
      case FieldKind.toggle:
        return SwitchListTile(
          key: Key('field_${field.key}'),
          contentPadding: EdgeInsets.zero,
          title: Text(field.label),
          value: _values[field.key] == true,
          onChanged: (value) => setState(() => _values[field.key] = value),
        );
      case FieldKind.choice:
        return DropdownButtonFormField<String>(
          key: Key('field_${field.key}'),
          value: _values[field.key] as String?,
          isExpanded: true,
          decoration: InputDecoration(labelText: label, errorText: serverError),
          items: [
            for (final choice in field.choices.entries)
              DropdownMenuItem(value: choice.key, child: Text(choice.value)),
          ],
          validator: (value) => field.required && value == null
              ? 'Vui lòng chọn ${field.label.toLowerCase()}'
              : null,
          onChanged: (value) => _values[field.key] = value,
        );
      case FieldKind.date:
        final disabled =
            field.key == 'endDate' &&
            _hasCurrentToggle &&
            _values['isCurrent'] == true;
        return FormField<String>(
          key: Key('field_${field.key}'),
          validator: (_) => disabled ? null : _validateDate(field),
          builder: (state) {
            final value = _values[field.key] as String?;
            return InkWell(
              borderRadius: BorderRadius.circular(AppRadius.control),
              onTap: disabled ? null : () => _pickDate(field),
              child: InputDecorator(
                isEmpty: value == null || disabled,
                decoration: InputDecoration(
                  labelText: label,
                  enabled: !disabled,
                  errorText: state.errorText ?? serverError,
                  suffixIcon: value != null && !field.required && !disabled
                      ? IconButton(
                          tooltip: 'Xóa ${field.label.toLowerCase()}',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () =>
                              setState(() => _values[field.key] = null),
                        )
                      : const Icon(Icons.calendar_today_outlined),
                ),
                child: value == null || disabled
                    ? null
                    : Text(FormatUtils.formatIsoText(value)),
              ),
            );
          },
        );
      default:
        return TextFormField(
          key: Key('field_${field.key}'),
          controller: _controllers[field.key],
          minLines: field.kind == FieldKind.multiline ? 4 : 1,
          maxLines: field.kind == FieldKind.multiline ? 8 : 1,
          maxLength: field.kind == FieldKind.multiline ? field.maxLength : null,
          keyboardType: switch (field.kind) {
            FieldKind.url => TextInputType.url,
            FieldKind.number => TextInputType.number,
            FieldKind.multiline => TextInputType.multiline,
            _ => TextInputType.text,
          },
          decoration: InputDecoration(
            labelText: label,
            hintText:
                field.hint ?? (field.kind == FieldKind.url ? 'https://' : null),
            errorText: serverError,
            errorMaxLines: 3,
            alignLabelWithHint: true,
          ),
          validator: (value) => _validate(field, value),
        );
    }
  }

  Future<void> _pickDate(FieldSpec field) async {
    final current = DateTime.tryParse(_values[field.key] as String? ?? '');
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(1950),
      lastDate: DateTime(DateTime.now().year + 20),
    );
    if (picked != null && mounted) {
      setState(
        () => _values[field.key] = FormatUtils.formatIsoDateOnly(picked),
      );
    }
  }
}
