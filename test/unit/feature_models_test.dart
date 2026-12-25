import 'package:flutter_test/flutter_test.dart';
import 'package:job_platform_mobile/features/cv/domain/models/cv_model.dart';
import 'package:job_platform_mobile/features/interviews/domain/models/interview_model.dart';
import 'package:job_platform_mobile/features/recruiter/domain/models/email_template_model.dart';
import 'package:job_platform_mobile/features/recruiter/domain/models/pipeline_stage.dart';

void main() {
  group('CvModel', () {
    test('parses personal data and sections', () {
      final cv = CvModel.fromJson({
        'locale': 'en',
        'personal': {'fullName': 'An', 'headline': 'Dev'},
        'sections': [
          {
            'type': 'skills',
            'title': 'Skills',
            'items': [
              {'id': 's1', 'source': 'supplement', 'title': 'Rust'},
            ],
          },
        ],
      });

      expect(cv.locale, 'en');
      expect(cv.fullName, 'An');
      expect(cv.headline, 'Dev');
      expect(cv.sections.single.title, 'Skills');
      expect(cv.sections.single.items.single.isSupplement, isTrue);
    });

    test('tolerates missing fields', () {
      final cv = CvModel.fromJson({});

      expect(cv.locale, 'vi');
      expect(cv.fullName, '');
      expect(cv.sections, isEmpty);
    });
  });

  group('InterviewModel', () {
    test('parses and derives upcoming, cancelled and end time', () {
      final future = InterviewModel.fromJson({
        'id': 'i1',
        'jobTitle': 'Dev',
        'startsAtUtc': DateTime.now()
            .add(const Duration(days: 1))
            .toUtc()
            .toIso8601String(),
        'durationMinutes': 45,
      });

      expect(future.isUpcoming, isTrue);
      expect(future.endsAt!.difference(future.startsAtUtc!).inMinutes, 45);

      final cancelled = InterviewModel.fromJson({
        'id': 'i2',
        'status': 'cancelled',
      });

      expect(cancelled.isCancelled, isTrue);
      expect(cancelled.isUpcoming, isFalse);
    });
  });

  group('EmailTemplateModel', () {
    test('parses the app-svc shape', () {
      final template = EmailTemplateModel.fromJson({
        'id': 't1',
        'name': 'Mời phỏng vấn',
        'subject': 'Mời bạn phỏng vấn',
        'body': 'Chào bạn,',
      });

      expect(template.id, 't1');
      expect(template.name, 'Mời phỏng vấn');
      expect(template.subject, 'Mời bạn phỏng vấn');
      expect(template.body, 'Chào bạn,');
    });

    test('tolerates missing fields', () {
      final template = EmailTemplateModel.fromJson({});

      expect(template.id, '');
      expect(template.name, '');
      expect(template.subject, '');
      expect(template.body, '');
    });
  });

  group('PipelineStageModel', () {
    test('parses the app-svc shape', () {
      final stage = PipelineStageModel.fromJson({
        'id': 's1',
        'jobId': 'j1',
        'name': 'Sàng lọc',
        'sortOrder': 2,
        'kind': 'Hired',
      });

      expect(stage.id, 's1');
      expect(stage.name, 'Sàng lọc');
      expect(stage.sortOrder, 2);
      expect(stage.kind, 'Hired');
    });
  });
}
