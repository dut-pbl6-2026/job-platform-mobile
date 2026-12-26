import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_platform_mobile/core/services/file_picker_service.dart';
import 'package:job_platform_mobile/core/theme/app_theme.dart';
import 'package:job_platform_mobile/features/applications/data/repositories/mock_application_repository.dart';
import 'package:job_platform_mobile/features/applications/domain/repositories/application_repository.dart';
import 'package:job_platform_mobile/features/applications/presentation/apply_job_screen.dart';
import 'package:job_platform_mobile/features/applications/domain/models/application_model.dart';

import '../support/fake_cv_repository.dart';

/// Records what was actually sent.
class _Recording implements IApplicationRepository {
  final _inner = MockApplicationRepository()..clear();
  ApplyJobParams? sent;

  @override
  Future<bool> hasApplied(String jobId) => _inner.hasApplied(jobId);

  @override
  Future<ApplicationModel> applyJob(ApplyJobParams params) {
    sent = params;
    return _inner.applyJob(params);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Recording applications;

  setUp(() => applications = _Recording());

  Future<void> open(WidgetTester tester, FakeCvRepository cv) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: ApplyJobScreen(
          jobId: 'job-cv',
          jobTitle: 'Flutter Developer',
          companyName: 'Vialo',
          applicationRepository: applications,
          cvPickerService: MockCvPickerService(),
          cvRepository: cv,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final primary = find.byKey(const Key('apply_primary'));
  bool enabled(WidgetTester tester) =>
      tester.widget<ElevatedButton>(primary).onPressed != null;
  Future<void> next(WidgetTester tester) async {
    await tester.tap(primary);
    await tester.pumpAndSettle();
  }

  testWidgets('the builder CV is preselected and its PDF is sent', (
    tester,
  ) async {
    final cv = FakeCvRepository();
    await open(tester, cv);
    expect(enabled(tester), isTrue);
    expect(find.text('Chọn file CV từ thiết bị'), findsNothing);

    await next(tester);
    await next(tester);
    expect(find.text('CV của tôi'), findsOneWidget);
    expect(find.textContaining('PDF từ trình tạo'), findsOneWidget);

    await tester.tap(primary);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(applications.sent!.cvFileName, 'cv-20261226.pdf');
    expect(applications.sent!.cvBytes, hasLength(2048));
    expect(cv.exports, 1);
  });

  testWidgets('an empty builder CV offers to create one, not to send it', (
    tester,
  ) async {
    final cv = FakeCvRepository(empty: true);
    await open(tester, cv);

    expect(find.text('Tạo CV'), findsOneWidget);
    expect(find.text('Chọn file CV từ thiết bị'), findsOneWidget);
    expect(enabled(tester), isFalse);
    expect(cv.exports, 0);
  });

  testWidgets('a failed render keeps upload usable', (tester) async {
    await open(tester, FakeCvRepository(failExport: true));
    await next(tester);

    expect(find.textContaining('Chưa tạo được PDF'), findsOneWidget);
    expect(find.text('Bước 1/3 · CV'), findsOneWidget);
    await tester.tap(find.byKey(const Key('cv_source_upload')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chọn file CV từ thiết bị'));
    await tester.pumpAndSettle();
    await next(tester);
    expect(find.text('Bước 2/3 · Thư giới thiệu'), findsOneWidget);
  });

  testWidgets('a rendered PDF over 5MB is refused', (tester) async {
    await open(tester, FakeCvRepository(size: 6 * 1024 * 1024));
    await next(tester);

    expect(find.textContaining('vượt quá giới hạn 5MB'), findsOneWidget);
    expect(find.text('Bước 1/3 · CV'), findsOneWidget);
  });

  testWidgets('preview and edit return to the flow as it was', (tester) async {
    await open(tester, FakeCvRepository());

    await tester.tap(find.byKey(const Key('cv_preview')));
    await tester.pumpAndSettle();
    expect(find.text('Xem trước CV'), findsOneWidget);
    expect(find.text('Kỹ sư Backend'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await next(tester);
    await tester.enterText(find.byType(TextField), 'Thư của tôi');
    await tester.pumpAndSettle();
    await next(tester);
    await tester.tap(find.byTooltip('Đổi CV'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cv_edit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('cv_export')), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await next(tester);
    expect(find.text('Thư của tôi'), findsOneWidget);
  });
}
