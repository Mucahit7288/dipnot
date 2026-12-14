import 'package:dipnot/app.dart';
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

  testWidgets('Dipnot renders 3 tabs and captures a note into Library search',
      (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: DipnotApp()));
    await tester.pumpAndSettle();

    expect(find.text('Bugün'), findsAtLeastNWidgets(1));
    expect(find.text('Kütüphane'), findsOneWidget);
    expect(find.text('Ayarlar'), findsOneWidget);

    // Open Quick Capture (+)
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('note_content_field')),
      'Küçük alışkanlıklar ısrarla birikir.',
    );
    final saveButton = find.byKey(const Key('save_capture_button'));
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    // Switch to Library tab and search without Turkish diacritics
    await tester.tap(find.text('Kütüphane'));
    await tester.pumpAndSettle();

    expect(find.text('Genel Alıntılar'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('library_search_field')),
      'israrla',
    );
    await tester.pumpAndSettle();

    expect(find.text('Küçük alışkanlıklar ısrarla birikir.'), findsOneWidget);
  });
}
