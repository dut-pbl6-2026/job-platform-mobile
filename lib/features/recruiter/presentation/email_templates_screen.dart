import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_parts.dart';
import '../../../core/widgets/entry_form.dart';
import '../../../core/widgets/state_view.dart';
import '../data/repositories/api_email_template_repository.dart';
import '../domain/models/email_template_model.dart';
import '../domain/repositories/email_template_repository.dart';

/// Private recruiter email templates: list, create and delete.
class EmailTemplatesScreen extends StatefulWidget {
  const EmailTemplatesScreen({super.key, this.repository});

  final IEmailTemplateRepository? repository;

  @override
  State<EmailTemplatesScreen> createState() => _EmailTemplatesScreenState();
}

class _EmailTemplatesScreenState extends State<EmailTemplatesScreen> {
  late final IEmailTemplateRepository _repository =
      widget.repository ?? ApiEmailTemplateRepository();

  final TextEditingController _search = TextEditingController();

  List<EmailTemplateModel>? _templates;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final templates = await _repository.getTemplates();
      if (!mounted) return;
      setState(() {
        _templates = templates;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Không tải được mẫu email.';
        _loading = false;
      });
    }
  }

  Future<void> _create() async {
    final saved = await EntryFormScreen.open(
      context,
      title: 'Tạo mẫu email',
      submitLabel: 'Lưu mẫu',
      fields: const [
        FieldSpec('name', 'Tên mẫu', required: true, maxLength: 100),
        FieldSpec('subject', 'Tiêu đề', required: true, maxLength: 256),
        FieldSpec(
          'body',
          'Nội dung',
          kind: FieldKind.multiline,
          required: true,
          maxLength: 4000,
          hint: 'Dùng {{candidate_name}}, {{job_title}}, {{recruiter_name}}',
        ),
      ],
      onSubmit: (values) => _repository.createTemplate(
        name: '${values['name']}',
        subject: '${values['subject']}',
        body: '${values['body']}',
      ),
    );
    if (saved) await _load();
  }

  Future<void> _delete(EmailTemplateModel template) async {
    final confirmed = await confirmAction(
      context,
      title: 'Xoá mẫu "${template.name}"?',
      message: 'Mẫu email đã xoá không khôi phục được.',
      confirmLabel: 'Xoá',
      destructive: true,
    );
    if (!confirmed) return;
    try {
      await _repository.deleteTemplate(template.id);
      await _load();
    } catch (_) {
      if (mounted) showAppSnack(context, 'Không xoá được mẫu email.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Mẫu email')),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: TextField(
            key: const Key('email-template-search'),
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Tìm mẫu email',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(onRefresh: _load, child: _body()),
        ),
      ],
    ),
    bottomNavigationBar: BottomActionBar(
      child: FilledButton.icon(
        onPressed: _create,
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('Tạo mẫu mới'),
      ),
    ),
  );

  Widget _body() {
    if (_loading && _templates == null) return const ListSkeleton();
    if (_error != null && _templates == null) {
      return StateView.error(title: _error!, onRetry: _load);
    }

    final all = _templates ?? const <EmailTemplateModel>[];
    final query = _search.text.trim().toLowerCase();
    final templates = query.isEmpty
        ? all
        : all
              .where(
                (template) =>
                    template.name.toLowerCase().contains(query) ||
                    template.subject.toLowerCase().contains(query),
              )
              .toList();

    if (templates.isEmpty) {
      return StateView(
        icon: Icons.mail_outline_rounded,
        title: all.isEmpty ? 'Chưa có mẫu email nào' : 'Không có mẫu phù hợp',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: templates.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final template = templates[index];
        return Card(
          child: ListTile(
            title: Text(template.name, style: context.text.titleSmall),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(template.subject),
                const SizedBox(height: 2),
                Text(
                  template.body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: context.palette.muted),
                ),
              ],
            ),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Xoá mẫu',
              onPressed: () => _delete(template),
            ),
          ),
        );
      },
    );
  }
}
