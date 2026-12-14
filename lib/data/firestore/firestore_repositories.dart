import 'package:cloud_firestore/cloud_firestore.dart' hide Source;

import '../../domain/models/note.dart';
import '../../domain/models/source.dart';
import '../../domain/models/task.dart';
import '../../domain/models/task_completion.dart';
import '../../domain/models/user_settings.dart';
import '../../domain/services/leitner_engine.dart';
import '../../domain/services/task_schedule_engine.dart';
import 'firestore_mappers.dart';

const int kFirestoreBatchLimit = 450;
const int kTombstoneRetentionDays = 30;

/// Cloud Firestore implementation of Dipnot's offline-first data operations
/// per PRD v1.4 §7.
class FirestoreUserStore {
  FirestoreUserStore({
    required FirebaseFirestore firestore,
    required this.uid,
  }) : _db = firestore;

  final FirebaseFirestore _db;
  final String uid;

  DocumentReference<Map<String, dynamic>> get userDoc =>
      _db.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> get sourcesCol =>
      userDoc.collection('sources');

  CollectionReference<Map<String, dynamic>> get notesCol =>
      userDoc.collection('notes');

  CollectionReference<Map<String, dynamic>> get tasksCol =>
      userDoc.collection('tasks');

  DocumentReference<Map<String, dynamic>> get preferencesDoc =>
      userDoc.collection('settings').doc('preferences');

  /// PRD 7.1: Idempotently creates the undeletable system source `general`.
  Future<void> ensureGeneralSource() async {
    final generalRef = sourcesCol.doc(kGeneralSourceId);
    final existing = await generalRef.get();
    if (existing.exists) return;

    await generalRef.set(
      {
        'title': 'Genel Alıntılar',
        'author': '',
        'type': SourceType.general.name,
        'isSystem': true,
        'colorIndex': 0,
        'pendingDelete': null,
        'isDeleted': false,
        'deletedAt': null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<Source> createSource({
    required String title,
    String author = '',
    SourceType type = SourceType.book,
    int colorIndex = 0,
  }) async {
    final doc = sourcesCol.doc();
    final now = DateTime.now();
    final source = Source(
      id: doc.id,
      title: title.trim(),
      author: author.trim(),
      type: type,
      isSystem: false,
      colorIndex: colorIndex,
      createdAt: now,
      updatedAt: now,
    );
    await doc.set(FirestoreMappers.sourceToCreateMap(source));
    return source;
  }

  Future<void> updateSource(Source source) async {
    if (source.id == kGeneralSourceId) {
      await sourcesCol.doc(source.id).update({
        'title': source.title,
        'colorIndex': source.colorIndex,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return;
    }
    await sourcesCol
        .doc(source.id)
        .update(FirestoreMappers.sourceToUpdateMap(source));
  }

  /// PRD 7.6: Resumable source deletion in <= 450-document WriteBatch chunks.
  Future<void> deleteSource(String sourceId, PendingDeleteMode mode) async {
    if (sourceId == kGeneralSourceId) {
      throw StateError('System source general cannot be deleted');
    }
    await sourcesCol.doc(sourceId).update({
      'pendingDelete': mode.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await _finishPendingSourceDelete(sourceId, mode);
  }

  /// Resumes any interrupted source deletions found on startup (PRD 7.6).
  Future<void> resumePendingDeletes() async {
    final pendingSnap = await sourcesCol
        .where('pendingDelete', whereIn: [
          PendingDeleteMode.move.name,
          PendingDeleteMode.cascade.name,
        ])
        .get();
    for (final doc in pendingSnap.docs) {
      final modeName = doc.data()['pendingDelete'] as String?;
      if (modeName == null) continue;
      final mode = PendingDeleteMode.values.firstWhere(
        (m) => m.name == modeName,
        orElse: () => PendingDeleteMode.move,
      );
      await _finishPendingSourceDelete(doc.id, mode);
    }
  }

  Future<void> _finishPendingSourceDelete(
    String sourceId,
    PendingDeleteMode mode,
  ) async {
    while (true) {
      final batchSnap = await notesCol
          .where('sourceId', isEqualTo: sourceId)
          .where('isDeleted', isEqualTo: false)
          .limit(kFirestoreBatchLimit)
          .get();

      if (batchSnap.docs.isEmpty) break;

      final batch = _db.batch();
      final affectedNoteIds = <String>[];
      for (final noteDoc in batchSnap.docs) {
        if (mode == PendingDeleteMode.move) {
          batch.update(noteDoc.reference, {
            'sourceId': kGeneralSourceId,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } else {
          affectedNoteIds.add(noteDoc.id);
          batch.update(noteDoc.reference, FirestoreMappers.noteToTombstoneMap());
        }
      }
      await batch.commit();

      if (mode == PendingDeleteMode.cascade && affectedNoteIds.isNotEmpty) {
        await _detachLinkedTasksForNotes(affectedNoteIds);
      }
    }

    await sourcesCol.doc(sourceId).update(
          FirestoreMappers.sourceToTombstoneMap(),
        );
  }

  Future<Note> createNote({
    required String sourceId,
    required String content,
    String reflection = '',
    String pageNumber = '',
    List<String> tags = const [],
    CaptureMethod captureMethod = CaptureMethod.text,
    required String nextReviewDateKey,
  }) async {
    final doc = notesCol.doc();
    final now = DateTime.now();
    final note = Note(
      id: doc.id,
      sourceId: sourceId,
      content: content.trim(),
      reflection: reflection.trim(),
      pageNumber: pageNumber.trim(),
      tags: tags,
      captureMethod: captureMethod,
      boxLevel: 1,
      nextReviewDateKey: nextReviewDateKey,
      createdAt: now,
      updatedAt: now,
    );
    await doc.set(FirestoreMappers.noteToCreateMap(note));
    return note;
  }

  Future<void> updateNote(Note note) async {
    await notesCol
        .doc(note.id)
        .update(FirestoreMappers.noteToContentUpdateMap(note));
  }

  /// PRD 6.2 & 7.4: Updates only Leitner fields without touching updatedAt.
  Future<Note> reviewNote(
    Note note,
    ReviewResult result,
    String todayKey,
  ) async {
    final outcome = applyReview(
      currentBox: note.boxLevel,
      isPinned: note.isPinned,
      result: result,
      todayKey: todayKey,
    );
    final reviewedAt = DateTime.now();
    await notesCol.doc(note.id).update(
          FirestoreMappers.noteToReviewUpdateMap(
            boxLevel: outcome.newBoxLevel,
            nextReviewDateKey: outcome.nextReviewDateKey,
            reviewedAt: reviewedAt,
          ),
        );
    return note.copyWith(
      boxLevel: outcome.newBoxLevel,
      nextReviewDateKey: outcome.nextReviewDateKey,
      lastReviewedAt: reviewedAt,
    );
  }

  /// PRD 7.6: Content-clearing tombstone + detach linked tasks (preserving preview).
  Future<void> deleteNote(String noteId) async {
    await notesCol.doc(noteId).update(FirestoreMappers.noteToTombstoneMap());
    await _detachLinkedTasksForNotes([noteId]);
  }

  Future<void> _detachLinkedTasksForNotes(List<String> noteIds) async {
    for (final noteId in noteIds) {
      final linked = await tasksCol
          .where('linkedNoteId', isEqualTo: noteId)
          .where('isDeleted', isEqualTo: false)
          .get();
      if (linked.docs.isEmpty) continue;

      for (var i = 0; i < linked.docs.length; i += kFirestoreBatchLimit) {
        final chunk = linked.docs.skip(i).take(kFirestoreBatchLimit);
        final batch = _db.batch();
        for (final doc in chunk) {
          batch.update(doc.reference, {
            'linkedNoteId': null,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
        await batch.commit();
      }
    }
  }

  Future<Task> createTask(Task draft) async {
    final doc = tasksCol.doc();
    final now = DateTime.now();
    final task = draft.copyWith(
      id: doc.id,
      createdAt: now,
      updatedAt: now,
    );
    await doc.set(FirestoreMappers.taskToCreateMap(task));
    return task;
  }

  /// PRD 7.5: Offline-safe single WriteBatch habit complete or undo.
  Future<Task> toggleTaskCompletion(Task task, String todayKey) async {
    final batch = _db.batch();
    final taskRef = tasksCol.doc(task.id);
    final completionRef = taskRef.collection('completions').doc(todayKey);

    late final Task next;
    if (task.isHabit) {
      final doneToday = task.lastCompletedDate == todayKey;
      if (doneToday) {
        next = undoHabitForToday(task, todayKey);
        batch.delete(completionRef);
      } else {
        next = completeHabitForToday(task, todayKey);
        batch.set(completionRef, {
          'completedAt': FieldValue.serverTimestamp(),
        });
      }
    } else {
      if (task.isCompleted) {
        next = undoOneOffTask(task);
        batch.delete(completionRef);
      } else {
        next = completeOneOffTask(task, todayKey);
        batch.set(completionRef, {
          'completedAt': FieldValue.serverTimestamp(),
        });
      }
    }

    batch.update(taskRef, FirestoreMappers.taskToCompletionUpdateMap(next));
    await batch.commit();
    return next;
  }

  /// PRD 7.6: Content-clearing tombstone on task + batch delete completions.
  Future<void> deleteTask(String taskId) async {
    final taskRef = tasksCol.doc(taskId);
    await taskRef.update(FirestoreMappers.taskToTombstoneMap());

    while (true) {
      final compSnap =
          await taskRef.collection('completions').limit(kFirestoreBatchLimit).get();
      if (compSnap.docs.isEmpty) break;
      final batch = _db.batch();
      for (final doc in compSnap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
  }

  /// PRD 7.3: Reads only the last 60 days of completions via documentId range.
  Future<List<TaskCompletion>> getTaskCompletions(
    String taskId, {
    required String startDateKey,
  }) async {
    final snap = await tasksCol
        .doc(taskId)
        .collection('completions')
        .where(FieldPath.documentId, isGreaterThanOrEqualTo: startDateKey)
        .get();
    return snap.docs
        .map((doc) => FirestoreMappers.completionFromDoc(taskId, doc))
        .toList();
  }

  Future<void> saveSettings(UserSettings settings) async {
    await preferencesDoc.set(
      FirestoreMappers.settingsToFirestore(settings, uid),
      SetOptions(merge: true),
    );
  }

  /// PRD 7.4: Physically removes tombstones older than 30 days.
  Future<int> purgeExpiredTombstones({DateTime? now}) async {
    final cutoff = Timestamp.fromDate(
      (now ?? DateTime.now()).subtract(
        const Duration(days: kTombstoneRetentionDays),
      ),
    );

    var purged = 0;
    for (final col in [notesCol, tasksCol, sourcesCol]) {
      while (true) {
        final expired = await col
            .where('isDeleted', isEqualTo: true)
            .where('deletedAt', isLessThan: cutoff)
            .limit(kFirestoreBatchLimit)
            .get();
        if (expired.docs.isEmpty) break;
        final batch = _db.batch();
        for (final doc in expired.docs) {
          if (col == sourcesCol && doc.id == kGeneralSourceId) continue;
          batch.delete(doc.reference);
          purged += 1;
        }
        await batch.commit();
        if (expired.docs.length < kFirestoreBatchLimit) break;
      }
    }
    return purged;
  }
}
