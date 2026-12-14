import 'package:dipnot/domain/models/note.dart';
import 'package:dipnot/domain/services/note_search_index.dart';
import 'package:flutter_test/flutter_test.dart';

Note _note({
  required String id,
  required String content,
  String reflection = '',
  List<String> tags = const [],
  bool isArchived = false,
  bool isDeleted = false,
}) {
  final ts = DateTime(2026, 12, 14);
  return Note(
    id: id,
    sourceId: 'general',
    content: content,
    reflection: reflection,
    tags: tags,
    isArchived: isArchived,
    isDeleted: isDeleted,
    nextReviewDateKey: '2026-12-15',
    createdAt: ts,
    updatedAt: ts,
  );
}

void main() {
  group('InMemoryNoteSearchIndex', () {
    test('finds Turkish notes even when query folds accents or mixes I/İ', () {
      final index = InMemoryNoteSearchIndex();
      index.upsert(_note(
        id: 'n1',
        content: 'Israr ve küçük alışkanlıklar büyük sonuç verir.',
        tags: const ['alışkanlık'],
      ));
      index.upsert(_note(
        id: 'n2',
        content: 'Başka bir fikir.',
      ));

      expect(index.search('israr').map((n) => n.id).toList(), ['n1']);
      expect(index.search('ISRAR').map((n) => n.id).toList(), ['n1']);
      expect(index.search('#aliskanlik').map((n) => n.id).toList(), ['n1']);
    });

    test('removes tombstoned notes and respects includeArchived', () {
      final index = InMemoryNoteSearchIndex();
      final active = _note(id: 'n1', content: 'Atomik adım');
      final archived = _note(
        id: 'n2',
        content: 'Atomik arşiv',
        isArchived: true,
      );

      index.upsert(active);
      index.upsert(archived);

      expect(index.search('atomik').map((n) => n.id).toList(), ['n1']);
      expect(
        index.search('atomik', includeArchived: true).length,
        2,
      );

      index.upsert(active.copyWith(isDeleted: true, content: ''));
      expect(index.search('atomik'), isEmpty);
    });
  });
}
