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

  Future<void> pumpDipnot(
    WidgetTester tester, {
    required ThemeMode themeMode,
    double textScale = 1.0,
  }) async {
    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final fixedNow = DateTime(2026, 12, 14, 10, 0);
    final store = InMemoryStore(nowProvider: () => fixedNow);
    DemoSeed.seed(store);
    store.updateSettings(store.settings.copyWith(themeMode: themeMode));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [inMemoryStoreProvider.overrideWithValue(store)],
        child: MediaQuery(
          data: MediaQueryData(
            size: const Size(412, 892),
            textScaler: TextScaler.linear(textScale),
          ),
          child: const DipnotApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('Accessibility guidelines pass on all 3 tabs (${mode.name})',
        (tester) async {
      final handle = tester.ensureSemantics();
      try {
        await pumpDipnot(tester, themeMode: mode);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));

        // Tab 2: Kütüphane
        await tester.tap(find.text('Kütüphane'));
        await tester.pumpAndSettle();

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));

        // Tab 3: Ayarlar (test top and scrolled bottom)
        await tester.tap(find.text('Ayarlar'));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Örnek Kitap & Alışkanlık Verisi Yükle'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      } finally {
        handle.dispose();
      }
    });
  }

  testWidgets('2.0x text scaling renders without overflow across tabs',
      (tester) async {
    await pumpDipnot(tester, themeMode: ThemeMode.light, textScale: 2.0);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Kütüphane'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Ayarlar'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
