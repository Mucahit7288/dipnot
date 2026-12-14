import 'package:dipnot/domain/models/note.dart';
import 'package:dipnot/domain/services/leitner_engine.dart';
import 'package:flutter_test/flutter_test.dart';

Note _makeNote({
  required String id,
  int box = 1,
  bool pinned = false,
  String nextDate = '2026-12-14',
}) {
  final ts = DateTime(2026, 12, 14);
  return Note(
    id: id,
    sourceId: 'general',
    content: 'Not $id',
    boxLevel: box,
    isPinned: pinned,
    nextReviewDateKey: nextDate,
    createdAt: ts,
    updatedAt: ts,
  );
}

void main() {
  const today = '2026-12-14';

  group('applyReview', () {
    test('normal remembered advances box up to 6 and schedules exact interval', () {
      final b1 = applyReview(
        currentBox: 1,
        isPinned: false,
        result: ReviewResult.remembered,
        todayKey: today,
      );
      expect(b1.newBoxLevel, 2);
      expect(b1.nextReviewDateKey, '2026-12-17'); // +3 days

      final b6 = applyReview(
        currentBox: 6,
        isPinned: false,
        result: ReviewResult.remembered,
        todayKey: today,
      );
      expect(b6.newBoxLevel, 6);
      expect(b6.nextReviewDateKey, '2027-02-12'); // +60 days
    });

    test('again steps back 2 boxes, minimum 1', () {
      expect(
        applyReview(
          currentBox: 2,
          isPinned: false,
          result: ReviewResult.again,
          todayKey: today,
        ).newBoxLevel,
        1,
      );
      expect(
        applyReview(
          currentBox: 5,
          isPinned: false,
          result: ReviewResult.again,
          todayKey: today,
        ).newBoxLevel,
        3,
      );
      expect(
        applyReview(
          currentBox: 6,
          isPinned: false,
          result: ReviewResult.again,
          todayKey: today,
        ).newBoxLevel,
        4,
      );
    });

    test('pinned note caps at box 3 (7 days max)', () {
      final outcome = applyReview(
        currentBox: 3,
        isPinned: true,
        result: ReviewResult.remembered,
        todayKey: today,
      );
      expect(outcome.newBoxLevel, 3);
      expect(outcome.nextReviewDateKey, '2026-12-21'); // +7 days
    });

    test('pinNote lowers box > 3 to 3 and clamps date within 7 days', () {
      final farNote = _makeNote(
        id: 'n1',
        box: 5,
        nextDate: '2027-01-10',
      );
      final pinned = pinNote(farNote, today);
      expect(pinned.isPinned, isTrue);
      expect(pinned.boxLevel, 3);
      expect(pinned.nextReviewDateKey, '2026-12-21');
    });
  });

  group('selectDailyCards bidirectional 2+3 quota', () {
    test('takes max 2 pinned when plenty of normal cards exist', () {
      final pinned = [
        _makeNote(id: 'p1', pinned: true, nextDate: '2026-12-10'),
        _makeNote(id: 'p2', pinned: true, nextDate: '2026-12-11'),
        _makeNote(id: 'p3', pinned: true, nextDate: '2026-12-12'),
      ];
      final normal = [
        _makeNote(id: 'n1', nextDate: '2026-12-10'),
        _makeNote(id: 'n2', nextDate: '2026-12-11'),
        _makeNote(id: 'n3', nextDate: '2026-12-12'),
        _makeNote(id: 'n4', nextDate: '2026-12-13'),
      ];

      final picked = selectDailyCards(duePinned: pinned, dueNormal: normal);
      expect(picked.map((n) => n.id).toList(), ['p1', 'p2', 'n1', 'n2', 'n3']);
    });

    test('fills empty pinned slots with normal cards and vice versa', () {
      final fewPinned = [_makeNote(id: 'p1', pinned: true)];
      final manyNormal = [
        _makeNote(id: 'n1'),
        _makeNote(id: 'n2'),
        _makeNote(id: 'n3'),
        _makeNote(id: 'n4'),
        _makeNote(id: 'n5'),
      ];
      expect(
        selectDailyCards(duePinned: fewPinned, dueNormal: manyNormal)
            .map((n) => n.id)
            .toList(),
        ['p1', 'n1', 'n2', 'n3', 'n4'],
      );

      final manyPinned = [
        _makeNote(id: 'p1', pinned: true),
        _makeNote(id: 'p2', pinned: true),
        _makeNote(id: 'p3', pinned: true),
        _makeNote(id: 'p4', pinned: true),
      ];
      final fewNormal = [_makeNote(id: 'n1')];
      expect(
        selectDailyCards(duePinned: manyPinned, dueNormal: fewNormal)
            .map((n) => n.id)
            .toList(),
        ['p1', 'p2', 'n1', 'p3', 'p4'],
      );
    });
  });
}
