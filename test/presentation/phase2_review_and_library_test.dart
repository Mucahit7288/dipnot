import 'package:dipnot/app.dart';
import 'package:dipnot/core/utils/logical_date.dart';
import 'package:dipnot/data/in_memory/in_memory_store.dart';
import 'package:dipnot/domain/models/source.dart';
import 'package:dipnot/domain/models/task.dart';
import 'package:dipnot/presentation/providers/app_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('tr_TR');
  });

  testWidgets('Phase 2: review card with undo, note edit, linked task, and tag filter',
      (tester) async {
    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final fixedNow = DateTime(2026, 12, 14, 10, 0);
    final store = InMemoryStore(nowProvider: () => fixedNow);
    final todayKey = logicalDateKey(fixedNow, 0);

    final book = store.createSource(
      title: 'Atomik Alışkanlıklar',
      author: 'James Clear',
      type: SourceType.book,
      colorIndex: 1,
    );
    final note = store.createNote(
      sourceId: book.id,
      content: 'Küçük adımlar büyük fark yaratır.',
      tags: const ['alışkanlık'],
      todayKey: todayKey,
      dueImmediately: true,
    );
    store.createTask(
      title: 'Her akşam 10 sayfa oku',
      linkedNoteId: note.id,
      linkedNotePreview: 'Atomik Alışkanlıklar: "Küçük adımlar..."',
      repeatType: RepeatType.daily,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [inMemoryStoreProvider.overrideWithValue(store)],
        child: const DipnotApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Card appears in Today; tapping Hatırladım advances it and shows Undo.
    expect(find.text('Küçük adımlar büyük fark yaratır.'), findsAtLeastNWidgets(1));
    final rememberBtn = find.byKey(const Key('review_remembered_button'));
    await tester.ensureVisible(rememberBtn);
    await tester.pumpAndSettle();
    await tester.tap(rememberBtn);
    await tester.pumpAndSettle();

    expect(find.text('Geri Al'), findsOneWidget);
    expect(find.text('Harika, bugünün tekrarları tamamlandı!'), findsOneWidget);

    // Tap Geri Al to restore the card back to Box 1.
    await tester.tap(find.text('Geri Al'));
    await tester.pumpAndSettle();
    expect(find.text('Küçük adımlar büyük fark yaratır.'), findsAtLeastNWidgets(1));

    // 2. Open NoteDetailScreen and verify linked task + EditNoteSheet.
    await tester.tap(find.text('Küçük adımlar büyük fark yaratır.'));
    await tester.pumpAndSettle();

    expect(find.text('Bağlı Görev & Alışkanlıklar (1)'), findsOneWidget);
    expect(find.text('Her akşam 10 sayfa oku'), findsOneWidget);

    await tester.tap(find.byKey(const Key('edit_note_button')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('edit_note_content_field')),
      'Güncellenmiş alıntı metni.',
    );
    final saveBtn = find.byKey(const Key('save_edit_note_button'));
    await tester.ensureVisible(saveBtn);
    await tester.pumpAndSettle();
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    expect(find.text('Güncellenmiş alıntı metni.'), findsOneWidget);

    // Navigate back to Today, then switch to Library and filter by #alışkanlık chip.
    final backBtn = find.byTooltip('Geri');
    if (backBtn.evaluate().isNotEmpty) {
      await tester.tap(backBtn.first);
    } else {
      await tester.tap(find.byIcon(Icons.arrow_back).first);
    }
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kütüphane'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('#alışkanlık'));
    await tester.pumpAndSettle();
    expect(find.text('Güncellenmiş alıntı metni.'), findsOneWidget);
  });
}
