import 'dart:math' as math;

import '../../core/utils/logical_date.dart';
import '../models/note.dart';
import '../models/task.dart';
import '../models/user_settings.dart';

const int kIosMaxPendingNotifications = 64;
const int kReservedIosSlots = 4;
const int kDailySummaryDays = 7;
const int kHabitSlotWarningThreshold = 40;

enum ScheduledNotificationKind {
  dailySummary,
  habitDaily,
  habitWeekly,
  oneOffTask,
}

enum NotificationRepeatPattern {
  none,
  time,
  dayOfWeekAndTime,
}

class PlannedNotification {
  const PlannedNotification({
    required this.id,
    required this.slotKey,
    required this.kind,
    required this.title,
    required this.body,
    required this.scheduledLocal,
    required this.repeatPattern,
    required this.payload,
    this.isAlarm = false,
  });

  final int id;
  final String slotKey;
  final ScheduledNotificationKind kind;
  final String title;
  final String body;
  final DateTime scheduledLocal;
  final NotificationRepeatPattern repeatPattern;
  final String payload;
  final bool isAlarm;
}

class NotificationPlan {
  const NotificationPlan({
    required this.entries,
    required this.habitSlotCount,
    required this.oneOffBudget,
  });

  final List<PlannedNotification> entries;
  final int habitSlotCount;
  final int oneOffBudget;

  bool get exceedsHabitSlotWarning => habitSlotCount > kHabitSlotWarningThreshold;
}

/// Pure, deterministic notification planner implementing PRD v1.4 §6.3 & §6.4.
///
/// - Returns an empty plan if [notificationsGranted] is false.
/// - Schedules `summary_0`..`summary_6` (IDs `1000..1006`) only for days that
///   have at least one due, unreviewed note.
/// - Allocates 1 slot per daily habit and 1 slot per weekday for weekly habits;
///   habits already completed today start tomorrow.
/// - Fills remaining iOS 64-slot budget (`64 - 4 - 7 - habitSlots`) with
///   nearest upcoming one-off tasks having `reminderAt != null`.
NotificationPlan buildNotificationPlan({
  required bool notificationsGranted,
  required DateTime nowLocal,
  required UserSettings settings,
  required List<Note> activeNotes,
  required List<Task> activeTasks,
}) {
  if (!notificationsGranted) {
    return const NotificationPlan(
      entries: [],
      habitSlotCount: 0,
      oneOffBudget: 0,
    );
  }

  final entries = <PlannedNotification>[];
  final todayKey = logicalDateKey(nowLocal, settings.dayStartHour);
  final summaryTime = _parseHhMm(settings.dailyReviewTime, fallbackHour: 9);

  // 1. 7-day Daily Summary notifications (IDs 1000..1006)
  for (var offset = 0; offset < kDailySummaryDays; offset++) {
    final targetDayKey = addDays(todayKey, offset);
    final hasDueNoteOnDay = activeNotes.any(
      (n) =>
          !n.isDeleted &&
          !n.isArchived &&
          n.nextReviewDateKey.compareTo(targetDayKey) <= 0,
    );
    if (!hasDueNoteOnDay) continue;

    final dayDate = parseDateKey(targetDayKey);
    final fireAt = DateTime(
      dayDate.year,
      dayDate.month,
      dayDate.day,
      summaryTime.$1,
      summaryTime.$2,
    );
    if (!fireAt.isAfter(nowLocal)) continue;

    final body = offset == kDailySummaryDays - 1
        ? 'Bir süredir uğramadın, notların seni bekliyor.'
        : 'Bugün tekrar zamanı gelen Dipnot notların seni bekliyor.';

    entries.add(
      PlannedNotification(
        id: 1000 + offset,
        slotKey: 'summary_$offset',
        kind: ScheduledNotificationKind.dailySummary,
        title: 'Dipnot · Günün Hatırlamaları',
        body: body,
        scheduledLocal: fireAt,
        repeatPattern: NotificationRepeatPattern.none,
        payload: 'today',
      ),
    );
  }

  // 2. Recurring Habits
  var habitSlots = 0;
  final habitTasks = activeTasks
      .where((t) => !t.isDeleted && !t.isArchived && t.isHabit && t.reminderTime != null)
      .toList()
    ..sort((a, b) => a.id.compareTo(b.id));

  for (final task in habitTasks) {
    final time = _parseHhMm(task.reminderTime!, fallbackHour: 21);
    final doneToday = task.lastCompletedDate == todayKey;
    final payload =
        task.alertLevel == AlertLevel.alarm ? 'alarm:${task.id}' : 'task:${task.id}';

    if (task.repeatType == RepeatType.daily) {
      habitSlots += 1;
      var fireAt = DateTime(
        nowLocal.year,
        nowLocal.month,
        nowLocal.day,
        time.$1,
        time.$2,
      );
      if (doneToday || !fireAt.isAfter(nowLocal)) {
        fireAt = DateTime(
          fireAt.year,
          fireAt.month,
          fireAt.day + 1,
          time.$1,
          time.$2,
        );
      }

      entries.add(
        PlannedNotification(
          id: _stableId('habit_${task.id}_daily'),
          slotKey: 'habit_${task.id}_daily',
          kind: ScheduledNotificationKind.habitDaily,
          title: task.title,
          body: task.linkedNotePreview.isNotEmpty
              ? task.linkedNotePreview
              : 'Günlük Dipnot alışkanlığın zamanı geldi.',
          scheduledLocal: fireAt,
          repeatPattern: NotificationRepeatPattern.time,
          payload: payload,
          isAlarm: task.alertLevel == AlertLevel.alarm,
        ),
      );
    } else if (task.repeatType == RepeatType.weekly) {
      final sortedDays = [...task.repeatDays]..sort();
      for (final weekday in sortedDays) {
        if (weekday < 1 || weekday > 7) continue;
        habitSlots += 1;
        var fireAt = _nextWeekdayOccurrence(
          nowLocal: nowLocal,
          isoWeekday: weekday,
          hour: time.$1,
          minute: time.$2,
          skipToday: doneToday,
        );

        entries.add(
          PlannedNotification(
            id: _stableId('habit_${task.id}_w$weekday'),
            slotKey: 'habit_${task.id}_w$weekday',
            kind: ScheduledNotificationKind.habitWeekly,
            title: task.title,
            body: task.linkedNotePreview.isNotEmpty
                ? task.linkedNotePreview
                : 'Haftalık Dipnot alışkanlığın seni bekliyor.',
            scheduledLocal: fireAt,
            repeatPattern: NotificationRepeatPattern.dayOfWeekAndTime,
            payload: payload,
            isAlarm: task.alertLevel == AlertLevel.alarm,
          ),
        );
      }
    }
  }

  // 3. One-off tasks within remaining iOS 64-slot budget
  final oneOffBudget = math.max(
    0,
    kIosMaxPendingNotifications -
        kReservedIosSlots -
        kDailySummaryDays -
        habitSlots,
  );

  final oneOffTasks = activeTasks
      .where(
        (t) =>
            !t.isDeleted &&
            !t.isArchived &&
            !t.isHabit &&
            !t.isCompleted &&
            t.reminderAt != null &&
            t.reminderAt!.isAfter(nowLocal),
      )
      .toList()
    ..sort((a, b) => a.reminderAt!.compareTo(b.reminderAt!));

  for (final task in oneOffTasks.take(oneOffBudget)) {
    final payload =
        task.alertLevel == AlertLevel.alarm ? 'alarm:${task.id}' : 'task:${task.id}';
    entries.add(
      PlannedNotification(
        id: _stableId('task_${task.id}'),
        slotKey: 'task_${task.id}',
        kind: ScheduledNotificationKind.oneOffTask,
        title: task.title,
        body: task.linkedNotePreview.isNotEmpty
            ? task.linkedNotePreview
            : 'Planladığın görev hatırlatıcısı.',
        scheduledLocal: task.reminderAt!,
        repeatPattern: NotificationRepeatPattern.none,
        payload: payload,
        isAlarm: task.alertLevel == AlertLevel.alarm,
      ),
    );
  }

  return NotificationPlan(
    entries: entries,
    habitSlotCount: habitSlots,
    oneOffBudget: oneOffBudget,
  );
}

(int, int) _parseHhMm(String raw, {required int fallbackHour}) {
  final parts = raw.split(':');
  if (parts.length != 2) return (fallbackHour, 0);
  final h = int.tryParse(parts[0]) ?? fallbackHour;
  final m = int.tryParse(parts[1]) ?? 0;
  return (h.clamp(0, 23), m.clamp(0, 59));
}

DateTime _nextWeekdayOccurrence({
  required DateTime nowLocal,
  required int isoWeekday,
  required int hour,
  required int minute,
  required bool skipToday,
}) {
  final todayStart = DateTime(nowLocal.year, nowLocal.month, nowLocal.day);
  var deltaDays = (isoWeekday - nowLocal.weekday + 7) % 7;
  var candidate = DateTime(
    todayStart.year,
    todayStart.month,
    todayStart.day + deltaDays,
    hour,
    minute,
  );
  if (!candidate.isAfter(nowLocal) || (deltaDays == 0 && skipToday)) {
    candidate = DateTime(
      candidate.year,
      candidate.month,
      candidate.day + 7,
      hour,
      minute,
    );
  }
  return candidate;
}

int _stableId(String key) {
  // Deterministic 31-bit positive integer outside 1000..1006 summary range.
  var hash = 2166136261;
  for (final code in key.codeUnits) {
    hash ^= code;
    hash = (hash * 16777619) & 0x7fffffff;
  }
  final normalized = (hash % 2000000000) + 2000;
  return normalized;
}
