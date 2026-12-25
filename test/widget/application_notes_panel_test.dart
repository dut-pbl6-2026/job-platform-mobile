import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_platform_mobile/core/theme/app_theme.dart';
import 'package:job_platform_mobile/features/collaboration/domain/models/note_model.dart';
import 'package:job_platform_mobile/features/collaboration/domain/repositories/note_repository.dart';
import 'package:job_platform_mobile/features/collaboration/presentation/widgets/application_notes_panel.dart';

class _FakeNoteRepository implements INoteRepository {
  _FakeNoteRepository(this.notes);

  List<NoteModel> notes;
  int addCalls = 0;
  String? lastBody;
  String? lastParent;

  @override
  Future<List<NoteModel>> getNotes(String applicationId) async => notes;

  @override
  Future<NoteModel> addNote(
    String applicationId, {
    required String body,
    String visibility = 'Team',
    String? parentNoteId,
  }) async {
    addCalls++;
    lastBody = body;
    lastParent = parentNoteId;
    final note = NoteModel(
      id: 'new-${notes.length}',
      applicationId: applicationId,
      authorId: 'me',
      body: body,
      parentNoteId: parentNoteId,
      visibility: visibility,
      createdAt: DateTime.now(),
    );
    notes = [...notes, note];
    return note;
  }

  @override
  Future<void> updateNote(
    String applicationId,
    String noteId,
    String body,
  ) async {}

  @override
  Future<void> deleteNote(String applicationId, String noteId) async {
    notes = notes.where((note) => note.id != noteId).toList();
  }
}

Widget _app(INoteRepository repository) => MaterialApp(
  theme: AppTheme.lightTheme,
  home: Scaffold(
    body: SingleChildScrollView(
      child: ApplicationNotesPanel(
        applicationId: 'app-1',
        repository: repository,
      ),
    ),
  ),
);

NoteModel _note(String id, String body, {String? parent}) => NoteModel(
  id: id,
  applicationId: 'app-1',
  authorId: 'u1',
  authorName: 'Trần Lan',
  parentNoteId: parent,
  body: body,
  createdAt: DateTime(2026),
);

void main() {
  testWidgets('renders notes and sends a new note', (tester) async {
    final repository = _FakeNoteRepository([_note('n1', 'Ứng viên tốt.')]);

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Ứng viên tốt.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Hẹn phỏng vấn.');
    await tester.tap(find.text('Gửi'));
    await tester.pumpAndSettle();

    expect(repository.addCalls, 1);
    expect(repository.lastBody, 'Hẹn phỏng vấn.');
    expect(find.text('Hẹn phỏng vấn.'), findsOneWidget);
  });

  testWidgets('replying threads the note under its parent', (tester) async {
    final repository = _FakeNoteRepository([_note('n1', 'Gốc.')]);

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Trả lời'));
    await tester.pump();
    expect(find.textContaining('Đang trả lời'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Đồng ý.');
    await tester.tap(find.text('Gửi'));
    await tester.pumpAndSettle();

    expect(repository.lastParent, 'n1');
  });

  testWidgets('shows the empty state', (tester) async {
    await tester.pumpWidget(_app(_FakeNoteRepository([])));
    await tester.pumpAndSettle();

    expect(find.text('Chưa có ghi chú nào.'), findsOneWidget);
  });
}
