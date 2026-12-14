import 'package:dipnot/domain/models/task.dart';
import 'package:dipnot/domain/services/task_schedule_engine.dart';
import 'package:flutter_test/flutter_test.dart';

Task _habit({
  RepeatType repeatType = RepeatType.daily,
  List<int> repeatDays = const [],
  String? lastCompletedDate,
  int currentStreak = 0,
}) {
  final ts = DateTime(2026, 12, 14);
  return Task(
    id: 't1',
    title: '10 sayfa oku',
    repeatType: repeatType,
    repeatDays: repeatDays,
    lastCompletedDate: lastCompletedDate,
    currentStreak: currentStreak,
    createdAt: ts,
    updatedAt: ts,
  );
}

void main() {
  group('isDueToday', () {
    test('matches weekly habits strictly by ISO weekday', () {
      // 2026-12-14 = Mon (1), 2026-12-15 = Tue (2), 2026-12-16 = Wed (3)
      final weekly = _habit(
        repeatType: RepeatType.weekly,
        repeatDays: const [1, 3, 5],
      );
      expect(isDueToday(weekly, '2026-12-14'), isTrue);
      expect(isDueToday(weekly, '2026-12-15'), isFalse);
      expect(isDueToday(weekly, '2026-12-16'), isTrue);
    });

    test('includes one-off tasks completed today and drops them next day', () {
      final ts = DateTime(2026, 12, 14);
      final oneOff = Task(
        id: 'o1',
        title: 'Özet çıkar',
        dueDateKey: '2026-12-14',
        createdAt: ts,
        updatedAt: ts,
      );
      expect(isDueToday(oneOff, '2026-12-14'), isTrue);

      final doneToday = completeOneOffTask(oneOff, '2026-12-14');
      expect(isDueToday(doneToday, '2026-12-14'), isTrue);
      expect(isDueToday(doneToday, '2026-12-15'), isFalse);
    });
  });

  group('weekly streak & offline-safe undo', () {
    test('unscheduled days do not break weekly habit streak', () {
      // Scheduled Mon(1), Wed(3), Fri(5). Completed Mon 2026-12-14.
      final afterMon = completeHabitForToday(
        _habit(repeatType: RepeatType.weekly, repeatDays: const [1, 3, 5]),
        '2026-12-14',
      );
      expect(afterMon.currentStreak, 1);

      // On Wed 2026-12-16 (before completing), streak is still alive.
      expect(displayStreak(afterMon, '2026-12-16'), 1);

      // Completing on Wed increments streak to 2.
      final afterWed = completeHabitForToday(afterMon, '2026-12-16');
      expect(afterWed.currentStreak, 2);
      expect(afterWed.previousCompletedDate, '2026-12-14');

      // Undoing Wed restores lastCompletedDate and streak without any DB reads.
      final undoneWed = undoHabitForToday(afterWed, '2026-12-16');
      expect(undoneWed.lastCompletedDate, '2026-12-14');
      expect(undoneWed.previousCompletedDate, isNull);
      expect(undoneWed.currentStreak, 1);

      // Re-completing Wed works cleanly again.
      final redoneWed = completeHabitForToday(undoneWed, '2026-12-16');
      expect(redoneWed.currentStreak, 2);
      expect(redoneWed.lastCompletedDate, '2026-12-16');
    });
  });
}
