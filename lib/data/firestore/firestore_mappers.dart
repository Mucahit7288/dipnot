import 'package:cloud_firestore/cloud_firestore.dart' hide Source;

import '../../domain/models/note.dart';
import '../../domain/models/source.dart';
import '../../domain/models/task.dart';
import '../../domain/models/task_completion.dart';
import '../../domain/models/user_settings.dart';

DateTime _parseTs(dynamic value, DateTime fallback) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value) ?? fallback;
  return fallback;
}

DateTime? _parseOptionalTs(dynamic value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}

class FirestoreMappers {
  const FirestoreMappers._();

  static Map<String, dynamic> settingsToFirestore(
    UserSettings settings,
    String uid, {
    bool useServerTimestamp = true,
  }) {
    return {
      'uid': uid,
      'dailyReviewTime': settings.dailyReviewTime,
      'dailyCardLimit': settings.dailyCardLimit,
      'dayStartHour': settings.dayStartHour,
      'themeMode': settings.themeMode.name,
      'lastUsedSourceId': settings.lastUsedSourceId,
      'analyticsConsent': settings.analyticsConsent,
      'notificationSoundId': settings.notificationSoundId,
      'alarmSoundId': settings.alarmSoundId,
      'exactAlarmEnabled': settings.exactAlarmEnabled,
      'updatedAt':
          useServerTimestamp ? FieldValue.serverTimestamp() : Timestamp.now(),
    };
  }

  static UserSettings settingsFromFirestore(Map<String, dynamic> data) {
    return UserSettings.fromJson(data);
  }

  static Map<String, dynamic> sourceToCreateMap(Source source) {
    return {
      'title': source.title,
      'author': source.author,
      'type': source.type.name,
      'isSystem': source.id == kGeneralSourceId ? true : false,
      'colorIndex': source.colorIndex,
      'pendingDelete': source.pendingDelete?.name,
      'isDeleted': false,
      'deletedAt': null,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static Map<String, dynamic> sourceToUpdateMap(Source source) {
    return {
      'title': source.title,
      'author': source.author,
      'type': source.type.name,
      'isSystem': source.id == kGeneralSourceId ? true : false,
      'colorIndex': source.colorIndex,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static Map<String, dynamic> sourceToTombstoneMap() {
    return {
      'title': '',
      'author': '',
      'isDeleted': true,
      'pendingDelete': null,
      'deletedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static Source sourceFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    final now = DateTime.now();
    final typeName = data['type'] as String? ?? 'book';
    final pendingName = data['pendingDelete'] as String?;
    return Source(
      id: doc.id,
      title: data['title'] as String? ?? '',
      author: data['author'] as String? ?? '',
      type: SourceType.values.firstWhere(
        (t) => t.name == typeName,
        orElse: () => SourceType.book,
      ),
      isSystem: data['isSystem'] as bool? ?? false,
      colorIndex: (data['colorIndex'] as num?)?.toInt() ?? 0,
      pendingDelete: pendingName == null
          ? null
          : PendingDeleteMode.values.firstWhere(
              (m) => m.name == pendingName,
              orElse: () => PendingDeleteMode.move,
            ),
      isDeleted: data['isDeleted'] as bool? ?? false,
      deletedAt: _parseOptionalTs(data['deletedAt']),
      createdAt: _parseTs(data['createdAt'], now),
      updatedAt: _parseTs(data['updatedAt'], now),
    );
  }

  static Map<String, dynamic> noteToCreateMap(Note note) {
    return {
      'sourceId': note.sourceId,
      'content': note.content,
      'reflection': note.reflection,
      'pageNumber': note.pageNumber,
      'tags': note.tags,
      'captureMethod': note.captureMethod.name,
      'boxLevel': note.boxLevel,
      'isPinned': note.isPinned,
      'isArchived': note.isArchived,
      'isDeleted': false,
      'nextReviewDateKey': note.nextReviewDateKey,
      'lastReviewedAt': note.lastReviewedAt == null
          ? null
          : Timestamp.fromDate(note.lastReviewedAt!),
      'deletedAt': null,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static Map<String, dynamic> noteToContentUpdateMap(Note note) {
    return {
      'sourceId': note.sourceId,
      'content': note.content,
      'reflection': note.reflection,
      'pageNumber': note.pageNumber,
      'tags': note.tags,
      'captureMethod': note.captureMethod.name,
      'boxLevel': note.boxLevel,
      'isPinned': note.isPinned,
      'isArchived': note.isArchived,
      'nextReviewDateKey': note.nextReviewDateKey,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  /// PRD 6.2 & 7.4: Review updates only mutate Leitner fields, NOT updatedAt.
  static Map<String, dynamic> noteToReviewUpdateMap({
    required int boxLevel,
    required String nextReviewDateKey,
    required DateTime reviewedAt,
  }) {
    return {
      'boxLevel': boxLevel,
      'nextReviewDateKey': nextReviewDateKey,
      'lastReviewedAt': Timestamp.fromDate(reviewedAt),
    };
  }

  /// PRD 7.6: Content-clearing tombstone.
  static Map<String, dynamic> noteToTombstoneMap() {
    return {
      'content': '',
      'reflection': '',
      'pageNumber': '',
      'tags': const <String>[],
      'isArchived': true,
      'isDeleted': true,
      'deletedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static Note noteFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    final now = DateTime.now();
    final methodName = data['captureMethod'] as String? ?? 'text';
    final rawTags = data['tags'] as List<dynamic>? ?? const [];
    return Note(
      id: doc.id,
      sourceId: data['sourceId'] as String? ?? kGeneralSourceId,
      content: data['content'] as String? ?? '',
      reflection: data['reflection'] as String? ?? '',
      pageNumber: data['pageNumber'] as String? ?? '',
      tags: rawTags.map((e) => e.toString()).toList(),
      captureMethod: CaptureMethod.values.firstWhere(
        (m) => m.name == methodName,
        orElse: () => CaptureMethod.text,
      ),
      boxLevel: (data['boxLevel'] as num?)?.toInt() ?? 1,
      isPinned: data['isPinned'] as bool? ?? false,
      isArchived: data['isArchived'] as bool? ?? false,
      isDeleted: data['isDeleted'] as bool? ?? false,
      nextReviewDateKey: data['nextReviewDateKey'] as String? ?? '',
      lastReviewedAt: _parseOptionalTs(data['lastReviewedAt']),
      deletedAt: _parseOptionalTs(data['deletedAt']),
      createdAt: _parseTs(data['createdAt'], now),
      updatedAt: _parseTs(data['updatedAt'], now),
    );
  }

  static Map<String, dynamic> taskToCreateMap(Task task) {
    return {
      'linkedNoteId': task.linkedNoteId,
      'linkedNotePreview': task.linkedNotePreview,
      'title': task.title,
      'repeatType': task.repeatType.name,
      'repeatDays': task.repeatDays,
      'reminderTime': task.reminderTime,
      'dueDateKey': task.dueDateKey,
      'reminderAt':
          task.reminderAt == null ? null : Timestamp.fromDate(task.reminderAt!),
      'alertLevel': task.alertLevel.name,
      'isCompleted': task.isCompleted,
      'completedDateKey': task.completedDateKey,
      'lastCompletedDate': task.lastCompletedDate,
      'previousCompletedDate': task.previousCompletedDate,
      'currentStreak': task.currentStreak,
      'isArchived': task.isArchived,
      'isDeleted': false,
      'deletedAt': null,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static Map<String, dynamic> taskToUpdateMap(Task task) {
    return {
      'linkedNoteId': task.linkedNoteId,
      'linkedNotePreview': task.linkedNotePreview,
      'title': task.title,
      'repeatType': task.repeatType.name,
      'repeatDays': task.repeatDays,
      'reminderTime': task.reminderTime,
      'dueDateKey': task.dueDateKey,
      'reminderAt':
          task.reminderAt == null ? null : Timestamp.fromDate(task.reminderAt!),
      'alertLevel': task.alertLevel.name,
      'isArchived': task.isArchived,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  /// PRD 7.4 & 7.5: Completion / undo updates only streak & completion fields.
  static Map<String, dynamic> taskToCompletionUpdateMap(Task task) {
    return {
      'isCompleted': task.isCompleted,
      'completedDateKey': task.completedDateKey,
      'lastCompletedDate': task.lastCompletedDate,
      'previousCompletedDate': task.previousCompletedDate,
      'currentStreak': task.currentStreak,
    };
  }

  /// PRD 7.6: Content-clearing tombstone for tasks.
  static Map<String, dynamic> taskToTombstoneMap() {
    return {
      'title': '',
      'linkedNotePreview': '',
      'reminderTime': null,
      'reminderAt': null,
      'isArchived': true,
      'isDeleted': true,
      'deletedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static Task taskFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    final now = DateTime.now();
    final repeatName = data['repeatType'] as String? ?? 'none';
    final alertName = data['alertLevel'] as String? ?? 'standard';
    final rawDays = data['repeatDays'] as List<dynamic>? ?? const [];
    return Task(
      id: doc.id,
      linkedNoteId: data['linkedNoteId'] as String?,
      linkedNotePreview: data['linkedNotePreview'] as String? ?? '',
      title: data['title'] as String? ?? '',
      repeatType: RepeatType.values.firstWhere(
        (r) => r.name == repeatName,
        orElse: () => RepeatType.none,
      ),
      repeatDays: rawDays.map((e) => (e as num).toInt()).toList(),
      reminderTime: data['reminderTime'] as String?,
      dueDateKey: data['dueDateKey'] as String?,
      reminderAt: _parseOptionalTs(data['reminderAt']),
      alertLevel: AlertLevel.values.firstWhere(
        (a) => a.name == alertName,
        orElse: () => AlertLevel.standard,
      ),
      isCompleted: data['isCompleted'] as bool? ?? false,
      completedDateKey: data['completedDateKey'] as String?,
      lastCompletedDate: data['lastCompletedDate'] as String?,
      previousCompletedDate: data['previousCompletedDate'] as String?,
      currentStreak: (data['currentStreak'] as num?)?.toInt() ?? 0,
      isArchived: data['isArchived'] as bool? ?? false,
      isDeleted: data['isDeleted'] as bool? ?? false,
      deletedAt: _parseOptionalTs(data['deletedAt']),
      createdAt: _parseTs(data['createdAt'], now),
      updatedAt: _parseTs(data['updatedAt'], now),
    );
  }

  static TaskCompletion completionFromDoc(
    String taskId,
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const {};
    return TaskCompletion(
      taskId: taskId,
      dateKey: doc.id,
      completedAt: _parseTs(data['completedAt'], DateTime.now()),
    );
  }
}
