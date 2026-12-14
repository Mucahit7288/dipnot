import '../models/note.dart';
import '../services/leitner_engine.dart';

abstract interface class NoteRepository {
  List<Note> getActiveNotes({String? sourceId});
  List<Note> getArchivedNotes();
  List<Note> getDuePinnedNotes(String todayKey);
  List<Note> getDueNormalNotes(String todayKey);
  Note? getById(String noteId);

  Note createNote({
    required String sourceId,
    required String content,
    String reflection = '',
    String pageNumber = '',
    List<String> tags = const [],
    CaptureMethod captureMethod = CaptureMethod.text,
    required String todayKey,
    bool dueImmediately = false,
  });

  void updateNote(Note note);
  Note reviewNote(String noteId, ReviewResult result, String todayKey);
  void restoreNoteSnapshot(Note previous);
  Note togglePin(String noteId, String todayKey);
  Note setArchived(String noteId, bool archived);
  void deleteNote(String noteId);
}
