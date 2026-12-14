import 'package:flutter/foundation.dart';

enum RepeatType { none, daily, weekly }

enum AlertLevel { standard, alarm }

@immutable
class Task {
  const Task({
    required this.id,
    this.linkedNoteId,
    this.linkedNotePreview = '',
    required this.title,
    this.repeatType = RepeatType.none,
    this.repeatDays = const [],
    this.reminderTime,
    this.dueDateKey,
    this.reminderAt,
    this.alertLevel = AlertLevel.standard,
    this.isCompleted = false,
    this.completedDateKey,
    this.lastCompletedDate,
    this.previousCompletedDate,
    this.currentStreak = 0,
    this.isArchived = false,
    this.isDeleted = false,
    this.deletedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String? linkedNoteId;
  final String linkedNotePreview;
  final String title;
  final RepeatType repeatType;

  /// ISO-8601 weekday numbers (`1` = Monday .. `7` = Sunday) for [RepeatType.weekly].
  final List<int> repeatDays;

  /// `HH:mm` reminder time for recurring habits.
  final String? reminderTime;

  /// Optional `YYYY-MM-DD` due date for one-off tasks.
  final String? dueDateKey;

  /// Exact reminder timestamp for one-off tasks.
  final DateTime? reminderAt;
  final AlertLevel alertLevel;
  final bool isCompleted;
  final String? completedDateKey;
  final String? lastCompletedDate;
  final String? previousCompletedDate;
  final int currentStreak;
  final bool isArchived;
  final bool isDeleted;
  final DateTime? deletedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isHabit => repeatType != RepeatType.none;

  Task copyWith({
    String? id,
    String? linkedNoteId,
    bool clearLinkedNoteId = false,
    String? linkedNotePreview,
    String? title,
    RepeatType? repeatType,
    List<int>? repeatDays,
    String? reminderTime,
    bool clearReminderTime = false,
    String? dueDateKey,
    bool clearDueDateKey = false,
    DateTime? reminderAt,
    bool clearReminderAt = false,
    AlertLevel? alertLevel,
    bool? isCompleted,
    String? completedDateKey,
    bool clearCompletedDateKey = false,
    String? lastCompletedDate,
    bool clearLastCompletedDate = false,
    String? previousCompletedDate,
    bool clearPreviousCompletedDate = false,
    int? currentStreak,
    bool? isArchived,
    bool? isDeleted,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Task(
      id: id ?? this.id,
      linkedNoteId:
          clearLinkedNoteId ? null : (linkedNoteId ?? this.linkedNoteId),
      linkedNotePreview: linkedNotePreview ?? this.linkedNotePreview,
      title: title ?? this.title,
      repeatType: repeatType ?? this.repeatType,
      repeatDays: repeatDays ?? this.repeatDays,
      reminderTime:
          clearReminderTime ? null : (reminderTime ?? this.reminderTime),
      dueDateKey: clearDueDateKey ? null : (dueDateKey ?? this.dueDateKey),
      reminderAt: clearReminderAt ? null : (reminderAt ?? this.reminderAt),
      alertLevel: alertLevel ?? this.alertLevel,
      isCompleted: isCompleted ?? this.isCompleted,
      completedDateKey: clearCompletedDateKey
          ? null
          : (completedDateKey ?? this.completedDateKey),
      lastCompletedDate: clearLastCompletedDate
          ? null
          : (lastCompletedDate ?? this.lastCompletedDate),
      previousCompletedDate: clearPreviousCompletedDate
          ? null
          : (previousCompletedDate ?? this.previousCompletedDate),
      currentStreak: currentStreak ?? this.currentStreak,
      isArchived: isArchived ?? this.isArchived,
      isDeleted: isDeleted ?? this.isDeleted,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
