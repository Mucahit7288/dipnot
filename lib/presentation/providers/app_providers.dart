import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/analytics/analytics_service.dart';
import '../../core/audio/sound_preview_service.dart';
import '../../core/firebase/firebase_bootstrap.dart';
import '../../core/utils/logical_date.dart';
import '../../data/auth/auth_service.dart';
import '../../data/in_memory/in_memory_store.dart';
import '../../data/notifications/notification_planner_service.dart';
import '../../domain/models/note.dart';
import '../../domain/models/source.dart';
import '../../domain/models/task.dart';
import '../../domain/models/user_settings.dart';
import '../../domain/repositories/note_repository.dart';
import '../../domain/repositories/settings_repository.dart';
import '../../domain/repositories/source_repository.dart';
import '../../domain/repositories/task_repository.dart';
import '../../domain/services/leitner_engine.dart';

final firebaseBootstrapProvider = Provider<FirebaseBootstrapResult>(
  (ref) => const FirebaseBootstrapResult(
    availability: FirebaseAvailability.unconfigured,
  ),
);

final sharedPreferencesProvider = Provider<SharedPreferences?>(
  (ref) => null,
);

final authServiceProvider = Provider<AuthService>((ref) {
  final fb = ref.watch(firebaseBootstrapProvider);
  return AuthService(firebaseAvailable: fb.isConfigured);
});

final authSummaryProvider = StreamProvider<AuthAccountSummary>((ref) {
  return ref.watch(authServiceProvider).watchSummary();
});

final soundPreviewServiceProvider = Provider<SoundPreviewService>((ref) {
  final service = SoundPreviewService();
  ref.onDispose(service.dispose);
  return service;
});

final notificationPlannerProvider = Provider<NotificationPlannerService>((ref) {
  return NotificationPlannerService();
});

final notificationStatusProvider = FutureProvider<NotificationStatus>((ref) {
  ref.watch(storeRevisionProvider);
  return ref.watch(notificationPlannerProvider).refreshPermissions();
});

final analyticsServiceProvider = Provider<AnalyticsService>((ref) {
  final store = ref.watch(inMemoryStoreProvider);
  return AnalyticsService(settingsReader: () => store.settings);
});

final inMemoryStoreProvider = Provider<InMemoryStore>((ref) {
  final store = InMemoryStore();
  ref.onDispose(store.dispose);
  return store;
});

class _StoreRevisionNotifier extends Notifier<int> {
  @override
  int build() {
    final store = ref.watch(inMemoryStoreProvider);
    void onChanged() => state = state + 1;
    store.addListener(onChanged);
    ref.onDispose(() => store.removeListener(onChanged));
    return 0;
  }
}

final storeRevisionProvider = NotifierProvider<_StoreRevisionNotifier, int>(
  _StoreRevisionNotifier.new,
);

final sourceRepositoryProvider = Provider<SourceRepository>(
  (ref) => InMemorySourceRepository(ref.watch(inMemoryStoreProvider)),
);

final noteRepositoryProvider = Provider<NoteRepository>(
  (ref) => InMemoryNoteRepository(ref.watch(inMemoryStoreProvider)),
);

final taskRepositoryProvider = Provider<TaskRepository>(
  (ref) => InMemoryTaskRepository(ref.watch(inMemoryStoreProvider)),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => InMemorySettingsRepository(ref.watch(inMemoryStoreProvider)),
);

final settingsProvider = Provider<UserSettings>((ref) {
  ref.watch(storeRevisionProvider);
  return ref.watch(settingsRepositoryProvider).getSettings();
});

final todayKeyProvider = Provider<String>((ref) {
  final store = ref.watch(inMemoryStoreProvider);
  final settings = ref.watch(settingsProvider);
  return logicalDateKey(store.now(), settings.dayStartHour);
});

class ExtraCardsCountNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void addMore([int amount = 5]) => state = state + amount;
  void reset() => state = 0;
}

final extraCardsCountProvider =
    NotifierProvider<ExtraCardsCountNotifier, int>(ExtraCardsCountNotifier.new);

class DailyCardsState {
  const DailyCardsState({
    required this.cards,
    required this.totalDueCount,
  });

  final List<Note> cards;
  final int totalDueCount;

  bool get hasBacklog => totalDueCount > cards.length;
}

final dueCardsProvider = Provider<DailyCardsState>((ref) {
  ref.watch(storeRevisionProvider);
  final todayKey = ref.watch(todayKeyProvider);
  final settings = ref.watch(settingsProvider);
  final extra = ref.watch(extraCardsCountProvider);
  final noteRepo = ref.watch(noteRepositoryProvider);

  final duePinned = noteRepo.getDuePinnedNotes(todayKey);
  final dueNormal = noteRepo.getDueNormalNotes(todayKey);
  final totalDue = duePinned.length + dueNormal.length;

  final cards = selectDailyCards(
    duePinned: duePinned,
    dueNormal: dueNormal,
    dailyLimit: settings.dailyCardLimit + extra,
  );

  return DailyCardsState(cards: cards, totalDueCount: totalDue);
});

final dueTasksProvider = Provider<List<Task>>((ref) {
  ref.watch(storeRevisionProvider);
  final todayKey = ref.watch(todayKeyProvider);
  return ref.watch(taskRepositoryProvider).getDueTasks(todayKey);
});

final allActiveTasksProvider = Provider<List<Task>>((ref) {
  ref.watch(storeRevisionProvider);
  return ref.watch(taskRepositoryProvider).getAllActiveTasks();
});

final activeSourcesProvider = Provider<List<Source>>((ref) {
  ref.watch(storeRevisionProvider);
  return ref.watch(sourceRepositoryProvider).getActiveSources();
});

final noteCountBySourceProvider = Provider<Map<String, int>>((ref) {
  ref.watch(storeRevisionProvider);
  final notes = ref.watch(noteRepositoryProvider).getActiveNotes();
  final counts = <String, int>{};
  for (final note in notes) {
    counts[note.sourceId] = (counts[note.sourceId] ?? 0) + 1;
  }
  return counts;
});

final archivedNotesProvider = Provider<List<Note>>((ref) {
  ref.watch(storeRevisionProvider);
  return ref.watch(noteRepositoryProvider).getArchivedNotes();
});

class SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String query) => state = query;
  void clear() => state = '';
}

final searchQueryProvider =
    NotifierProvider<SearchQueryNotifier, String>(SearchQueryNotifier.new);

final searchResultsProvider = Provider<List<Note>>((ref) {
  ref.watch(storeRevisionProvider);
  final query = ref.watch(searchQueryProvider);
  if (query.trim().isEmpty) return const [];
  return ref
      .watch(inMemoryStoreProvider)
      .searchIndex
      .search(query, includeArchived: true);
});
