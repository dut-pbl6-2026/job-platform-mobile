import '../../domain/models/email_template_model.dart';
import '../../domain/repositories/email_template_repository.dart';

/// Offline demo templates (enabled only with ENABLE_MOCKS).
class MockEmailTemplateRepository implements IEmailTemplateRepository {
  final List<EmailTemplateModel> _templates = [
    const EmailTemplateModel(
      id: 'tpl-001',
      name: 'Mời phỏng vấn',
      subject: 'Mời phỏng vấn vị trí {{job_title}}',
      body: 'Chào {{candidate_name}},\n\nChúng tôi mời bạn phỏng vấn…',
    ),
  ];

  @override
  Future<List<EmailTemplateModel>> getTemplates() async =>
      List.unmodifiable(_templates);

  @override
  Future<EmailTemplateModel> createTemplate({
    required String name,
    required String subject,
    required String body,
  }) async {
    final template = EmailTemplateModel(
      id: 'local-${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      subject: subject,
      body: body,
    );
    _templates.add(template);
    return template;
  }

  @override
  Future<void> deleteTemplate(String id) async {
    _templates.removeWhere((template) => template.id == id);
  }
}
