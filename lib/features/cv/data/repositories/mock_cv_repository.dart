import 'dart:convert';

import '../../domain/models/cv_model.dart';
import '../../domain/repositories/cv_repository.dart';

/// Offline demo CV (enabled only with ENABLE_MOCKS).
class MockCvRepository implements ICvRepository {
  @override
  Future<CvModel> getCv() async => const CvModel(
    locale: 'vi',
    fullName: 'Nguyễn Văn An',
    headline: 'Kỹ sư phần mềm Backend',
    templateCode: 'ats-single',
    sectionOrder: ['experience', 'skills'],
    sections: [
      CvSection(
        type: 'experience',
        title: 'Kinh nghiệm làm việc',
        items: [
          CvEntry(
            id: 'e1',
            source: 'profile',
            title: 'Kỹ sư Backend',
            subtitle: 'Công ty Acme',
            startDate: '2022-03-01',
            isCurrent: true,
            description: 'Xây dựng API .NET cho nền tảng tuyển dụng.',
          ),
        ],
      ),
      CvSection(
        type: 'skills',
        title: 'Kỹ năng',
        items: [
          CvEntry(id: 's1', source: 'profile', title: 'C#'),
          CvEntry(id: 's2', source: 'supplement', title: 'Rust'),
        ],
      ),
    ],
  );

  @override
  Future<CvCatalog> getTemplates() async => const CvCatalog(
    templates: [CvTemplate(code: 'ats-single', name: 'ATS')],
    sections: ['experience', 'education', 'skills'],
  );

  @override
  Future<void> updateConfig({
    String? templateCode,
    String? styleJson,
    List<String>? sectionOrder,
    String? locale,
    int? version,
  }) async {}

  @override
  Future<List<CvSupplement>> getSupplements() async => const [
    CvSupplement(id: 's2', sectionType: 'skills', values: {'title': 'Rust'}),
  ];

  @override
  Future<void> createSupplement(Map<String, Object?> body) async {}

  @override
  Future<void> updateSupplement(String id, Map<String, Object?> body) async {}

  @override
  Future<void> deleteSupplement(String id) async {}

  @override
  Future<void> promoteSupplement(String id) async {}

  @override
  Future<CvFile> export(String format) async => CvFile(
    name: 'cv.json',
    bytes: utf8.encode(jsonEncode({'format': format})),
  );
}
