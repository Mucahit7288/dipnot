import 'package:flutter/material.dart';

import '../../core/utils/logical_date.dart';
import '../../domain/models/note.dart';
import '../../domain/models/source.dart';
import '../../domain/models/task.dart';
import '../../domain/models/user_settings.dart';
import '../../domain/repositories/note_repository.dart';
import '../../domain/repositories/settings_repository.dart';
import '../../domain/repositories/source_repository.dart';
import '../../domain/repositories/task_repository.dart';
import '../../domain/services/leitner_engine.dart';
import '../../domain/services/note_search_index.dart';
import '../../domain/services/task_schedule_engine.dart';

/// In-memory offline-first backing store for Phase 1.
///
/// Mirrors Firestore semantics from PRD v1.4 (system source `general`,
/// content-clearing tombstones, `pendingDelete` source deletion,
/// `linkedNotePreview` preservation on note delete, and `NoteSearchIndex` sync).
class InMemoryStore extends ChangeNotifier {
  InMemoryStore({DateTime Function()? nowProvider})
      : _now = nowProvider ?? DateTime.now {
    final created = _now();
    _sources[kGeneralSourceId] = Source(
      id: kGeneralSourceId,
      title: 'Genel Alıntılar',
      author: '',
      type: SourceType.general,
      isSystem: true,
      colorIndex: 0,
      createdAt: created,
      updatedAt: created,
    );
  }

  final DateTime Function() _now;
  final Map<String, Source> _sources = {};
  final Map<String, Note> _notes = {};
  final Map<String, Task> _tasks = {};
  final InMemoryNoteSearchIndex searchIndex = InMemoryNoteSearchIndex();

  UserSettings _settings = const UserSettings();
  int _idCounter = 0;

  String _nextId(String prefix) {
    _idCounter += 1;
    return '${prefix}_$_idCounter';
  }

  DateTime now() => _now();

  UserSettings get settings => _settings;

  void updateSettings(UserSettings next) {
    _settings = next;
    notifyListeners();
  }

  List<Source> get activeSources {
    final list = _sources.values
        .where((s) => !s.isDeleted && s.pendingDelete == null)
        .toList()
      ..sort((a, b) {
        if (a.isSystem != b.isSystem) return a.isSystem ? -1 : 1;
        return a.createdAt.compareTo(b.createdAt);
      });
    return list;
  }

  Source? sourceById(String id) {
    final s = _sources[id];
    if (s == null || s.isDeleted) return null;
    return s;
  }

  Source createSource({
    required String title,
    String author = '',
    SourceType type = SourceType.book,
    int colorIndex = 0,
  }) {
    final ts = _now();
    final source = Source(
      id: _nextId('src'),
      title: title.trim(),
      author: author.trim(),
      type: type,
      isSystem: false,
      colorIndex: colorIndex,
      createdAt: ts,
      updatedAt: ts,
    );
    _sources[source.id] = source;
    notifyListeners();
    return source;
  }

  void updateSource(Source source) {
    final existing = _sources[source.id];
    if (existing == null || existing.isDeleted) return;
    if (existing.isSystem) {
      // System source flags/deletion cannot be altered.
      _sources[source.id] = existing.copyWith(
        title: source.title,
        updatedAt: _now(),
      );
    } else {
      _sources[source.id] = source.copyWith(
        isSystem: false,
        updatedAt: _now(),
      );
    }
    notifyListeners();
  }

  void deleteSource(String sourceId, PendingDeleteMode mode) {
    final existing = _sources[sourceId];
    if (existing == null || existing.isSystem || existing.isDeleted) return;

    final ts = _now();
    _sources[sourceId] = existing.copyWith(
      pendingDelete: mode,
      updatedAt: ts,
    );

    final affectedIds = _notes.values
        .where((n) => !n.isDeleted && n.sourceId == sourceId)
        .map((n) => n.id)
        .toList();

    for (final noteId in affectedIds) {
      if (mode == PendingDeleteMode.move) {
        final moved = _notes[noteId]!.copyWith(
          sourceId: kGeneralSourceId,
          updatedAt: ts,
        );
        _notes[noteId] = moved;
        searchIndex.upsert(moved);
      } else {
        _tombstoneNote(noteId, ts);
      }
    }

    _sources[sourceId] = _sources[sourceId]!.copyWith(
      title: '',
      author: '',
      isDeleted: true,
      deletedAt: ts,
      clearPendingDelete: true,
      updatedAt: ts,
    );

    if (_settings.lastUsedSourceId == sourceId) {
      _settings = _settings.copyWith(lastUsedSourceId: kGeneralSourceId);
    }

    notifyListeners();
  }

  List<Note> activeNotes({String? sourceId}) {
    final list = _notes.values.where((n) {
      if (n.isDeleted || n.isArchived) return false;
      if (sourceId != null && n.sourceId != sourceId) return false;
      return true;
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  List<Note> archivedNotes() {
    final list = _notes.values
        .where((n) => !n.isDeleted && n.isArchived)
        .toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  List<Note> duePinnedNotes(String todayKey) {
    return _notes.values
        .where((n) =>
            !n.isDeleted &&
            !n.isArchived &&
            n.isPinned &&
            n.nextReviewDateKey.compareTo(todayKey) <= 0)
        .toList();
  }

  List<Note> dueNormalNotes(String todayKey) {
    return _notes.values
        .where((n) =>
            !n.isDeleted &&
            !n.isArchived &&
            !n.isPinned &&
            n.nextReviewDateKey.compareTo(todayKey) <= 0)
        .toList();
  }

  Note? noteById(String id) {
    final n = _notes[id];
    if (n == null || n.isDeleted) return null;
    return n;
  }

  Note createNote({
    required String sourceId,
    required String content,
    String reflection = '',
    String pageNumber = '',
    List<String> tags = const [],
    CaptureMethod captureMethod = CaptureMethod.text,
    required String todayKey,
    bool dueImmediately = false,
  }) {
    final ts = _now();
    final validSourceId =
        sourceById(sourceId) != null ? sourceId : kGeneralSourceId;
    final note = Note(
      id: _nextId('note'),
      sourceId: validSourceId,
      content: content.trim(),
      reflection: reflection.trim(),
      pageNumber: pageNumber.trim(),
      tags: tags.where((t) => t.trim().isNotEmpty).toList(),
      captureMethod: captureMethod,
      boxLevel: 1,
      isPinned: false,
      isArchived: false,
      isDeleted: false,
      nextReviewDateKey: dueImmediately ? todayKey : addDays(todayKey, 1),
      createdAt: ts,
      updatedAt: ts,
    );
    _notes[note.id] = note;
    searchIndex.upsert(note);
    _settings = _settings.copyWith(lastUsedSourceId: validSourceId);
    notifyListeners();
    return note;
  }

  void updateNote(Note note) {
    final existing = _notes[note.id];
    if (existing == null || existing.isDeleted) return;
    final updated = note.copyWith(updatedAt: _now());
    _notes[note.id] = updated;
    searchIndex.upsert(updated);
    notifyListeners();
  }

  Note reviewNote(String noteId, ReviewResult result, String todayKey) {
    final existing = _notes[noteId];
    if (existing == null || existing.isDeleted) {
      throw StateError('Note not found: $noteId');
    }

    final outcome = applyReview(
      currentBox: existing.boxLevel,
      isPinned: existing.isPinned,
      result: result,
      todayKey: todayKey,
    );

    // Per PRD 7.4: review updates do NOT mutate updatedAt.
    final updated = existing.copyWith(
      boxLevel: outcome.newBoxLevel,
      nextReviewDateKey: outcome.nextReviewDateKey,
      lastReviewedAt: _now(),
    );
    _notes[noteId] = updated;
    searchIndex.upsert(updated);
    notifyListeners();
    return updated;
  }

  Note togglePin(String noteId, String todayKey) {
    final existing = _notes[noteId];
    if (existing == null || existing.isDeleted) {
      throw StateError('Note not found: $noteId');
    }
    final toggled = existing.isPinned
        ? unpinNote(existing)
        : pinNote(existing, todayKey);
    final updated = toggled.copyWith(updatedAt: _now());
    _notes[noteId] = updated;
    searchIndex.upsert(updated);
    notifyListeners();
    return updated;
  }

  Note setArchived(String noteId, bool archived) {
    final existing = _notes[noteId];
    if (existing == null || existing.isDeleted) {
      throw StateError('Note not found: $noteId');
    }
    final updated = existing.copyWith(
      isArchived: archived,
      updatedAt: _now(),
    );
    _notes[noteId] = updated;
    searchIndex.upsert(updated);
    notifyListeners();
    return updated;
  }

  void deleteNote(String noteId) {
    final existing = _notes[noteId];
    if (existing == null || existing.isDeleted) return;
    final ts = _now();
    _tombstoneNote(noteId, ts);
    notifyListeners();
  }

  void _tombstoneNote(String noteId, DateTime ts) {
    final existing = _notes[noteId];
    if (existing == null || existing.isDeleted) return;

    // Clear sensitive content on tombstone while keeping structural flags.
    final tombstoned = existing.copyWith(
      content: '',
      reflection: '',
      pageNumber: '',
      tags: const [],
      isArchived: true,
      isDeleted: true,
      deletedAt: ts,
      updatedAt: ts,
    );
    _notes[noteId] = tombstoned;
    searchIndex.remove(noteId);

    // Preserve linked tasks with linkedNotePreview intact (PRD 7.6).
    final linkedTaskIds = _tasks.values
        .where((t) => !t.isDeleted && t.linkedNoteId == noteId)
        .map((t) => t.id)
        .toList();
    for (final taskId in linkedTaskIds) {
      _tasks[taskId] = _tasks[taskId]!.copyWith(
        clearLinkedNoteId: true,
        updatedAt: ts,
      );
    }
  }

  List<Task> dueTasks(String todayKey) {
    final list = _tasks.values
        .where((t) => isDueToday(t, todayKey))
        .toList()
      ..sort((a, b) {
        final aDone = a.isHabit ? a.lastCompletedDate == todayKey : a.isCompleted;
        final bDone = b.isHabit ? b.lastCompletedDate == todayKey : b.isCompleted;
        if (aDone != bDone) return aDone ? 1 : -1;
        return b.createdAt.compareTo(a.createdAt);
      });
    return list;
  }

  List<Task> allActiveTasks() {
    return _tasks.values
        .where((t) => !t.isDeleted && !t.isArchived)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Task? taskById(String id) {
    final t = _tasks[id];
    if (t == null || t.isDeleted) return null;
    return t;
  }

  Task createTask({
    required String title,
    String? linkedNoteId,
    String linkedNotePreview = '',
    RepeatType repeatType = RepeatType.none,
    List<int> repeatDays = const [],
    String? reminderTime,
    String? dueDateKey,
    DateTime? reminderAt,
    AlertLevel alertLevel = AlertLevel.standard,
  }) {
    final ts = _now();
    final task = Task(
      id: _nextId('task'),
      linkedNoteId: linkedNoteId,
      linkedNotePreview: linkedNotePreview.trim(),
      title: title.trim(),
      repeatType: repeatType,
      repeatDays: repeatType == RepeatType.weekly
          ? ([...repeatDays]..sort())
          : const [],
      reminderTime: reminderTime,
      dueDateKey: dueDateKey,
      reminderAt: reminderAt,
      alertLevel: alertLevel,
      createdAt: ts,
      updatedAt: ts,
    );
    _tasks[task.id] = task;
    notifyListeners();
    return task;
  }

  Task toggleTaskCompletion(String taskId, String todayKey) {
    final existing = _tasks[taskId];
    if (existing == null || existing.isDeleted) {
      throw StateError('Task not found: $taskId');
    }

    final Task next;
    if (existing.isHabit) {
      final doneToday = existing.lastCompletedDate == todayKey;
      next = doneToday
          ? undoHabitForToday(existing, todayKey)
          : completeHabitForToday(existing, todayKey);
    } else {
      next = existing.isCompleted
          ? undoOneOffTask(existing)
          : completeOneOffTask(existing, todayKey);
    }

    _tasks[taskId] = next;
    notifyListeners();
    return next;
  }

  void deleteTask(String taskId) {
    final existing = _tasks[taskId];
    if (existing == null || existing.isDeleted) return;
    final ts = _now();
    _tasks[taskId] = existing.copyWith(
      title: '',
      linkedNotePreview: '',
      clearReminderTime: true,
      clearReminderAt: true,
      isArchived: true,
      isDeleted: true,
      deletedAt: ts,
      updatedAt: ts,
    );
    notifyListeners();
  }
}

class InMemorySourceRepository implements SourceRepository {
  const InMemorySourceRepository(this._store);
  final InMemoryStore _store;

  @override
  List<Source> getActiveSources() => _store.activeSources;

  @override
  Source? getById(String sourceId) => _store.sourceById(sourceId);

  @override
  Source createSource({
    required String title,
    String author = '',
    SourceType type = SourceType.book,
    int colorIndex = 0,
  }) =>
      _store.createSource(
        title: title,
        author: author,
        type: type,
        colorIndex: colorIndex,
      );

  @override
  void updateSource(Source source) => _store.updateSource(source);

  @override
  void deleteSource(String sourceId, PendingDeleteMode mode) =>
      _store.deleteSource(sourceId, mode);
}

class InMemoryNoteRepository implements NoteRepository {
  const InMemoryNoteRepository(this._store);
  final InMemoryStore _store;

  @override
  List<Note> getActiveNotes({String? sourceId}) =>
      _store.activeNotes(sourceId: sourceId);

  @override
  List<Note> getArchivedNotes() => _store.archivedNotes();

  @override
  List<Note> getDuePinnedNotes(String todayKey) =>
      _store.duePinnedNotes(todayKey);

  @override
  List<Note> getDueNormalNotes(String todayKey) =>
      _store.dueNormalNotes(todayKey);

  @override
  Note? getById(String noteId) => _store.noteById(noteId);

  @override
  Note createNote({
    required String sourceId,
    required String content,
    String reflection = '',
    String pageNumber = '',
    List<String> tags = const [],
    CaptureMethod captureMethod = CaptureMethod.text,
    required String todayKey,
    bool dueImmediately = false,
  }) =>
      _store.createNote(
        sourceId: sourceId,
        content: content,
        reflection: reflection,
        pageNumber: pageNumber,
        tags: tags,
        captureMethod: captureMethod,
        todayKey: todayKey,
        dueImmediately: dueImmediately,
      );

  @override
  void updateNote(Note note) => _store.updateNote(note);

  @override
  Note reviewNote(String noteId, ReviewResult result, String todayKey) =>
      _store.reviewNote(noteId, result, todayKey);

  @override
  Note togglePin(String noteId, String todayKey) =>
      _store.togglePin(noteId, todayKey);

  @override
  Note setArchived(String noteId, bool archived) =>
      _store.setArchived(noteId, archived);

  @override
  void deleteNote(String noteId) => _store.deleteNote(noteId);
}

class InMemoryTaskRepository implements TaskRepository {
  const InMemoryTaskRepository(this._store);
  final InMemoryStore _store;

  @override
  List<Task> getDueTasks(String todayKey) => _store.dueTasks(todayKey);

  @override
  List<Task> getAllActiveTasks() => _store.allActiveTasks();

  @override
  Task? getById(String taskId) => _store.taskById(taskId);

  @override
  Task createTask({
    required String title,
    String? linkedNoteId,
    String linkedNotePreview = '',
    RepeatType repeatType = RepeatType.none,
    List<int> repeatDays = const [],
    String? reminderTime,
    String? dueDateKey,
    DateTime? reminderAt,
    AlertLevel alertLevel = AlertLevel.standard,
  }) =>
      _store.createTask(
        title: title,
        linkedNoteId: linkedNoteId,
        linkedNotePreview: linkedNotePreview,
        repeatType: repeatType,
        repeatDays: repeatDays,
        reminderTime: reminderTime,
        dueDateKey: dueDateKey,
        reminderAt: reminderAt,
        alertLevel: alertLevel,
      );

  @override
  Task toggleTaskCompletion(String taskId, String todayKey) =>
      _store.toggleTaskCompletion(taskId, todayKey);

  @override
  void deleteTask(String taskId) => _store.deleteTask(taskId);
}

class InMemorySettingsRepository implements SettingsRepository {
  const InMemorySettingsRepository(this._store);
  final InMemoryStore _store;

  @override
  UserSettings getSettings() => _store.settings;

  @override
  void updateThemeMode(ThemeMode mode) =>
      _store.updateSettings(_store.settings.copyWith(themeMode: mode));

  @override
  void updateDailyCardLimit(int limit) =>
      _store.updateSettings(_store.settings.copyWith(dailyCardLimit: limit));

  @override
  void updateDayStartHour(int hour) =>
      _store.updateSettings(_store.settings.copyWith(dayStartHour: hour));

  @override
  void updateDailyReviewTime(String time) =>
      _store.updateSettings(_store.settings.copyWith(dailyReviewTime: time));

  @override
  void updateLastUsedSourceId(String sourceId) =>
      _store.updateSettings(_store.settings.copyWith(lastUsedSourceId: sourceId));

  @override
  void updateAnalyticsConsent(bool consent) =>
      _store.updateSettings(_store.settings.copyWith(analyticsConsent: consent));
}
