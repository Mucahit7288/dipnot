import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/logical_date.dart';
import '../../data/demo/demo_seed.dart';
import '../../domain/models/note.dart';
import '../../domain/models/task.dart';
import '../../domain/services/leitner_engine.dart';
import '../../domain/services/task_schedule_engine.dart';
import '../providers/app_providers.dart';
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.dipnotColors;
    final todayKey = ref.watch(todayKeyProvider);
    final settings = ref.watch(settingsProvider);
    final dailyCards = ref.watch(dueCardsProvider);
    final dueTasks = ref.watch(dueTasksProvider);
    final allNotes = ref.watch(noteRepositoryProvider).getActiveNotes();

    final reviewedToday = allNotes.where((n) {
      if (n.lastReviewedAt == null) return false;
      return logicalDateKey(n.lastReviewedAt!, settings.dayStartHour) ==
          todayKey;
    }).length;
    final targetCount = reviewedToday + dailyCards.cards.length;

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
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Bugün'),
            Text(
              formattedDate,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: palette.textSecondary,
                  ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          if (showDeniedBanner) ...[
            Card(
              color: palette.secondarySurface,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                child: Row(
                  children: [
                    Icon(
                      Icons.notifications_off_outlined,
                      color: palette.accent,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Bildirimler kapalı, tekrar zamanı gelen notlarını hatırlatamıyorum.',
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
                          .updateNotificationDeniedBannerDismissed(true),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          _SectionHeader(
            title: 'Günün Hatırlama Kartları',
            trailing: dailyCards.totalDueCount > 0
                ? '${dailyCards.cards.length} / ${dailyCards.totalDueCount}'
                : (reviewedToday > 0 ? '$reviewedToday tamamlandı' : null),
          ),
          if (targetCount > 0) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (reviewedToday / targetCount).clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: palette.secondarySurface,
                valueColor: AlwaysStoppedAnimation<Color>(palette.success),
                semanticsLabel: 'Günlük hatırlama ilerlemesi',
              ),
            ),
          ],
          const SizedBox(height: 10),
          if (dailyCards.cards.isEmpty)
            _EmptyCardsBanner(
              reviewedTodayCount: reviewedToday,
              hasAnyNotes: allNotes.isNotEmpty,
              onQuickCapture: () => showQuickCaptureSheet(context),
              onLoadDemo: () {
                DemoSeed.seed(ref.read(inMemoryStoreProvider));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Örnek kitap notları ve alışkanlıklar eklendi'),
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
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () =>
                    ref.read(extraCardsCountProvider.notifier).addMore(5),
                icon: const Icon(Icons.layers_outlined, size: 18),
                label: Text(
                  'Bugün +5 kart daha göster (${dailyCards.totalDueCount - dailyCards.cards.length} bekliyor)',
                ),
              ),
            ],
          ],
          const SizedBox(height: 24),
          _SectionHeader(
            title: 'Bugünün Görev & Alışkanlıkları',
            trailing: dueTasks.isNotEmpty ? '${dueTasks.length}' : null,
          ),
          const SizedBox(height: 10),
          if (dueTasks.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Bugün için planlanmış bir görev ya da alışkanlık yok. + ile ekleyebilir veya bir notu aksiyona çevirebilirsin.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: palette.textSecondary,
                      ),
                ),
              ),
            )
          else
            ...dueTasks.map(
              (task) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _TodayTaskTile(task: task, todayKey: todayKey),
              ),
            ),
        ],
      ),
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
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
        if (trailing != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: palette.secondarySurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              trailing!,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: palette.textSecondary,
                    fontWeight: FontWeight.w700,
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
        padding: const EdgeInsets.all(20),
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
                Text(
                  reviewedTodayCount > 0
                      ? 'Harika, bugünün tekrarları tamamlandı!'
                      : 'Bugünün kartları tamam',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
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
            const SizedBox(height: 12),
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

class _TodayTaskTile extends ConsumerWidget {
  const _TodayTaskTile({required this.task, required this.todayKey});

  final Task task;
  final String todayKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.dipnotColors;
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

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => showTaskDetailSheet(context, task),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                label: '${task.title} tamamlandı olarak işaretle',
                child: Checkbox(
                  value: isDoneToday,
                  activeColor: palette.success,
                  onChanged: (_) {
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
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              task.title,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    decoration: isDoneToday
                                        ? TextDecoration.lineThrough
                                        : null,
                                    color: isDoneToday
                                        ? palette.textSecondary
                                        : palette.textPrimary,
                                  ),
                            ),
                          ),
                          if (isOverdue)
                            Container(
                              margin: const EdgeInsets.only(left: 6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: palette.accent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Gecikti',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: palette.accent,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                          if (streak > 0)
                            Container(
                              margin: const EdgeInsets.only(left: 6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: palette.secondarySurface,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '$streak gün seri',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: palette.accent,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                        ],
                      ),
                      if (timeLabel != null ||
                          task.alertLevel == AlertLevel.alarm) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              task.alertLevel == AlertLevel.alarm
                                  ? Icons.alarm
                                  : Icons.schedule,
                              size: 13,
                              color: task.alertLevel == AlertLevel.alarm
                                  ? palette.accent
                                  : palette.textSecondary,
                              semanticLabel: task.alertLevel == AlertLevel.alarm
                                  ? 'Tam ekran alarm'
                                  : 'Hatırlatma saati',
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                [
                                  ?timeLabel,
                                  if (task.alertLevel == AlertLevel.alarm)
                                    'Tam ekran alarm',
                                ].join(' · '),
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(color: palette.textSecondary),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (task.linkedNotePreview.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Semantics(
                          button: task.linkedNoteId != null,
                          label: 'Bağlı not: ${task.linkedNotePreview}',
                          hint: task.linkedNoteId != null
                              ? 'Not detayını aç'
                              : null,
                          child: InkWell(
                            onTap: task.linkedNoteId == null
                                ? null
                                : () =>
                                    context.push('/note/${task.linkedNoteId}'),
                            borderRadius: BorderRadius.circular(8),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 48),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.menu_book_outlined,
                                    size: 14,
                                    color: palette.textSecondary,
                                  ),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      task.linkedNotePreview,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                              color: palette.textSecondary),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              IconButton(
                icon: Icon(
                  Icons.delete_outline,
                  size: 18,
                  color: palette.textSecondary,
                ),
                tooltip: '${task.title} görevini sil',
                onPressed: () {
                  ref.read(taskRepositoryProvider).deleteTask(task.id);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
