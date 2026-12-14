import 'package:dipnot/data/firestore/delta_sync_service.dart';
import 'package:dipnot/data/firestore/firestore_repositories.dart';
import 'package:dipnot/domain/models/source.dart';
import 'package:dipnot/domain/models/task.dart';
import 'package:dipnot/domain/services/leitner_engine.dart';
import 'package:dipnot/domain/services/note_search_index.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late FakeFirebaseFirestore fakeDb;
  late FirestoreUserStore userStore;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    fakeDb = FakeFirebaseFirestore();
    userStore = FirestoreUserStore(firestore: fakeDb, uid: 'user_1');
  });

  test('ensureGeneralSource creates sources/general idempotently', () async {
    await userStore.ensureGeneralSource();
    await userStore.ensureGeneralSource();

    final doc = await userStore.sourcesCol.doc(kGeneralSourceId).get();
    expect(doc.exists, isTrue);
    expect(doc.data()?['isSystem'], isTrue);
    expect(doc.data()?['title'], 'Genel Alıntılar');
  });

  test('note tombstone clears content while preserving linkedNotePreview on task',
      () async {
    await userStore.ensureGeneralSource();
    final note = await userStore.createNote(
      sourceId: kGeneralSourceId,
      content: 'İki dakika kuralı başlama sürtünmesini kırar.',
      reflection: 'Akşam okuma rutini için uygula',
      tags: const ['alışkanlık'],
      nextReviewDateKey: '2026-12-15',
    );

    final task = await userStore.createTask(
      Task(
        id: '',
        linkedNoteId: note.id,
        linkedNotePreview: 'Genel Alıntılar: "İki dakika kuralı..."',
        title: 'Her akşam 2 dk oku',
        repeatType: RepeatType.daily,
        createdAt: DateTime(2026, 12, 14),
        updatedAt: DateTime(2026, 12, 14),
      ),
    );

    await userStore.deleteNote(note.id);

    final deletedNoteDoc = await userStore.notesCol.doc(note.id).get();
    expect(deletedNoteDoc.data()?['isDeleted'], isTrue);
    expect(deletedNoteDoc.data()?['content'], '');
    expect(deletedNoteDoc.data()?['reflection'], '');
    expect(deletedNoteDoc.data()?['tags'], isEmpty);

    final updatedTaskDoc = await userStore.tasksCol.doc(task.id).get();
    expect(updatedTaskDoc.data()?['linkedNoteId'], isNull);
    expect(
      updatedTaskDoc.data()?['linkedNotePreview'],
      'Genel Alıntılar: "İki dakika kuralı..."',
    );
  });

  test('deleteSource supports move and cascade modes cleanly', () async {
    await userStore.ensureGeneralSource();
    final bookA = await userStore.createSource(title: 'Kitap A');
    final bookB = await userStore.createSource(title: 'Kitap B');

    final movedNote = await userStore.createNote(
      sourceId: bookA.id,
      content: 'Taşınacak not',
      nextReviewDateKey: '2026-12-15',
    );
    final cascadedNote = await userStore.createNote(
      sourceId: bookB.id,
      content: 'Silinecek not',
      nextReviewDateKey: '2026-12-15',
    );

    await userStore.deleteSource(bookA.id, PendingDeleteMode.move);
    await userStore.deleteSource(bookB.id, PendingDeleteMode.cascade);

    final movedDoc = await userStore.notesCol.doc(movedNote.id).get();
    expect(movedDoc.data()?['isDeleted'], isFalse);
    expect(movedDoc.data()?['sourceId'], kGeneralSourceId);

    final cascadedDoc = await userStore.notesCol.doc(cascadedNote.id).get();
    expect(cascadedDoc.data()?['isDeleted'], isTrue);
    expect(cascadedDoc.data()?['content'], '');

    final deletedSourceA = await userStore.sourcesCol.doc(bookA.id).get();
    expect(deletedSourceA.data()?['isDeleted'], isTrue);
    expect(deletedSourceA.data()?['pendingDelete'], isNull);
    expect(deletedSourceA.data()?['title'], '');
  });

  test('reviewNote preserves updatedAt while updating Leitner box', () async {
    final note = await userStore.createNote(
      sourceId: kGeneralSourceId,
      content: 'Israr bileşik etki üretir.',
      nextReviewDateKey: '2026-12-14',
    );
    final beforeSnap = await userStore.notesCol.doc(note.id).get();
    final beforeUpdatedAt = beforeSnap.data()?['updatedAt'];

    final reviewed = await userStore.reviewNote(
      note,
      ReviewResult.remembered,
      '2026-12-14',
    );
    expect(reviewed.boxLevel, 2);
    expect(reviewed.nextReviewDateKey, '2026-12-17');

    final afterSnap = await userStore.notesCol.doc(note.id).get();
    expect(afterSnap.data()?['updatedAt'], equals(beforeUpdatedAt));
    expect(afterSnap.data()?['boxLevel'], 2);
  });

  test('habit WriteBatch completion & undo updates completions subcollection',
      () async {
    final habit = await userStore.createTask(
      Task(
        id: '',
        title: '10 sayfa oku',
        repeatType: RepeatType.daily,
        createdAt: DateTime(2026, 12, 14),
        updatedAt: DateTime(2026, 12, 14),
      ),
    );

    final completed = await userStore.toggleTaskCompletion(habit, '2026-12-14');
    expect(completed.currentStreak, 1);
    expect(completed.lastCompletedDate, '2026-12-14');

    final compDoc = await userStore.tasksCol
        .doc(habit.id)
        .collection('completions')
        .doc('2026-12-14')
        .get();
    expect(compDoc.exists, isTrue);

    final undone = await userStore.toggleTaskCompletion(completed, '2026-12-14');
    expect(undone.currentStreak, 0);
    expect(undone.lastCompletedDate, isNull);

    final compDocAfterUndo = await userStore.tasksCol
        .doc(habit.id)
        .collection('completions')
        .doc('2026-12-14')
        .get();
    expect(compDocAfterUndo.exists, isFalse);
  });

  test('DeltaSyncService syncs incrementally, handles tombstones, and full-reindexes after 25 days',
      () async {
    final prefs = await SharedPreferences.getInstance();
    final index = InMemoryNoteSearchIndex();
    var currentNow = DateTime(2026, 12, 14, 12, 0);

    final sync = DeltaSyncService(
      firestore: fakeDb,
      uid: 'user_1',
      searchIndex: index,
      prefs: prefs,
      nowProvider: () => currentNow,
    );

    final n1 = await userStore.createNote(
      sourceId: kGeneralSourceId,
      content: 'İlk not ısrar üzerine',
      nextReviewDateKey: '2026-12-15',
    );
    await sync.syncOnce();
    expect(index.search('israr').length, 1);
    expect(sync.readCursor(), isNotNull);

    // Second client writes n2 later; incremental sync picks up only n2.
    await Future<void>.delayed(const Duration(milliseconds: 10));
    final n2 = await userStore.createNote(
      sourceId: kGeneralSourceId,
      content: 'İkinci not odak üzerine',
      nextReviewDateKey: '2026-12-15',
    );
    final delta = await sync.syncOnce();
    expect(delta.any((n) => n.id == n2.id), isTrue);
    expect(index.search('odak').length, 1);

    // Tombstone n1 removes it from search index on next delta sync.
    await Future<void>.delayed(const Duration(milliseconds: 10));
    await userStore.deleteNote(n1.id);
    await sync.syncOnce();
    expect(index.search('israr'), isEmpty);

    // Advance clock 26 days -> triggers full reindex.
    currentNow = currentNow.add(const Duration(days: 26));
    expect(sync.needsFullReindex(), isTrue);
    final full = await sync.syncOnce();
    expect(full.length, 1);
    expect(full.first.id, n2.id);
  });
}
