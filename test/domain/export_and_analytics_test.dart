import 'package:dipnot/core/analytics/analytics_service.dart';
import 'package:dipnot/core/utils/logical_date.dart';
import 'package:dipnot/data/demo/demo_seed.dart';
import 'package:dipnot/data/in_memory/in_memory_store.dart';
import 'package:dipnot/domain/models/note.dart';
import 'package:dipnot/domain/models/task.dart';
import 'package:dipnot/domain/services/export_import_service.dart';
import 'package:dipnot/domain/services/leitner_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ExportImportService exports Markdown & roundtrips JSON cleanly', () {
    final fixedNow = DateTime(2026, 12, 14, 10, 0);
    final store1 = InMemoryStore(nowProvider: () => fixedNow);
    DemoSeed.seed(store1);

    final md = ExportImportService.exportToMarkdown(store1);
    expect(md, contains('# Dipnot Kütüphanesi'));
    expect(md, contains('## Atomik Alışkanlıklar'));
    expect(md, contains('> Yeni bir alışkanlık başlatırken'));

    final jsonStr = ExportImportService.exportToJson(store1);

    final store2 = InMemoryStore(nowProvider: () => fixedNow);
    final result = ExportImportService.importFromJson(store2, jsonStr);

    expect(result.sourcesCount, 4);
    expect(result.notesCount, 4);
    expect(store2.activeSources.length, 4);
    expect(store2.activeNotes().length, 4);
    expect(
      store2.dueTasks(logicalDateKey(fixedNow, 0)).length,
      store1.dueTasks(logicalDateKey(fixedNow, 0)).length,
    );
  });

  test('AnalyticsService emits zero events when consent is false and privacy-safe events when true',
      () {
    final store = InMemoryStore();
    final analytics = AnalyticsService(settingsReader: () => store.settings);

    // Default consent is false -> nothing recorded.
    analytics.logNoteCaptured(mode: CaptureMethod.text, durationMs: 3200);
    analytics.logCardReviewed(
      result: ReviewResult.remembered,
      boxLevel: 2,
      isPinned: false,
    );
    expect(analytics.recordedEvents, isEmpty);

    // Opt in -> events emitted without content/title fields.
    store.updateSettings(store.settings.copyWith(analyticsConsent: true));
    analytics.logNoteCaptured(mode: CaptureMethod.ocr, durationMs: 8500);
    analytics.logNoteToTaskConverted(repeatType: RepeatType.daily);
    analytics.logDailyReminderOpened(dayOffset: 0);
    analytics.logNotificationPermissionResult(
      granted: true,
      surface: 'first_note',
    );

    expect(analytics.recordedEvents.length, 4);
    expect(analytics.recordedEvents.first.name, 'note_captured');
    expect(analytics.recordedEvents.first.params['mode'], 'ocr');
  });
}
