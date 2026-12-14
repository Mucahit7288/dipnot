import 'dart:math' as math;

import '../../core/utils/logical_date.dart';
import '../models/note.dart';

/// Leitner box intervals in days (`boxLevel` 1..6 -> interval days).
const kLeitnerIntervals = <int, int>{
  1: 1,
  2: 3,
  3: 7,
  4: 14,
  5: 30,
  6: 60,
};

const int kMinLeitnerBox = 1;
const int kMaxNormalLeitnerBox = 6;
const int kMaxPinnedLeitnerBox = 3;

enum ReviewResult { remembered, again }

class LeitnerReviewOutcome {
  const LeitnerReviewOutcome({
    required this.newBoxLevel,
    required this.nextReviewDateKey,
  });

  final int newBoxLevel;
  final String nextReviewDateKey;
}

/// Applies the deterministic Leitner rule from PRD 6.2.
///
/// - Normal `remembered`: `min(box + 1, 6)`
/// - Pinned `remembered`: `min(box + 1, 3)`
/// - `again`: `max(box - 2, 1)`
LeitnerReviewOutcome applyReview({
  required int currentBox,
  required bool isPinned,
  required ReviewResult result,
  required String todayKey,
}) {
  final clampedBox = currentBox.clamp(kMinLeitnerBox, kMaxNormalLeitnerBox);
  final maxBox = isPinned ? kMaxPinnedLeitnerBox : kMaxNormalLeitnerBox;

  final nextBox = switch (result) {
    ReviewResult.remembered => math.min(clampedBox + 1, maxBox),
    ReviewResult.again => math.max(clampedBox - 2, kMinLeitnerBox),
  };

  final intervalDays = kLeitnerIntervals[nextBox]!;
  return LeitnerReviewOutcome(
    newBoxLevel: nextBox,
    nextReviewDateKey: addDays(todayKey, intervalDays),
  );
}

/// Pins a note, capping its Leitner box at 3 and ensuring review within 7 days.
Note pinNote(Note note, String todayKey) {
  if (note.boxLevel > kMaxPinnedLeitnerBox) {
    final sevenDaysOut = addDays(todayKey, kLeitnerIntervals[kMaxPinnedLeitnerBox]!);
    return note.copyWith(
      isPinned: true,
      boxLevel: kMaxPinnedLeitnerBox,
      nextReviewDateKey: minDateKey(note.nextReviewDateKey, sevenDaysOut),
    );
  }
  return note.copyWith(isPinned: true);
}

/// Unpins a note while preserving its current box level and review date.
Note unpinNote(Note note) => note.copyWith(isPinned: false);

/// Selects today's review cards using the bidirectional 2+3 quota rule.
List<Note> selectDailyCards({
  required List<Note> duePinned,
  required List<Note> dueNormal,
  int dailyLimit = 5,
  int pinCap = 2,
}) {
  if (dailyLimit <= 0) return const [];

  final sortedPinned = [...duePinned]..sort(_compareNotesForQueue);
  final sortedNormal = [...dueNormal]..sort(_compareNotesForQueue);

  final initialPinnedTake = math.min(
    sortedPinned.length,
    math.min(pinCap, dailyLimit),
  );
  final selected = <Note>[...sortedPinned.take(initialPinnedTake)];

  final remainingAfterInitialPinned = dailyLimit - selected.length;
  final normalTake = math.min(sortedNormal.length, remainingAfterInitialPinned);
  selected.addAll(sortedNormal.take(normalTake));

  final stillRemaining = dailyLimit - selected.length;
  if (stillRemaining > 0 && sortedPinned.length > initialPinnedTake) {
    selected.addAll(
      sortedPinned.skip(initialPinnedTake).take(stillRemaining),
    );
  }

  return selected;
}

int _compareNotesForQueue(Note a, Note b) {
  final dateCmp = a.nextReviewDateKey.compareTo(b.nextReviewDateKey);
  if (dateCmp != 0) return dateCmp;
  return a.id.compareTo(b.id);
}
