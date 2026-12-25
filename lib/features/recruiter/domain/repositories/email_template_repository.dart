import '../models/email_template_model.dart';

/// Private recruiter email templates served by app-svc.
abstract class IEmailTemplateRepository {
  Future<List<EmailTemplateModel>> getTemplates();

  Future<EmailTemplateModel> createTemplate({
    required String name,
    required String subject,
    required String body,
  });

  Future<void> deleteTemplate(String id);
}
