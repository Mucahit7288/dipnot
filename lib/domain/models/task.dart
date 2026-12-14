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

  Map<String, dynamic> toJson() => {
        'id': id,
        'linkedNoteId': linkedNoteId,
        'linkedNotePreview': linkedNotePreview,
        'title': title,
        'repeatType': repeatType.name,
        'repeatDays': repeatDays,
        'reminderTime': reminderTime,
        'dueDateKey': dueDateKey,
        'reminderAt': reminderAt?.toIso8601String(),
        'alertLevel': alertLevel.name,
        'isCompleted': isCompleted,
        'completedDateKey': completedDateKey,
        'lastCompletedDate': lastCompletedDate,
        'previousCompletedDate': previousCompletedDate,
        'currentStreak': currentStreak,
        'isArchived': isArchived,
        'isDeleted': isDeleted,
        'deletedAt': deletedAt?.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Task.fromJson(Map<String, dynamic> json) {
    final repeatName = json['repeatType'] as String? ?? 'none';
    final alertName = json['alertLevel'] as String? ?? 'standard';
    final rawDays = json['repeatDays'] as List<dynamic>? ?? const [];
    return Task(
      id: json['id'] as String? ?? '',
      linkedNoteId: json['linkedNoteId'] as String?,
      linkedNotePreview: json['linkedNotePreview'] as String? ?? '',
      title: json['title'] as String? ?? '',
      repeatType: RepeatType.values.firstWhere(
        (r) => r.name == repeatName,
        orElse: () => RepeatType.none,
      ),
      repeatDays: rawDays.map((e) => (e as num).toInt()).toList(),
      reminderTime: json['reminderTime'] as String?,
      dueDateKey: json['dueDateKey'] as String?,
      reminderAt: json['reminderAt'] == null
          ? null
          : DateTime.tryParse(json['reminderAt'] as String),
      alertLevel: AlertLevel.values.firstWhere(
        (a) => a.name == alertName,
        orElse: () => AlertLevel.standard,
      ),
      isCompleted: json['isCompleted'] as bool? ?? false,
      completedDateKey: json['completedDateKey'] as String?,
      lastCompletedDate: json['lastCompletedDate'] as String?,
      previousCompletedDate: json['previousCompletedDate'] as String?,
      currentStreak: (json['currentStreak'] as num?)?.toInt() ?? 0,
      isArchived: json['isArchived'] as bool? ?? false,
      isDeleted: json['isDeleted'] as bool? ?? false,
      deletedAt: json['deletedAt'] == null
          ? null
          : DateTime.tryParse(json['deletedAt'] as String),
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
