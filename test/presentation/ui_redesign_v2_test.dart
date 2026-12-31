import 'package:dipnot/app.dart';
import 'package:dipnot/data/demo/demo_seed.dart';
import 'package:dipnot/data/in_memory/in_memory_store.dart';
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
      'Editorial v2 renders week strip, bento metrics, floating dock, and theme toggle',
      (tester) async {
    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final fixedNow = DateTime(2026, 12, 14, 10, 0);
    final store = InMemoryStore(nowProvider: () => fixedNow);
    DemoSeed.seed(store);
    store.updateSettings(store.settings.copyWith(themeMode: ThemeMode.light));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [inMemoryStoreProvider.overrideWithValue(store)],
        child: const DipnotApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 7-day rhythm strip and 2-column Bento KPI cards are visible with real data.
    expect(find.byKey(const Key('week_rhythm_strip')), findsOneWidget);
    expect(find.text('Pzt'), findsOneWidget);
    expect(find.text('Paz'), findsOneWidget);
    expect(find.byKey(const Key('bento_review_metric')), findsOneWidget);
    expect(find.byKey(const Key('bento_task_metric')), findsOneWidget);
    expect(find.text('Bugünkü Tekrar'), findsOneWidget);
    expect(find.text('Aktif Görevler'), findsOneWidget);

    // Floating dock retains a real circular FloatingActionButton and 3 tabs.
    expect(find.byType(FloatingActionButton), findsOneWidget);
    expect(find.text('Bugün'), findsAtLeastNWidgets(2));
    expect(find.text('Kütüphane'), findsOneWidget);
    expect(find.text('Ayarlar'), findsOneWidget);

    // Quick theme toggle flips light -> dark -> light immediately.
    await tester.tap(find.byKey(const Key('theme_toggle_button')));
    await tester.pumpAndSettle();
    expect(store.settings.themeMode, ThemeMode.dark);

    await tester.tap(find.byKey(const Key('theme_toggle_button')));
    await tester.pumpAndSettle();
    expect(store.settings.themeMode, ThemeMode.light);

    // Navigating across tabs keeps zero exceptions.
    await tester.tap(find.text('Kütüphane'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('library_search_field')), findsOneWidget);

    await tester.tap(find.text('Ayarlar'));
    await tester.pumpAndSettle();
    expect(find.text('Alarmlar & Ayarlar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
