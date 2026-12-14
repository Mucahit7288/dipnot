import 'dart:math' as math;

import '../../core/utils/logical_date.dart';
import '../models/task.dart';

/// Pure function determining whether [task] should appear in Today's list.
bool isDueToday(Task task, String todayKey) {
  if (task.isDeleted || task.isArchived) return false;

  switch (task.repeatType) {
    case RepeatType.none:
      if (!task.isCompleted) {
        return task.dueDateKey == null ||
            task.dueDateKey!.compareTo(todayKey) <= 0;
      }
      return task.completedDateKey == todayKey;
    case RepeatType.daily:
      return true;
    case RepeatType.weekly:
      return task.repeatDays.contains(weekdayIso(todayKey));
  }
}

/// Returns the most recent scheduled `YYYY-MM-DD` before [dateKey], or `null`
/// for one-off tasks or weekly tasks with no scheduled weekdays.
String? previousScheduledDay(Task task, String dateKey) {
  switch (task.repeatType) {
    case RepeatType.none:
      return null;
    case RepeatType.daily:
      return addDays(dateKey, -1);
    case RepeatType.weekly:
      if (task.repeatDays.isEmpty) return null;
      for (var offset = 1; offset <= 7; offset++) {
        final candidate = addDays(dateKey, -offset);
        if (task.repeatDays.contains(weekdayIso(candidate))) {
          return candidate;
        }
      }
      return null;
  }
}

/// Marks a recurring habit completed for [todayKey] without requiring reads.
Task completeHabitForToday(Task task, String todayKey) {
  if (!task.isHabit) {
    return completeOneOffTask(task, todayKey);
  }
  if (task.lastCompletedDate == todayKey) {
    return task;
  }

  final prevScheduled = previousScheduledDay(task, todayKey);
  final nextStreak = (prevScheduled != null && task.lastCompletedDate == prevScheduled)
      ? task.currentStreak + 1
      : 1;

  return task.copyWith(
    previousCompletedDate: task.lastCompletedDate,
    clearPreviousCompletedDate: task.lastCompletedDate == null,
    lastCompletedDate: todayKey,
    currentStreak: nextStreak,
  );
}

/// Reverts today's completion for a recurring habit (offline-safe undo).
Task undoHabitForToday(Task task, String todayKey) {
  if (!task.isHabit) {
    return undoOneOffTask(task);
  }
  if (task.lastCompletedDate != todayKey) {
    return task;
  }

  return task.copyWith(
    lastCompletedDate: task.previousCompletedDate,
    clearLastCompletedDate: task.previousCompletedDate == null,
    clearPreviousCompletedDate: true,
    currentStreak: math.max(task.currentStreak - 1, 0),
  );
}

/// Marks a one-off task completed for [todayKey].
Task completeOneOffTask(Task task, String todayKey) {
  return task.copyWith(
    isCompleted: true,
    completedDateKey: todayKey,
  );
}

/// Reverts completion on a one-off task.
Task undoOneOffTask(Task task) {
  return task.copyWith(
    isCompleted: false,
    clearCompletedDateKey: true,
  );
}

/// Returns the streak to display on [todayKey] without mutating storage.
///
/// Uncompleted habits keep their streak until the end of [todayKey] as long as
/// their [Task.lastCompletedDate] equals [todayKey] or [previousScheduledDay].
int displayStreak(Task task, String todayKey) {
  if (!task.isHabit || task.currentStreak <= 0) return 0;
  if (task.lastCompletedDate == todayKey) return task.currentStreak;

  final prevScheduled = previousScheduledDay(task, todayKey);
  if (prevScheduled != null && task.lastCompletedDate == prevScheduled) {
    return task.currentStreak;
  }
  return 0;
}
