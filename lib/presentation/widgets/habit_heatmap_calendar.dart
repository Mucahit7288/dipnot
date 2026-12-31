import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/logical_date.dart';
import '../../domain/models/task.dart';
import '../../domain/models/task_completion.dart';
import '../../domain/services/task_schedule_engine.dart';

/// 60-day habit completion heatmap calendar (PRD §7.3).
class HabitHeatmapCalendar extends StatelessWidget {
  const HabitHeatmapCalendar({
    super.key,
    required this.task,
    required this.completions,
    required this.todayKey,
  });

  final Task task;
  final List<TaskCompletion> completions;
  final String todayKey;

  bool _isScheduledOn(String key) {
    return switch (task.repeatType) {
      RepeatType.daily => true,
      RepeatType.weekly => task.repeatDays.contains(weekdayIso(key)),
      RepeatType.none => true,
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.dipnotColors;
    final completedSet = completions.map((c) => c.dateKey).toSet();
    final days = List.generate(60, (i) => addDays(todayKey, i - 59));

    var scheduledCount = 0;
    var scheduledCompleted = 0;
    for (final key in days) {
      if (_isScheduledOn(key)) {
        scheduledCount += 1;
        if (completedSet.contains(key)) {
          scheduledCompleted += 1;
        }
      }
    }

    final rate = scheduledCount == 0
        ? 0
        : ((scheduledCompleted / scheduledCount) * 100).round();
    final streak = displayStreak(task, todayKey);

    return Semantics(
      container: true,
      label:
          'Son 60 günlük geçmiş: yüzde $rate uyum, $scheduledCompleted / $scheduledCount planlı gün tamamlandı, seri $streak gün',
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: palette.secondarySurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: palette.textSecondary.withValues(alpha: 0.4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Son 60 Günlük Geçmiş',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                Text(
                  '%$rate uyum · $scheduledCompleted/$scheduledCount',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: palette.accent,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: days.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 15,
                crossAxisSpacing: 4,
                mainAxisSpacing: 4,
              ),
              itemBuilder: (context, index) {
                final key = days[index];
                final isDone = completedSet.contains(key);
                final isScheduled = _isScheduledOn(key);
                final isToday = key == todayKey;

                final Color cellColor;
                final Color borderColor;
                if (isDone) {
                  cellColor = palette.success;
                  borderColor = palette.success;
                } else if (isScheduled) {
                  cellColor = palette.cardSurface;
                  borderColor = palette.textSecondary.withValues(alpha: 0.55);
                } else {
                  cellColor = palette.borderSubtle.withValues(alpha: 0.35);
                  borderColor = palette.borderSubtle;
                }

                final statusLabel = isDone
                    ? 'Tamamlandı'
                    : (isScheduled ? 'Planlı, tamamlanmadı' : 'Planlı değil');
                final cellLabel =
                    '$key, ${isToday ? "Bugün, " : ""}$statusLabel';

                return Semantics(
                  label: cellLabel,
                  excludeSemantics: true,
                  child: Tooltip(
                    message: cellLabel,
                    child: Container(
                      decoration: BoxDecoration(
                        color: cellColor,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: isToday ? palette.accent : borderColor,
                          width: isToday ? 1.8 : 1.0,
                        ),
                      ),
                      child: isDone
                          ? Center(
                              child: Icon(
                                Icons.check,
                                size: 9,
                                color: palette.onAccent,
                              ),
                            )
                          : null,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _LegendDot(
                      color: palette.success,
                      label: 'Tamamlandı',
                      showCheck: true,
                    ),
                    _LegendDot(
                      color: palette.cardSurface,
                      border: palette.textSecondary.withValues(alpha: 0.55),
                      label: 'Planlı',
                    ),
                  ],
                ),
                Text(
                  'Seri: $streak gün',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: palette.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
    this.border,
    this.showCheck = false,
  });

  final Color color;
  final Color? border;
  final String label;
  final bool showCheck;

  @override
  Widget build(BuildContext context) {
    final palette = context.dipnotColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
            border: border != null ? Border.all(color: border!) : null,
          ),
          child: showCheck
              ? Icon(Icons.check, size: 8, color: palette.onAccent)
              : null,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: palette.textSecondary,
              ),
        ),
      ],
    );
  }
}
