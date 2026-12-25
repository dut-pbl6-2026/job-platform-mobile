import '../../domain/models/note_model.dart';
import '../../domain/repositories/note_repository.dart';

/// Offline demo notes (enabled only with ENABLE_MOCKS).
class MockNoteRepository implements INoteRepository {
  final Map<String, List<NoteModel>> _notes = {};

  @override
  Future<List<NoteModel>> getNotes(String applicationId) async =>
      List.unmodifiable(_notes[applicationId] ?? const <NoteModel>[]);

  @override
  Future<NoteModel> addNote(
    String applicationId, {
    required String body,
    String visibility = 'Team',
    String? parentNoteId,
  }) async {
    final note = NoteModel(
      id: 'local-${DateTime.now().microsecondsSinceEpoch}',
      applicationId: applicationId,
      authorId: 'me',
      authorName: 'Bạn',
      parentNoteId: parentNoteId,
      body: body,
      visibility: visibility,
      createdAt: DateTime.now(),
    );
    _notes.putIfAbsent(applicationId, () => []).add(note);
    return note;
  }

  @override
  Future<void> updateNote(
    String applicationId,
    String noteId,
    String body,
  ) async {
    final notes = _notes[applicationId] ?? [];
    final index = notes.indexWhere((note) => note.id == noteId);
    if (index < 0) return;
    final old = notes[index];
    notes[index] = NoteModel(
      id: old.id,
      applicationId: applicationId,
      authorId: old.authorId,
      authorName: old.authorName,
      parentNoteId: old.parentNoteId,
      body: body,
      visibility: old.visibility,
      createdAt: old.createdAt,
    );
  }

  @override
  Future<void> deleteNote(String applicationId, String noteId) async {
    _notes[applicationId]?.removeWhere((note) => note.id == noteId);
  }
}
