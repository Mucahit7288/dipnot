import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/design/design_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/logical_date.dart';
import '../../data/demo/demo_seed.dart';
import '../../domain/models/note.dart';
import '../../domain/models/task.dart';
import '../../domain/services/leitner_engine.dart';
import '../../domain/services/task_schedule_engine.dart';
import '../providers/app_providers.dart';
import '../widgets/dipnot_ui_kit.dart';
import '../widgets/quick_capture_sheet.dart';
import '../widgets/review_card_deck.dart';
import '../widgets/task_detail_sheet.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  void _onCardReviewed(
    BuildContext context,
    WidgetRef ref,
    Note previous,
    Note updated,
    ReviewResult result,
  ) {
    final label = result == ReviewResult.remembered
        ? 'Basamak ${updated.boxLevel}\'e ilerledi (${updated.nextReviewDateKey})'
        : 'Tekrar kuyruğu Basamak ${updated.boxLevel}\'e alındı';

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 4),
          content: Text(label),
          action: SnackBarAction(
            label: 'Geri Al',
            onPressed: () {
              ref.read(noteRepositoryProvider).restoreNoteSnapshot(previous);
            },
          ),
        ),
      );
  }

  void _toggleTheme(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    ref
        .read(settingsRepositoryProvider)
        .updateThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.dipnotColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final todayKey = ref.watch(todayKeyProvider);
    final settings = ref.watch(settingsProvider);
    final dailyCards = ref.watch(dueCardsProvider);
    final dueTasks = ref.watch(dueTasksProvider);
    final allActiveTasks = ref.watch(allActiveTasksProvider);
    final taskRepo = ref.watch(taskRepositoryProvider);
    final allNotes = ref.watch(noteRepositoryProvider).getActiveNotes();

    final reviewedToday = allNotes.where((n) {
      if (n.lastReviewedAt == null) return false;
      return logicalDateKey(n.lastReviewedAt!, settings.dayStartHour) ==
          todayKey;
    }).length;
    final targetCount = reviewedToday + dailyCards.cards.length;
    final reviewProgress =
        targetCount > 0 ? (reviewedToday / targetCount).clamp(0.0, 1.0) : 0.0;

    // Collect real active date keys for the 7-day rhythm strip.
    final activeDateKeys = <String>{};
    for (final note in allNotes) {
      if (note.lastReviewedAt != null) {
        activeDateKeys
            .add(logicalDateKey(note.lastReviewedAt!, settings.dayStartHour));
      }
    }
    var bestStreak = 0;
    for (final task in allActiveTasks) {
      if (task.lastCompletedDate != null) {
        activeDateKeys.add(task.lastCompletedDate!);
      }
      for (final completion in taskRepo.getCompletions(task.id)) {
        activeDateKeys.add(completion.dateKey);
      }
      bestStreak = math.max(bestStreak, displayStreak(task, todayKey));
    }

    final completedDueTasks = dueTasks.where((t) {
      return t.isHabit ? t.lastCompletedDate == todayKey : t.isCompleted;
    }).length;

    final formattedDate =
        DateFormat('d MMMM EEEE', 'tr_TR').format(parseDateKey(todayKey));
    final notifStatus = ref.watch(notificationStatusProvider).value;
    final isMobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
    final showDeniedBanner = isMobile &&
        notifStatus != null &&
        !notifStatus.notificationsGranted &&
        !settings.notificationDeniedBannerDismissed &&
        (allNotes.isNotEmpty || dueTasks.isNotEmpty);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(
            bottom: DipnotDesignConfig.listBottomPadding,
          ),
          children: [
            DipnotEditorialHeader(
              eyebrow: formattedDate,
              title: 'Bugün',
              trailing: DipnotHeaderIconButton(
                key: const Key('theme_toggle_button'),
                icon: isDark
                    ? Icons.light_mode_outlined
                    : Icons.dark_mode_outlined,
                tooltip: 'Temayı değiştir',
                onPressed: () => _toggleTheme(context, ref),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: DipnotDesignConfig.pageHorizontalPadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DipnotWeekRhythmStrip(
                    todayKey: todayKey,
                    activeDateKeys: activeDateKeys,
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final stackVertically = constraints.maxWidth < 310 ||
                          MediaQuery.textScalerOf(context).scale(14) > 21;
                      final reviewCard = DipnotBentoMetricCard(
                        key: const Key('bento_review_metric'),
                        icon: Icons.auto_stories_outlined,
                        label: 'Bugünkü Tekrar',
                        value: targetCount > 0
                            ? '$reviewedToday / $targetCount'
                            : '0',
                        progress: targetCount > 0 ? reviewProgress : null,
                        subtitle: targetCount > 0
                            ? (dailyCards.cards.isEmpty
                                ? 'Bugünlük tamam'
                                : '${dailyCards.cards.length} kart sırada')
                            : 'Tekrar bekleyen yok',
                        tinted: true,
                      );
                      final taskCard = DipnotBentoMetricCard(
                        key: const Key('bento_task_metric'),
                        icon: Icons.check_circle_outline,
                        label: 'Aktif Görevler',
                        value: '${dueTasks.length}',
                        subtitle: bestStreak > 0
                            ? 'En iyi seri: $bestStreak gün'
                            : (dueTasks.isNotEmpty
                                ? '$completedDueTasks / ${dueTasks.length} tamamlandı'
                                : 'Bugün planlı yok'),
                      );

                      if (stackVertically) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            reviewCard,
                            const SizedBox(height: 10),
                            taskCard,
                          ],
                        );
                      }

                      return IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: reviewCard),
                            const SizedBox(width: 10),
                            Expanded(child: taskCard),
                          ],
                        ),
                      );
                    },
                  ),
                  if (showDeniedBanner) ...[
                    const SizedBox(height: 14),
                    Card(
                      color: palette.secondarySurface,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                        child: Row(
                          children: [
                            Icon(
                              Icons.notifications_off_outlined,
                              color: palette.accent,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Bildirimler kapalı, hatırlatıcılar gönderilemiyor.',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                            TextButton(
                              onPressed: () => ref
                                  .read(notificationPlannerProvider)
                                  .openSystemNotificationSettings(),
                              child: const Text('Aç'),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, size: 18),
                              tooltip: 'Kapat',
                              onPressed: () => ref
                                  .read(settingsRepositoryProvider)
                                  .updateNotificationDeniedBannerDismissed(
                                    true,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: DipnotDesignConfig.sectionGap),
                  _SectionHeader(
                    title: 'Günün Hatırlama Kartları',
                    trailing: dailyCards.totalDueCount > 0
                        ? '${dailyCards.cards.length} / ${dailyCards.totalDueCount}'
                        : (reviewedToday > 0
                            ? '$reviewedToday tamamlandı'
                            : null),
                  ),
                  const SizedBox(height: 12),
                  if (dailyCards.cards.isEmpty)
                    _EmptyCardsBanner(
                      reviewedTodayCount: reviewedToday,
                      hasAnyNotes: allNotes.isNotEmpty,
                      onQuickCapture: () => showQuickCaptureSheet(context),
                      onLoadDemo: () {
                        DemoSeed.seed(ref.read(inMemoryStoreProvider));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Örnek kitap notları ve alışkanlıklar eklendi',
                            ),
                          ),
                        );
                      },
                    )
                  else ...[
                    ReviewCardDeck(
                      cards: dailyCards.cards,
                      todayKey: todayKey,
                      onReviewed: (prev, next, result) =>
                          _onCardReviewed(context, ref, prev, next, result),
                    ),
                    if (dailyCards.hasBacklog) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => ref
                            .read(extraCardsCountProvider.notifier)
                            .addMore(5),
                        icon: const Icon(Icons.layers_outlined, size: 18),
                        label: Text(
                          'Bugün +5 kart daha göster (${dailyCards.totalDueCount - dailyCards.cards.length} bekliyor)',
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(height: DipnotDesignConfig.sectionGap + 4),
                  _SectionHeader(
                    title: 'Bugünün Görev & Alışkanlıkları',
                    trailing: dueTasks.isNotEmpty ? '${dueTasks.length}' : null,
                  ),
                  const SizedBox(height: 10),
                  if (dueTasks.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Text(
                          'Bugün için planlanmış bir görev ya da alışkanlık yok. + ile ekleyebilir veya bir notu aksiyona çevirebilirsin.',
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: palette.textSecondary,
                                  ),
                        ),
                      ),
                    )
                  else
                    ...dueTasks.map(
                      (task) => _buildTaskRow(context, ref, task, todayKey),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskRow(
    BuildContext context,
    WidgetRef ref,
    Task task,
    String todayKey,
  ) {
    final isDoneToday =
        task.isHabit ? task.lastCompletedDate == todayKey : task.isCompleted;
    final streak = displayStreak(task, todayKey);
    final isOverdue = !task.isHabit &&
        !isDoneToday &&
        task.dueDateKey != null &&
        task.dueDateKey!.compareTo(todayKey) < 0;

    final timeLabel = task.isHabit
        ? task.reminderTime
        : (task.reminderAt != null
            ? DateFormat('HH:mm', 'tr_TR').format(task.reminderAt!)
            : null);

    final leadingTop = timeLabel ?? (isOverdue ? 'Geçti' : 'Bugün');
    final leadingBottom = isOverdue
        ? 'Gecikti'
        : task.alertLevel == AlertLevel.alarm
            ? 'Alarm'
            : (task.isHabit ? 'Alışkanlık' : null);

    return DipnotSplitTaskRow(
      leadingTop: leadingTop,
      leadingBottom: leadingBottom,
      title: task.title,
      preview: task.linkedNotePreview.isNotEmpty ? task.linkedNotePreview : null,
      badgeText: streak > 0 ? '$streak gün seri' : null,
      isOverdue: isOverdue,
      isAlarm: task.alertLevel == AlertLevel.alarm,
      isCompleted: isDoneToday,
      toggleTooltip: '${task.title} tamamlandı olarak işaretle',
      onTap: () => showTaskDetailSheet(context, task),
      onToggle: () {
        ref
            .read(taskRepositoryProvider)
            .toggleTaskCompletion(task.id, todayKey);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              duration: const Duration(seconds: 3),
              content: Text(
                isDoneToday
                    ? 'Tamamlama geri alındı'
                    : 'Tamamlandı olarak işaretlendi',
              ),
              action: SnackBarAction(
                label: 'Geri Al',
                onPressed: () {
                  ref
                      .read(taskRepositoryProvider)
                      .toggleTaskCompletion(task.id, todayKey);
                },
              ),
            ),
          );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = context.dipnotColors;
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: AppTheme.editorialDisplayStyle(
              context,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (trailing != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: palette.secondarySurface,
              borderRadius:
                  BorderRadius.circular(DipnotDesignConfig.pillRadius),
            ),
            child: Text(
              trailing!,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: palette.textSecondary,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
            ),
          ),
      ],
    );
  }
}

class _EmptyCardsBanner extends StatelessWidget {
  const _EmptyCardsBanner({
    required this.reviewedTodayCount,
    required this.hasAnyNotes,
    required this.onQuickCapture,
    required this.onLoadDemo,
  });

  final int reviewedTodayCount;
  final bool hasAnyNotes;
  final VoidCallback onQuickCapture;
  final VoidCallback onLoadDemo;

  @override
  Widget build(BuildContext context) {
    final palette = context.dipnotColors;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  reviewedTodayCount > 0
                      ? Icons.verified_outlined
                      : Icons.auto_stories_outlined,
                  color: reviewedTodayCount > 0
                      ? palette.success
                      : palette.accent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    reviewedTodayCount > 0
                        ? 'Harika, bugünün tekrarları tamamlandı!'
                        : 'Bugünün kartları tamam',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              reviewedTodayCount > 0
                  ? 'Bugün $reviewedTodayCount alıntıyı taze tuttun. Yeni bir not ekleyebilir veya yarını bekleyebilirsin.'
                  : 'Şu an tekrar zamanı gelmiş bir notun yok. Okuduğun kitaptan yeni bir alıntı yakalamak ister misin?',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: palette.textSecondary,
                  ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: onQuickCapture,
                  icon: const Icon(Icons.add),
                  label: const Text('Hızlı Not Ekle'),
                ),
                if (!hasAnyNotes)
                  TextButton.icon(
                    key: const Key('load_demo_seed_button'),
                    onPressed: onLoadDemo,
                    icon: const Icon(Icons.menu_book_outlined),
                    label: const Text('Örnek Kütüphane Yükle'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
