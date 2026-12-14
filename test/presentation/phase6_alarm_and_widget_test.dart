import 'package:dipnot/app.dart';
import 'package:dipnot/core/utils/logical_date.dart';
import 'package:dipnot/data/demo/demo_seed.dart';
import 'package:dipnot/data/in_memory/in_memory_store.dart';
import 'package:dipnot/data/widget/home_widget_sync_service.dart';
import 'package:dipnot/domain/models/task.dart';
import 'package:dipnot/presentation/providers/app_providers.dart';
import 'package:dipnot/presentation/screens/alarm_ringing_screen.dart';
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

  test('HomeWidgetSyncService.buildSnapshot reflects due quote and counts', () {
    final fixedNow = DateTime(2026, 12, 14, 10, 0);
    final store = InMemoryStore(nowProvider: () => fixedNow);

    final emptySnap = HomeWidgetSyncService.buildSnapshot(store);
    expect(emptySnap.dueCardsCount, 0);
    expect(emptySnap.dueTasksCount, 0);
    expect(emptySnap.quoteSource, 'Dipnot');

    DemoSeed.seed(store);
    final seededSnap = HomeWidgetSyncService.buildSnapshot(store);
    expect(seededSnap.dueCardsCount, 4);
    expect(seededSnap.dueTasksCount, 3);
    expect(seededSnap.quoteSource, contains('Atomik Alışkanlıklar'));
  });

  testWidgets('AlarmRingingScreen marks real task completed and Settings previews widget',
      (tester) async {
    final fixedNow = DateTime(2026, 12, 14, 10, 0);
    final store = InMemoryStore(nowProvider: () => fixedNow);
    final todayKey = logicalDateKey(fixedNow, 0);
    final task = store.createTask(
      title: 'Akşam 10 sayfa oku',
      linkedNotePreview: 'Atomik Alışkanlıklar: "2 dakika kuralı"',
      repeatType: RepeatType.daily,
      reminderTime: '21:00',
      alertLevel: AlertLevel.alarm,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [inMemoryStoreProvider.overrideWithValue(store)],
        child: MaterialApp(
          home: AlarmRingingScreen(taskId: task.id),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Akşam 10 sayfa oku'), findsOneWidget);
    expect(
      find.text('Atomik Alışkanlıklar: "2 dakika kuralı"'),
      findsOneWidget,
    );
    expect(find.text('5 dk Ertele'), findsOneWidget);
    expect(find.text('10 dk Ertele'), findsOneWidget);

    await tester.tap(find.text('Tamamla & Kapat'));
    await tester.pump(const Duration(milliseconds: 100));

    final updated = store.taskById(task.id)!;
    expect(updated.lastCompletedDate, todayKey);
    expect(updated.currentStreak, 1);
  });

  testWidgets('Settings renders HomeWidgetPreviewCard and opens alarm preview',
      (tester) async {
    final store = InMemoryStore();
    DemoSeed.seed(store);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [inMemoryStoreProvider.overrideWithValue(store)],
        child: const DipnotApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ayarlar'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('GÜNÜN DİPNOTU'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('GÜNÜN DİPNOTU'), findsOneWidget);
    expect(find.text('Ana Ekrana Ekle'), findsOneWidget);

    final previewBtn = find.byKey(const Key('preview_fullscreen_alarm_button'));
    await tester.scrollUntilVisible(
      previewBtn,
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(previewBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Tamamla & Kapat'), findsOneWidget);
  });
}
