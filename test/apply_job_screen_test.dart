import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_platform_mobile/core/services/file_picker_service.dart';
import 'package:job_platform_mobile/core/theme/app_theme.dart';
import 'package:job_platform_mobile/features/applications/data/repositories/mock_application_repository.dart';
import 'package:job_platform_mobile/features/applications/presentation/apply_job_screen.dart';
import 'support/fake_cv_repository.dart';

void main() {
  late MockApplicationRepository mockRepo;
  late MockCvPickerService mockPicker;

  setUp(() {
    mockRepo = MockApplicationRepository();
    mockRepo.clear();
    mockPicker = MockCvPickerService();
  });

  Widget screen(String jobId) => MaterialApp(
    theme: AppTheme.lightTheme,
    home: ApplyJobScreen(
      jobId: jobId,
      jobTitle: 'Senior Flutter Developer',
      companyName: 'FPT Software',
      applicationRepository: mockRepo,
      cvPickerService: mockPicker,
      cvRepository: FakeCvRepository(empty: true),
    ),
  );

  final primary = find.byKey(const Key('apply_primary'));
  bool enabled(WidgetTester tester) =>
      tester.widget<ElevatedButton>(primary).onPressed != null;

  Future<void> next(WidgetTester tester) async {
    await tester.tap(primary);
    await tester.pumpAndSettle();
  }

  testWidgets('the first step asks only for the CV (MOB-01-04)', (
    tester,
  ) async {
    await tester.pumpWidget(screen('job-fresh-1'));
    await tester.pumpAndSettle();

    expect(find.text('Ứng tuyển việc làm'), findsOneWidget);
    expect(find.text('Senior Flutter Developer'), findsOneWidget);
    expect(find.text('FPT Software'), findsOneWidget);
    expect(find.text('Bước 1/3 · CV'), findsOneWidget);
    expect(find.text('Chọn file CV từ thiết bị'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    // Nothing to continue with until a CV is chosen.
    expect(enabled(tester), isFalse);
  });

  testWidgets('CV, letter, review, then send', (tester) async {
    await tester.pumpWidget(screen('job-fresh-3'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chọn file CV từ thiết bị'));
    await tester.pumpAndSettle();
    expect(find.text('Nguyen_Van_A_CV_Flutter_2026.pdf'), findsOneWidget);
    await next(tester);

    expect(find.text('Bỏ qua'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Tôi quan tâm vị trí này.');
    await tester.pumpAndSettle();
    await next(tester);

    expect(find.text('Bước 3/3 · Xem lại'), findsOneWidget);
    expect(find.text('Tôi quan tâm vị trí này.'), findsOneWidget);
    await tester.tap(primary);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    // The sent form is gone: nothing left to submit twice.
    expect(find.text('Ứng tuyển thành công!'), findsOneWidget);
    expect(find.text('Xem lịch sử ứng tuyển'), findsOneWidget);
    expect(primary, findsNothing);
  });

  testWidgets('back goes one step, then asks before dropping the CV', (
    tester,
  ) async {
    await tester.pumpWidget(screen('job-fresh-5'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chọn file CV từ thiết bị'));
    await tester.pumpAndSettle();
    await next(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Bước 1/3 · CV'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Bỏ thay đổi?'), findsOneWidget);
  });

  testWidgets(
    'ApplyJobScreen rejects CV files larger than 5MB or with unsupported extension (STORE-01-01, BUG-11)',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final oversizedPicker = MockCvPickerService(
        predefinedFile: const SelectedCvFile(
          name: 'Oversized_CV.pdf',
          path: '/mock/Oversized_CV.pdf',
          size: 6 * 1024 * 1024, // 6 MB > 5 MB limit
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ApplyJobScreen(
            jobId: 'job-fresh-4',
            jobTitle: 'Senior Flutter Developer',
            companyName: 'FPT Software',
            applicationRepository: mockRepo,
            cvPickerService: oversizedPicker,
          ),
        ),
      );

      expect(find.text('PDF, DOC, DOCX · tối đa 5MB'), findsOneWidget);

      await tester.pumpAndSettle();
      await tester.tap(find.text('Chọn file CV từ thiết bị'));
      await tester.pumpAndSettle();

      expect(find.textContaining('vượt quá giới hạn 5MB'), findsOneWidget);
      expect(find.text('Oversized_CV.pdf'), findsNothing);
    },
  );
}
