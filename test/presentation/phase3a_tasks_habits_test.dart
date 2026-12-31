import 'package:dipnot/app.dart';
import 'package:dipnot/core/utils/logical_date.dart';
import 'package:dipnot/data/in_memory/in_memory_store.dart';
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

  testWidgets(
      'Phase 3a: overdue badge, 60-day habit heatmap, task editing, and Tab 3 schedule',
      (tester) async {
    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final fixedNow = DateTime(2026, 12, 14, 10, 0);
    final store = InMemoryStore(nowProvider: () => fixedNow);
    final todayKey = logicalDateKey(fixedNow, 0);

    final habit = store.createTask(
      title: 'Her akşam 10 sayfa oku',
      repeatType: RepeatType.daily,
      reminderTime: '21:00',
      alertLevel: AlertLevel.alarm,
    );
    store.recordCompletion(habit.id, addDays(todayKey, -1));
    store.recordCompletion(habit.id, addDays(todayKey, -2));

    store.createTask(
      title: 'Dünden kalan kitap özeti',
      repeatType: RepeatType.none,
      dueDateKey: addDays(todayKey, -1),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [inMemoryStoreProvider.overrideWithValue(store)],
        child: const DipnotApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Overdue badge appears for yesterday's uncompleted one-off task.
    expect(find.text('Gecikti'), findsOneWidget);
    expect(find.text('Her akşam 10 sayfa oku'), findsOneWidget);

    // Tap the habit to open TaskDetailSheet with 60-day heatmap.
    final habitFinder = find.text('Her akşam 10 sayfa oku');
    await tester.ensureVisible(habitFinder);
    await tester.pumpAndSettle();
    await tester.tap(habitFinder);
    await tester.pumpAndSettle();

    expect(find.text('Son 60 Günlük Geçmiş'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('edit_task_title_field')),
      'Her akşam 15 sayfa oku',
    );
    final saveBtn = find.byKey(const Key('save_edit_task_button'));
    await tester.ensureVisible(saveBtn);
    await tester.pumpAndSettle();
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    expect(find.text('Her akşam 15 sayfa oku'), findsOneWidget);

    // Switch to Tab 3 (Ayarlar) and verify Upcoming Reminders list.
    await tester.tap(find.text('Ayarlar'));
    await tester.pumpAndSettle();

    expect(find.text('Yaklaşan Hatırlatıcılar & Alışkanlıklar'), findsOneWidget);
    expect(find.text('1 / 40 alışkanlık slotu'), findsOneWidget);
    expect(find.text('Her akşam 15 sayfa oku'), findsOneWidget);
  });
}
