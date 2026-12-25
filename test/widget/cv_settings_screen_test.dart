import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_platform_mobile/core/error/save_failure.dart';
import 'package:job_platform_mobile/core/theme/app_theme.dart';
import 'package:job_platform_mobile/features/cv/domain/models/cv_model.dart';
import 'package:job_platform_mobile/features/cv/domain/repositories/cv_repository.dart';
import 'package:job_platform_mobile/features/cv/presentation/cv_settings_screen.dart';

class _FakeCvRepository implements ICvRepository {
  _FakeCvRepository({this.loadFails = false, this.saveError});

  bool loadFails;
  final String? saveError;
  Map<String, Object?>? saved;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<CvCatalog> getTemplates() async {
    if (loadFails) throw StateError('offline');
    return const CvCatalog(
      templates: [
        CvTemplate(code: 'ats-single', name: 'ATS'),
        CvTemplate(code: 'modern-two-column', name: 'Modern'),
      ],
      sections: ['experience', 'skills'],
    );
  }

  @override
  Future<void> updateConfig({
    String? templateCode,
    String? styleJson,
    List<String>? sectionOrder,
    String? locale,
    int? version,
  }) async {
    if (saveError != null) throw SaveFailure(saveError!);
    saved = {
      'templateCode': templateCode,
      'style': jsonDecode(styleJson!),
      'sectionOrder': sectionOrder,
      'locale': locale,
      'version': version,
    };
  }
}

const _cv = CvModel(
  locale: 'vi',
  fullName: 'An',
  templateCode: 'ats-single',
  sectionOrder: ['experience'],
  documentVersion: 4,
);

Future<void> _open(WidgetTester tester, ICvRepository repository) async {
  tester.view.physicalSize = const Size(1200, 4000);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme,
      home: CvSettingsScreen(repository: repository, cv: _cv),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('saves the chosen language, colour and sections', (tester) async {
    final repository = _FakeCvRepository();
    await _open(tester, repository);

    await tester.tap(find.text('Tiếng Anh'));
    await tester.tap(find.byTooltip('Đỏ rượu'));
    await tester.tap(find.byKey(const Key('cv_section_skills')));
    await tester.tap(find.byKey(const Key('cv_settings_save')));
    await tester.pumpAndSettle();

    expect(repository.saved!['locale'], 'en');
    expect(repository.saved!['sectionOrder'], ['experience', 'skills']);
    expect(repository.saved!['version'], 4);
    expect((repository.saved!['style'] as Map)['accent'], '#7A2E3A');
  });

  testWidgets('keeps the form and shows why a save failed', (tester) async {
    await _open(tester, _FakeCvRepository(saveError: 'CV đã thay đổi.'));

    await tester.tap(find.byKey(const Key('cv_settings_save')));
    await tester.pumpAndSettle();

    expect(find.text('CV đã thay đổi.'), findsOneWidget);
  });

  testWidgets('offers a retry when the templates do not load', (tester) async {
    final repository = _FakeCvRepository(loadFails: true);
    await _open(tester, repository);
    expect(find.text('Không tải được danh sách mẫu CV.'), findsOneWidget);

    repository.loadFails = false;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();

    expect(find.text('Lưu thiết lập'), findsOneWidget);
  });
}
