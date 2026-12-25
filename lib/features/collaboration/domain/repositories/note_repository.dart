import '../models/note_model.dart';

/// Threaded hiring notes on an application (COLLAB-03) served by app-svc.
abstract class INoteRepository {
  Future<List<NoteModel>> getNotes(String applicationId);

  Future<NoteModel> addNote(
    String applicationId, {
    required String body,
    String visibility = 'Team',
    String? parentNoteId,
  });

  Future<void> updateNote(String applicationId, String noteId, String body);

  Future<void> deleteNote(String applicationId, String noteId);
}
