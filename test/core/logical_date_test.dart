import 'package:dipnot/core/utils/logical_date.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('logicalDate & dateKey', () {
    test('returns same day when dayStartHour is 0', () {
      final dt = DateTime(2026, 12, 14, 0, 15);
      expect(logicalDateKey(dt, 0), '2026-12-14');
    });

    test('shifts to previous day before dayStartHour (Night Owl 04:00)', () {
      final beforeCutoff = DateTime(2026, 12, 14, 3, 59);
      final atCutoff = DateTime(2026, 12, 14, 4, 0);

      expect(logicalDateKey(beforeCutoff, 4), '2026-12-13');
      expect(logicalDateKey(atCutoff, 4), '2026-12-14');
    });

    test('handles month and year boundaries with calendar arithmetic', () {
      expect(addDays('2026-12-31', 1), '2027-01-01');
      expect(addDays('2026-03-01', -1), '2026-02-28');
      expect(addDays('2024-02-28', 1), '2024-02-29'); // leap year
    });

    test('computes ISO weekday and minDateKey accurately', () {
      // 2026-12-14 is Monday (1)
      expect(weekdayIso('2026-12-14'), 1);
      expect(minDateKey('2026-12-14', '2026-12-21'), '2026-12-14');
      expect(minDateKey('2026-12-25', '2026-12-21'), '2026-12-21');
    });
  });
}
