import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../../core/utils/logical_date.dart';
import '../../domain/models/note.dart';
import '../../domain/services/leitner_engine.dart';
import '../in_memory/in_memory_store.dart';

const String kAndroidWidgetProviderName = 'DipnotWidgetProvider';

@immutable
class HomeWidgetSnapshot {
  const HomeWidgetSnapshot({
    required this.quoteText,
    required this.quoteSource,
    required this.dueCardsCount,
    required this.dueTasksCount,
  });

  final String quoteText;
  final String quoteSource;
  final int dueCardsCount;
  final int dueTasksCount;
}

class HomeWidgetSyncService {
  const HomeWidgetSyncService._();

  static bool get _isSupportedMobile =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  /// Pure snapshot builder used both for native widget sync and in-app preview.
  static HomeWidgetSnapshot buildSnapshot(InMemoryStore store) {
    final todayKey = logicalDateKey(
      store.now(),
      store.settings.dayStartHour,
    );
    final duePinned = store.duePinnedNotes(todayKey);
    final dueNormal = store.dueNormalNotes(todayKey);
    final dueCards = selectDailyCards(
      duePinned: duePinned,
      dueNormal: dueNormal,
      dailyLimit: store.settings.dailyCardLimit,
    );
    final dueTasks = store.dueTasks(todayKey);
    final activeNotes = store.activeNotes();

    Note? featured;
    if (dueCards.isNotEmpty) {
      featured = dueCards.first;
    } else if (activeNotes.isNotEmpty) {
      featured = activeNotes.first;
    }

    final quoteText = featured != null
        ? featured.content
        : 'Okuduğun kitaptan ilk alıntını + ile yakala ve zihninde canlı tut.';
    final source = featured != null ? store.sourceById(featured.sourceId) : null;
    final quoteSource = featured == null
        ? 'Dipnot'
        : [
            source?.title ?? 'Genel Alıntılar',
            if (featured.pageNumber.isNotEmpty) 's. ${featured.pageNumber}',
          ].join(' · ');

    return HomeWidgetSnapshot(
      quoteText: quoteText,
      quoteSource: quoteSource,
      dueCardsCount: duePinned.length + dueNormal.length,
      dueTasksCount: dueTasks.where((t) {
        return t.isHabit ? t.lastCompletedDate != todayKey : !t.isCompleted;
      }).length,
    );
  }

  static Future<void> sync(InMemoryStore store) async {
    if (!_isSupportedMobile) return;
    final snap = buildSnapshot(store);
    try {
      await Future.wait([
        HomeWidget.saveWidgetData<String>('quote_text', snap.quoteText),
        HomeWidget.saveWidgetData<String>('quote_source', snap.quoteSource),
        HomeWidget.saveWidgetData<int>('due_cards_count', snap.dueCardsCount),
        HomeWidget.saveWidgetData<int>('due_tasks_count', snap.dueTasksCount),
      ]);
      await HomeWidget.updateWidget(androidName: kAndroidWidgetProviderName);
    } catch (e) {
      debugPrint('HomeWidget sync ignored: $e');
    }
  }

  static Future<bool> requestPinWidget() async {
    if (!Platform.isAndroid) return false;
    try {
      await HomeWidget.requestPinWidget(
        androidName: kAndroidWidgetProviderName,
      );
      return true;
    } catch (e) {
      debugPrint('requestPinWidget error: $e');
      return false;
    }
  }

  static StreamSubscription<Uri?>? listenForClicks(
    void Function(Uri uri) onUri,
  ) {
    if (!_isSupportedMobile) return null;
    try {
      HomeWidget.initiallyLaunchedFromHomeWidget().then((uri) {
        if (uri != null) onUri(uri);
      });
      return HomeWidget.widgetClicked.listen((uri) {
        if (uri != null) onUri(uri);
      });
    } catch (e) {
      debugPrint('HomeWidget click listener skipped: $e');
      return null;
    }
  }
}
