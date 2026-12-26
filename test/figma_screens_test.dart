import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_platform_mobile/features/recruiter/presentation/candidate_applications_screen.dart';
import 'package:job_platform_mobile/features/recruiter/presentation/post_job_screen.dart';
import 'package:job_platform_mobile/features/recruiter/presentation/recruiter_dashboard_screen.dart';
import 'package:job_platform_mobile/features/recruiter/data/repositories/mock_recruiter_repository.dart';
import 'package:job_platform_mobile/features/recruiter/presentation/recruiter_jobs_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Figma Screens Widget Tests', () {
    testWidgets('RecruiterDashboardScreen renders metrics and action tiles', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: RecruiterDashboardScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tổng quan tuyển dụng'), findsOneWidget);
      expect(find.text('Chào nhà tuyển dụng'), findsOneWidget);
      expect(find.text('Tin đang mở'), findsOneWidget);
      expect(find.text('Hồ sơ mới'), findsOneWidget);
      expect(find.text('Quản lý tin tuyển dụng'), findsOneWidget);
      expect(find.text('Đăng tin mới'), findsOneWidget);
      expect(find.text('Hồ sơ ứng viên'), findsOneWidget);
    });

    testWidgets(
      'RecruiterJobsScreen renders postings and PostJobScreen renders form',
      (tester) async {
        // Mock data is opt-in now: inject the mock repository explicitly.
        await tester.pumpWidget(
          MaterialApp(
            home: RecruiterJobsScreen(repository: MockRecruiterRepository()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Tin tuyển dụng của tôi'), findsOneWidget);
        expect(find.text('UI/UX Designer'), findsOneWidget);
        expect(find.text('Tạo tin mới'), findsOneWidget);

        await tester.pumpWidget(const MaterialApp(home: PostJobScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Đăng tin tuyển dụng'), findsOneWidget);
        expect(find.text('Tiêu đề vị trí'), findsOneWidget);
        expect(find.text('Tiếp tục'), findsOneWidget);
      },
    );

    testWidgets(
      'CandidateApplicationsScreen renders candidate reviews and status update',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: CandidateApplicationsScreen(
              repository: MockRecruiterRepository(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Hồ sơ ứng viên'), findsOneWidget);
        expect(find.text('Khoa Phạm'), findsOneWidget);
        expect(find.text('Nguyễn Minh Anh'), findsOneWidget);
        expect(find.text('Xem hồ sơ Khoa Phạm'), findsOneWidget);

        // Open detail modal
        await tester.tap(find.text('Xem hồ sơ Khoa Phạm'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('candidate_status')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('status_option_Được nhận')),
          findsOneWidget,
        );
      },
    );
  });
}
