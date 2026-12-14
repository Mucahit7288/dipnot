import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/logical_date.dart';
import '../../domain/models/note.dart';
import '../../domain/models/task.dart';
import '../../domain/services/leitner_engine.dart';
import '../../domain/services/task_schedule_engine.dart';
import '../providers/app_providers.dart';
import '../widgets/convert_note_to_task_sheet.dart';
import '../widgets/quick_capture_sheet.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.dipnotColors;
    final todayKey = ref.watch(todayKeyProvider);
    final dailyCards = ref.watch(dueCardsProvider);
    final dueTasks = ref.watch(dueTasksProvider);

    final formattedDate =
        DateFormat('d MMMM EEEE', 'tr_TR').format(parseDateKey(todayKey));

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
          _SectionHeader(
            title: 'Günün Hatırlama Kartları',
            trailing: dailyCards.totalDueCount > 0
                ? '${dailyCards.cards.length} / ${dailyCards.totalDueCount}'
                : null,
          ),
          const SizedBox(height: 10),
          if (dailyCards.cards.isEmpty)
            _EmptyCardsBanner(
              onQuickCapture: () => showQuickCaptureSheet(context),
            )
          else ...[
            _ReviewCard(
              note: dailyCards.cards.first,
              remainingInBatch: dailyCards.cards.length,
              todayKey: todayKey,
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
  const _EmptyCardsBanner({required this.onQuickCapture});

  final VoidCallback onQuickCapture;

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
                Icon(Icons.auto_stories_outlined, color: palette.accent),
                const SizedBox(width: 8),
                Text(
                  'Bugünün kartları tamam',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Şu an tekrar zamanı gelmiş bir notun yok. Okuduğun kitaptan yeni bir alıntı yakalamak ister misin?',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: palette.textSecondary,
                  ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onQuickCapture,
              icon: const Icon(Icons.add),
              label: const Text('Hızlı Not Ekle'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewCard extends ConsumerWidget {
  const _ReviewCard({
    required this.note,
    required this.remainingInBatch,
    required this.todayKey,
  });

  final Note note;
  final int remainingInBatch;
  final String todayKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.dipnotColors;
    final source = ref.watch(sourceRepositoryProvider).getById(note.sourceId);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    [
                      source?.title ?? 'Genel Alıntılar',
                      if (note.pageNumber.isNotEmpty) 's. ${note.pageNumber}',
                    ].join(' · '),
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: palette.accent,
                          fontWeight: FontWeight.w700,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (note.isPinned)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Icon(Icons.push_pin, size: 16, color: palette.accent),
                  ),
                Text(
                  'Basamak ${note.boxLevel}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: palette.textSecondary,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            InkWell(
              onTap: () => context.push('/note/${note.id}'),
              borderRadius: BorderRadius.circular(8),
              child: Text(
                note.content,
                style: AppTheme.quoteStyle(context, fontSize: 20, height: 1.5),
              ),
            ),
            if (note.reflection.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: palette.secondarySurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  note.reflection,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: palette.textPrimary,
                      ),
                ),
              ),
            ],
            if (note.tags.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: note.tags
                    .map(
                      (tag) => Chip(
                        label: Text('#$tag'),
                        visualDensity: VisualDensity.compact,
                      ),
                    )
                    .toList(),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      ref
                          .read(noteRepositoryProvider)
                          .reviewNote(note.id, ReviewResult.again, todayKey);
                    },
                    child: const Text('Tekrar Göster'),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.outlined(
                  onPressed: () => showConvertNoteToTaskSheet(context, note),
                  icon: const Icon(Icons.bolt_outlined),
                  tooltip: 'Göreve / Alışkanlığa Çevir',
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      ref.read(noteRepositoryProvider).reviewNote(
                            note.id,
                            ReviewResult.remembered,
                            todayKey,
                          );
                    },
                    child: const Text('Hatırladım'),
                  ),
                ),
              ],
            ),
            if (remainingInBatch > 1) ...[
              const SizedBox(height: 10),
              Center(
                child: Text(
                  'Sırada ${remainingInBatch - 1} kart daha var',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: palette.textSecondary,
                      ),
                ),
              ),
            ],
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

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              value: isDoneToday,
              activeColor: palette.success,
              onChanged: (_) {
                ref
                    .read(taskRepositoryProvider)
                    .toggleTaskCompletion(task.id, todayKey);
              },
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
                        if (streak > 0)
                          Container(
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
                    if (task.linkedNotePreview.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      InkWell(
                        onTap: task.linkedNoteId == null
                            ? null
                            : () => context.push('/note/${task.linkedNoteId}'),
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
                                    ?.copyWith(color: palette.textSecondary),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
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
              tooltip: 'Görevi sil',
              onPressed: () {
                ref.read(taskRepositoryProvider).deleteTask(task.id);
              },
            ),
          ],
        ),
      ),
    );
  }
}
