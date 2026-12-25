import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_platform_mobile/core/theme/app_theme.dart';
import 'package:job_platform_mobile/features/recruiter/domain/models/email_template_model.dart';
import 'package:job_platform_mobile/features/recruiter/domain/repositories/email_template_repository.dart';
import 'package:job_platform_mobile/features/recruiter/presentation/email_templates_screen.dart';

class _FakeTemplateRepository implements IEmailTemplateRepository {
  _FakeTemplateRepository(this.templates);

  List<EmailTemplateModel> templates;
  int createCalls = 0;
  int deleteCalls = 0;

  @override
  Future<List<EmailTemplateModel>> getTemplates() async => templates;

  @override
  Future<EmailTemplateModel> createTemplate({
    required String name,
    required String subject,
    required String body,
  }) async {
    createCalls++;
    final template = EmailTemplateModel(
      id: 'new-$createCalls',
      name: name,
      subject: subject,
      body: body,
    );
    templates = [...templates, template];
    return template;
  }

  @override
  Future<void> deleteTemplate(String id) async {
    deleteCalls++;
    templates = templates.where((template) => template.id != id).toList();
  }
}

Widget _app(IEmailTemplateRepository repository) => MaterialApp(
  theme: AppTheme.lightTheme,
  home: EmailTemplatesScreen(repository: repository),
);

void main() {
  testWidgets('renders templates and creates a new one', (tester) async {
    final repository = _FakeTemplateRepository([
      const EmailTemplateModel(
        id: 't1',
        name: 'Mời phỏng vấn',
        subject: 'Mời',
        body: 'Chào bạn',
      ),
    ]);

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Mời phỏng vấn'), findsOneWidget);

    await tester.tap(find.text('Tạo mẫu mới'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('field_name')), 'Từ chối');
    await tester.enterText(
      find.byKey(const Key('field_subject')),
      'Kết quả ứng tuyển',
    );
    await tester.enterText(
      find.byKey(const Key('field_body')),
      'Cảm ơn bạn đã ứng tuyển.',
    );
    await tester.tap(find.text('Lưu mẫu'));
    await tester.pumpAndSettle();

    expect(repository.createCalls, 1);
    expect(find.text('Từ chối'), findsOneWidget);
  });

  testWidgets('deletes a template', (tester) async {
    final repository = _FakeTemplateRepository([
      const EmailTemplateModel(
        id: 't1',
        name: 'Mời phỏng vấn',
        subject: 'Mời',
        body: 'Chào bạn',
      ),
    ]);

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Xoá mẫu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xoá'));
    await tester.pumpAndSettle();

    expect(repository.deleteCalls, 1);
    expect(find.text('Mời phỏng vấn'), findsNothing);
  });

  testWidgets('shows the empty state', (tester) async {
    await tester.pumpWidget(_app(_FakeTemplateRepository([])));
    await tester.pumpAndSettle();

    expect(find.text('Chưa có mẫu email nào'), findsOneWidget);
  });

  testWidgets('filters templates by name or subject', (tester) async {
    final repository = _FakeTemplateRepository([
      const EmailTemplateModel(
        id: 't1',
        name: 'Mời phỏng vấn',
        subject: 'Mời',
        body: 'a',
      ),
      const EmailTemplateModel(
        id: 't2',
        name: 'Từ chối',
        subject: 'Kết quả',
        body: 'b',
      ),
    ]);

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    expect(find.text('Từ chối'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('email-template-search')),
      'mời',
    );
    await tester.pumpAndSettle();

    expect(find.text('Mời phỏng vấn'), findsOneWidget);
    expect(find.text('Từ chối'), findsNothing);

    await tester.enterText(
      find.byKey(const Key('email-template-search')),
      'zzz',
    );
    await tester.pumpAndSettle();

    expect(find.text('Không có mẫu phù hợp'), findsOneWidget);
  });
}
