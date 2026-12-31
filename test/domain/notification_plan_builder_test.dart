import 'dart:io';

import 'package:dipnot/core/audio/sound_catalog.dart';
import 'package:dipnot/domain/models/note.dart';
import 'package:dipnot/domain/models/task.dart';
import 'package:dipnot/domain/models/user_settings.dart';
import 'package:dipnot/domain/services/notification_plan_builder.dart';
import 'package:flutter_test/flutter_test.dart';

Note _note(String id, String nextDate) {
  final ts = DateTime(2026, 12, 14);
  return Note(
    id: id,
    sourceId: 'general',
    content: 'Not $id',
    nextReviewDateKey: nextDate,
    createdAt: ts,
    updatedAt: ts,
  );
}

void main() {
  const settings = UserSettings(dailyReviewTime: '09:00');
  final now = DateTime(2026, 12, 14, 8, 0);

  test('returns empty plan when notification permission is denied', () {
    final plan = buildNotificationPlan(
      notificationsGranted: false,
      nowLocal: now,
      settings: settings,
      activeNotes: [_note('n1', '2026-12-14')],
      activeTasks: const [],
    );
    expect(plan.entries, isEmpty);
  });

  test('schedules 7-day summary only on days with due notes and uses day-7 copy',
      () {
    // Only due starting 2026-12-16 -> summary_0 and summary_1 skipped,
    // summary_2..summary_6 scheduled.
    final plan = buildNotificationPlan(
      notificationsGranted: true,
      nowLocal: now,
      settings: settings,
      activeNotes: [_note('n1', '2026-12-16')],
      activeTasks: const [],
    );

    final summaries = plan.entries
        .where((e) => e.kind == ScheduledNotificationKind.dailySummary)
        .toList();
    expect(summaries.length, 5);
    expect(summaries.first.slotKey, 'summary_2');
    expect(summaries.last.slotKey, 'summary_6');
    expect(
      summaries.last.body,
      'Bir süredir uğramadın, notların seni bekliyor.',
    );
  });

  test('completed habit today skips today and starts tomorrow', () {
    final habit = Task(
      id: 'h1',
      title: '10 sayfa oku',
      repeatType: RepeatType.daily,
      reminderTime: '21:00',
      lastCompletedDate: '2026-12-14',
      createdAt: now,
      updatedAt: now,
    );

    final plan = buildNotificationPlan(
      notificationsGranted: true,
      nowLocal: now,
      settings: settings,
      activeNotes: const [],
      activeTasks: [habit],
    );

    expect(plan.habitSlotCount, 1);
    final entry = plan.entries.single;
    expect(entry.scheduledLocal, DateTime(2026, 12, 15, 21, 0));
    expect(entry.repeatPattern, NotificationRepeatPattern.time);
  });

  test('enforces iOS 64-slot budget and flags >40 habit slot warning', () {
    // 7 weekly habits x 6 days = 42 habit slots -> exceeds 40!
    // Remaining budget for one-off = 64 - 4 - 7 - 42 = 11.
    final habits = List.generate(
      7,
      (i) => Task(
        id: 'h$i',
        title: 'Habit $i',
        repeatType: RepeatType.weekly,
        repeatDays: const [1, 2, 3, 4, 5, 6],
        reminderTime: '20:00',
        createdAt: now,
        updatedAt: now,
      ),
    );
    final oneOffs = List.generate(
      20,
      (i) => Task(
        id: 'o$i',
        title: 'Task $i',
        reminderAt: now.add(Duration(hours: 20 - i)),
        createdAt: now,
        updatedAt: now,
      ),
    );

    final plan = buildNotificationPlan(
      notificationsGranted: true,
      nowLocal: now,
      settings: settings,
      activeNotes: const [],
      activeTasks: [...habits, ...oneOffs],
    );

    expect(plan.habitSlotCount, 42);
    expect(plan.exceedsHabitSlotWarning, isTrue);
    expect(plan.oneOffBudget, 11);

    final scheduledOneOffs = plan.entries
        .where((e) => e.kind == ScheduledNotificationKind.oneOffTask)
        .toList();
    expect(scheduledOneOffs.length, 11);
    // Nearest tasks (lowest reminderAt) are kept first.
    expect(scheduledOneOffs.first.title, 'Task 19');
  });

  test('all cataloged notification and alarm WAV files exist on disk', () {
    expect(SoundCatalog.notificationSounds.length, 5);
    expect(SoundCatalog.alarmSounds.length, 5);

    for (final sound in [
      ...SoundCatalog.notificationSounds,
      ...SoundCatalog.alarmSounds,
    ]) {
      final assetFile = File('assets/${sound.assetPath}');
      final rawFile =
          File('android/app/src/main/res/raw/${sound.androidRawResource}.wav');
      expect(assetFile.existsSync(), isTrue);
      expect(rawFile.existsSync(), isTrue);

      final bytes = assetFile.readAsBytesSync();
      expect(bytes.length, greaterThan(44));
      expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WAVE');
      expect(sound.durationLabel, isNotEmpty);
    }
  });
}
