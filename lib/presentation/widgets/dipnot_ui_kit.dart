import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/design/design_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/logical_date.dart';

/// Subtle tactile press-scale wrapper (`0.97`, `140ms`, easeOutCubic).
class DipnotPressScale extends StatefulWidget {
  const DipnotPressScale({
    super.key,
    required this.child,
    this.onTap,
    this.haptic = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool haptic;

  @override
  State<DipnotPressScale> createState() => _DipnotPressScaleState();
}

class _DipnotPressScaleState extends State<DipnotPressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapDown: widget.onTap == null ? null : (_) => _setPressed(true),
      onTapUp: widget.onTap == null ? null : (_) => _setPressed(false),
      onTapCancel: widget.onTap == null ? null : () => _setPressed(false),
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.haptic) {
                HapticFeedback.selectionClick();
              }
              widget.onTap!();
            },
      child: AnimatedScale(
        scale: _pressed ? DipnotDesignConfig.pressScale : 1.0,
        duration: DipnotDesignConfig.pressDuration,
        curve: DipnotDesignConfig.motionCurve,
        child: widget.child,
      ),
    );
  }
}

/// Editorial two-tier header with uppercase metadata eyebrow, serif title,
/// and an optional circular outlined utility action button (>= 48x48dp).
class DipnotEditorialHeader extends StatelessWidget {
  const DipnotEditorialHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.trailing,
  });

  final String title;
  final String? eyebrow;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = context.dipnotColors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DipnotDesignConfig.pageHorizontalPadding,
        12,
        DipnotDesignConfig.pageHorizontalPadding,
        10,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (eyebrow != null && eyebrow!.isNotEmpty) ...[
                  Text(
                    eyebrow!,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: palette.textSecondary,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.4,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  title,
                  style: AppTheme.editorialDisplayStyle(
                    context,
                    fontSize: 30,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 12),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// Circular hairline utility icon button used in editorial headers.
class DipnotHeaderIconButton extends StatelessWidget {
  const DipnotHeaderIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.dipnotColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.cardSurface,
        shape: BoxShape.circle,
        border: Border.all(
          color: palette.borderSubtle,
          width: DipnotDesignConfig.hairline,
        ),
      ),
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, size: 20, color: palette.textPrimary),
        tooltip: tooltip,
        constraints: const BoxConstraints(
          minWidth: DipnotDesignConfig.minTouchTarget,
          minHeight: DipnotDesignConfig.minTouchTarget,
        ),
      ),
    );
  }
}

/// Fixed 7-column Monday–Sunday rhythm strip derived from real activity keys.
class DipnotWeekRhythmStrip extends StatelessWidget {
  const DipnotWeekRhythmStrip({
    super.key,
    required this.todayKey,
    required this.activeDateKeys,
  });

  final String todayKey;
  final Set<String> activeDateKeys;

  static const _dayLabels = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

  @override
  Widget build(BuildContext context) {
    final palette = context.dipnotColors;
    final today = parseDateKey(todayKey);
    final monday = DateTime(
      today.year,
      today.month,
      today.day - (today.weekday - 1),
    );

    final days = List.generate(7, (i) {
      final date = DateTime(monday.year, monday.month, monday.day + i);
      final key = dateKey(date);
      final isToday = key == todayKey;
      final isPast = date.isBefore(DateTime(today.year, today.month, today.day));
      final isActive = activeDateKeys.contains(key);
      return (
        label: _dayLabels[i],
        dayNum: date.day,
        isToday: isToday,
        isPast: isPast,
        isActive: isActive,
      );
    });

    final activeCount = days.where((d) => d.isActive).length;

    return Semantics(
      label: 'Bu haftanın ritmi: $activeCount aktif gün',
      excludeSemantics: true,
      child: Container(
        key: const Key('week_rhythm_strip'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: palette.cardSurface,
          borderRadius: BorderRadius.circular(DipnotDesignConfig.bentoRadius),
          border: Border.all(
            color: palette.borderSubtle,
            width: DipnotDesignConfig.hairline,
          ),
        ),
        child: Row(
          children: days.map((day) {
            final Color circleBg;
            final Border? circleBorder;
            final Color numColor;

            if (day.isToday) {
              circleBg = palette.accent;
              circleBorder = null;
              numColor = palette.onAccent;
            } else if (day.isActive) {
              circleBg = palette.success.withValues(alpha: 0.16);
              circleBorder = Border.all(
                color: palette.success.withValues(alpha: 0.55),
                width: 1,
              );
              numColor = palette.success;
            } else {
              circleBg = day.isPast
                  ? palette.secondarySurface.withValues(alpha: 0.7)
                  : Colors.transparent;
              circleBorder = null;
              numColor = palette.textSecondary;
            }

            return Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      day.label,
                      maxLines: 1,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: day.isToday
                                ? palette.textPrimary
                                : palette.textSecondary,
                            fontWeight:
                                day.isToday ? FontWeight.w700 : FontWeight.w500,
                          ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  AnimatedContainer(
                    duration: DipnotDesignConfig.transitionDuration,
                    curve: DipnotDesignConfig.motionCurve,
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: circleBg,
                      shape: BoxShape.circle,
                      border: circleBorder,
                    ),
                    alignment: Alignment.center,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: Text(
                          '${day.dayNum}',
                          maxLines: 1,
                          style:
                              Theme.of(context).textTheme.labelMedium?.copyWith(
                                    color: numColor,
                                    fontWeight: day.isToday || day.isActive
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

/// 2-column Bento KPI metric card backed strictly by real local data.
class DipnotBentoMetricCard extends StatelessWidget {
  const DipnotBentoMetricCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.subtitle,
    this.progress,
    this.tinted = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? subtitle;
  final double? progress;
  final bool tinted;

  @override
  Widget build(BuildContext context) {
    final palette = context.dipnotColors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tinted ? palette.secondarySurface : palette.cardSurface,
        borderRadius: BorderRadius.circular(DipnotDesignConfig.bentoRadius),
        border: Border.all(
          color: palette.borderSubtle,
          width: DipnotDesignConfig.hairline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: palette.accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: palette.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
            ),
          ),
          if (progress != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius:
                  BorderRadius.circular(DipnotDesignConfig.pillRadius),
              child: LinearProgressIndicator(
                value: progress!.clamp(0.0, 1.0),
                minHeight: 5,
                backgroundColor: palette.borderSubtle,
                color: progress! >= 1.0 ? palette.success : palette.accent,
              ),
            ),
          ],
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: palette.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}

/// ReLounge-inspired split-row task/habit card with a vertical 1px hairline
/// separating the schedule/time column from the task body and action toggle.
class DipnotSplitTaskRow extends StatelessWidget {
  const DipnotSplitTaskRow({
    super.key,
    required this.leadingTop,
    this.leadingBottom,
    required this.title,
    this.preview,
    this.badgeText,
    this.isOverdue = false,
    this.isAlarm = false,
    this.isCompleted = false,
    this.trailingWidget,
    this.onTap,
    this.onToggle,
    this.toggleTooltip,
  });

  final String leadingTop;
  final String? leadingBottom;
  final String title;
  final String? preview;
  final String? badgeText;
  final bool isOverdue;
  final bool isAlarm;
  final bool isCompleted;
  final Widget? trailingWidget;
  final VoidCallback? onTap;
  final VoidCallback? onToggle;
  final String? toggleTooltip;

  @override
  Widget build(BuildContext context) {
    final palette = context.dipnotColors;
    final leadingColor = isOverdue
        ? palette.accent
        : isAlarm
            ? palette.accent
            : palette.textPrimary;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DipnotDesignConfig.bentoRadius),
        side: BorderSide(
          color: isOverdue
              ? palette.accent.withValues(alpha: 0.45)
              : palette.borderSubtle,
          width: DipnotDesignConfig.hairline,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.horizontal(
                left: Radius.circular(DipnotDesignConfig.bentoRadius),
                right: onToggle == null && trailingWidget == null
                    ? Radius.circular(DipnotDesignConfig.bentoRadius)
                    : Radius.zero,
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 62,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isAlarm)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 2),
                                child: Icon(
                                  Icons.alarm,
                                  size: 14,
                                  color: palette.accent,
                                ),
                              ),
                            Text(
                              leadingTop,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(
                                    color: leadingColor,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (leadingBottom != null &&
                                leadingBottom!.isNotEmpty)
                              Text(
                                leadingBottom!,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: isOverdue
                                          ? palette.accent
                                          : palette.textSecondary,
                                      fontWeight: isOverdue
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ),
                      Container(
                        width: DipnotDesignConfig.hairline,
                        margin: const EdgeInsets.symmetric(horizontal: 12),
                        color: palette.borderSubtle,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    decoration: isCompleted
                                        ? TextDecoration.lineThrough
                                        : null,
                                    color: isCompleted
                                        ? palette.textSecondary
                                        : palette.textPrimary,
                                  ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (preview != null && preview!.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                preview!,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: palette.textSecondary),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                            if (badgeText != null && badgeText!.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.secondarySurface,
                                  borderRadius: BorderRadius.circular(
                                    DipnotDesignConfig.pillRadius,
                                  ),
                                ),
                                child: Text(
                                  badgeText!,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: palette.textSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (onToggle != null)
            IconButton(
              onPressed: onToggle,
              tooltip: toggleTooltip ??
                  (isCompleted ? 'Geri al' : 'Tamamlandı işaretle'),
              icon: Icon(
                isCompleted
                    ? Icons.check_circle
                    : Icons.radio_button_unchecked,
                color: isCompleted ? palette.success : palette.textSecondary,
              ),
              constraints: const BoxConstraints(
                minWidth: DipnotDesignConfig.minTouchTarget,
                minHeight: DipnotDesignConfig.minTouchTarget,
              ),
            )
          else if (trailingWidget != null)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: trailingWidget!,
            ),
        ],
      ),
    );
  }
}
