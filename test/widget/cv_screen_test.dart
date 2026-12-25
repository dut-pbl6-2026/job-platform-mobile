import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_platform_mobile/core/theme/app_theme.dart';
import 'package:job_platform_mobile/features/cv/domain/models/cv_model.dart';
import 'package:job_platform_mobile/features/cv/domain/repositories/cv_repository.dart';
import 'package:job_platform_mobile/features/cv/presentation/cv_screen.dart';

class _FakeCvRepository implements ICvRepository {
  _FakeCvRepository(this.cv, {this.fail = false});

  final CvModel cv;
  final bool fail;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<CvModel> getCv() async {
    if (fail) throw StateError('offline');
    return cv;
  }
}

Widget _app(ICvRepository repository) => MaterialApp(
  theme: AppTheme.lightTheme,
  home: CvScreen(repository: repository),
);

const _cv = CvModel(
  locale: 'vi',
  fullName: 'Nguyễn Văn An',
  headline: 'Backend Engineer',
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
          description: 'Xây dựng API .NET.',
        ),
      ],
    ),
    CvSection(
      type: 'skills',
      title: 'Kỹ năng',
      items: [CvEntry(id: 's1', source: 'supplement', title: 'Rust')],
    ),
  ],
);

void main() {
  testWidgets('renders the CV header and sections', (tester) async {
    await tester.pumpWidget(_app(_FakeCvRepository(_cv)));
    await tester.pumpAndSettle();

    expect(find.text('Nguyễn Văn An'), findsOneWidget);
    expect(find.text('Backend Engineer'), findsOneWidget);
    expect(find.text('Kinh nghiệm làm việc'), findsOneWidget);
    expect(find.text('Kỹ sư Backend'), findsOneWidget);
    expect(find.text('Công ty Acme'), findsOneWidget);
    expect(find.text('Chỉ trong CV'), findsOneWidget);
  });

  testWidgets('shows the empty state', (tester) async {
    await tester.pumpWidget(
      _app(_FakeCvRepository(const CvModel(locale: 'vi', fullName: ''))),
    );
    await tester.pumpAndSettle();

    expect(find.text('Chưa có nội dung CV'), findsOneWidget);
  });

  testWidgets('shows the error state with a retry action', (tester) async {
    await tester.pumpWidget(
      _app(
        _FakeCvRepository(
          const CvModel(locale: 'vi', fullName: 'x'),
          fail: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Không tải được CV.'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
  });
}
