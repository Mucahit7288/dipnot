/// Pure calendar-arithmetic helpers for Dipnot's logical day and date keys.
DateTime logicalDate(DateTime nowLocal, int dayStartHour) {
  final base = DateTime(nowLocal.year, nowLocal.month, nowLocal.day);
  return nowLocal.hour < dayStartHour
      ? DateTime(base.year, base.month, base.day - 1)
      : base;
}

/// Formats a [DateTime] into a `YYYY-MM-DD` date key.
String dateKey(DateTime d) {
  final year = d.year.toString().padLeft(4, '0');
  final month = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

/// Computes the `YYYY-MM-DD` logical date key for [nowLocal] and [dayStartHour].
String logicalDateKey(DateTime nowLocal, int dayStartHour) =>
    dateKey(logicalDate(nowLocal, dayStartHour));

/// Parses a `YYYY-MM-DD` date key into a local calendar [DateTime].
DateTime parseDateKey(String key) {
  final parts = key.split('-');
  if (parts.length != 3) {
    throw FormatException('Invalid date key format: $key');
  }
  return DateTime(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
}

/// Adds [days] calendar days to a `YYYY-MM-DD` [key] without DST drift.
String addDays(String key, int days) {
  final d = parseDateKey(key);
  return dateKey(DateTime(d.year, d.month, d.day + days));
}

/// Returns the ISO-8601 weekday (`1` = Monday .. `7` = Sunday) for [key].
int weekdayIso(String key) => parseDateKey(key).weekday;

/// Returns the earlier of two `YYYY-MM-DD` date keys.
String minDateKey(String a, String b) => a.compareTo(b) <= 0 ? a : b;
