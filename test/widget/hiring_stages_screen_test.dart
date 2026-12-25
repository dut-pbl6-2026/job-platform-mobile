import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_platform_mobile/core/theme/app_theme.dart';
import 'package:job_platform_mobile/features/recruiter/domain/models/pipeline_stage.dart';
import 'package:job_platform_mobile/features/recruiter/domain/repositories/pipeline_stage_repository.dart';
import 'package:job_platform_mobile/features/recruiter/presentation/hiring_stages_screen.dart';

class _FakeStageRepository implements IPipelineStageRepository {
  _FakeStageRepository(this.stages);

  List<PipelineStageModel> stages;
  int createCalls = 0;
  int deleteCalls = 0;
  int updateCalls = 0;

  @override
  Future<List<PipelineStageModel>> getStages(String jobId) async => stages;

  @override
  Future<PipelineStageModel> createStage(
    String jobId,
    String name,
    String kind,
  ) async {
    createCalls++;
    final stage = PipelineStageModel(
      id: 'new-$createCalls',
      jobId: jobId,
      name: name,
      kind: kind,
      sortOrder: stages.length,
    );
    stages = [...stages, stage];
    return stage;
  }

  @override
  Future<PipelineStageModel> updateStage(
    String stageId, {
    String? name,
    String? kind,
    int? sortOrder,
  }) async {
    updateCalls++;
    final current = stages.firstWhere((stage) => stage.id == stageId);
    final updated = PipelineStageModel(
      id: current.id,
      jobId: current.jobId,
      name: name ?? current.name,
      sortOrder: sortOrder ?? current.sortOrder,
      kind: kind ?? current.kind,
    );
    stages = stages
        .map((stage) => stage.id == stageId ? updated : stage)
        .toList();
    return updated;
  }

  @override
  Future<void> deleteStage(String stageId) async {
    deleteCalls++;
    stages = stages.where((stage) => stage.id != stageId).toList();
  }
}

Widget _app(IPipelineStageRepository repository) => MaterialApp(
  theme: AppTheme.lightTheme,
  home: HiringStagesScreen(jobId: 'job-1', repository: repository),
);

void main() {
  testWidgets('lists stages and creates a new one', (tester) async {
    final repository = _FakeStageRepository([
      const PipelineStageModel(id: 's1', jobId: 'job-1', name: 'Sàng lọc'),
    ]);

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Sàng lọc'), findsOneWidget);

    await tester.tap(find.text('Thêm bước'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('field_name')), 'Phỏng vấn');
    await tester.tap(find.byKey(const Key('entry_form_submit')));
    await tester.pumpAndSettle();

    expect(repository.createCalls, 1);
    expect(find.text('Phỏng vấn'), findsOneWidget);
  });

  testWidgets('deletes a stage', (tester) async {
    final repository = _FakeStageRepository([
      const PipelineStageModel(id: 's1', jobId: 'job-1', name: 'Đề nghị'),
    ]);

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Xoá bước'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xoá'));
    await tester.pumpAndSettle();

    expect(repository.deleteCalls, 1);
    expect(find.text('Đề nghị'), findsNothing);
  });

  testWidgets('changes the kind of a stage', (tester) async {
    final repository = _FakeStageRepository([
      const PipelineStageModel(id: 's1', jobId: 'job-1', name: 'Sàng lọc'),
    ]);

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Đổi loại bước'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đã tuyển').last);
    await tester.pumpAndSettle();

    expect(repository.updateCalls, 1);
  });

  testWidgets('shows the empty state', (tester) async {
    await tester.pumpWidget(_app(_FakeStageRepository([])));
    await tester.pumpAndSettle();

    expect(find.text('Chưa có bước nào'), findsOneWidget);
  });
}
