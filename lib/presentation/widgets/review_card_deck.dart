import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/design/design_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/source_colors.dart';
import '../../domain/models/note.dart';
import '../../domain/services/leitner_engine.dart';
import '../providers/app_providers.dart';
import 'convert_note_to_task_sheet.dart';

/// Swipeable Editorial v2 Leitner review card deck for the Today screen.
class ReviewCardDeck extends ConsumerStatefulWidget {
  const ReviewCardDeck({
    super.key,
    required this.cards,
    required this.todayKey,
    required this.onReviewed,
  });

  final List<Note> cards;
  final String todayKey;
  final void Function(Note previousNote, Note updatedNote, ReviewResult result)
      onReviewed;

  @override
  ConsumerState<ReviewCardDeck> createState() => _ReviewCardDeckState();
}

class _ReviewCardDeckState extends ConsumerState<ReviewCardDeck> {
  double _dragOffset = 0;

  Note get _topNote => widget.cards.first;

  void _commitReview(ReviewResult result) {
    HapticFeedback.lightImpact();
    final previous = _topNote;
    final updated = ref
        .read(noteRepositoryProvider)
        .reviewNote(previous.id, result, widget.todayKey);
    if (mounted) {
      setState(() => _dragOffset = 0);
    }
    widget.onReviewed(previous, updated, result);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.dipnotColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final note = _topNote;
    final source = ref.watch(sourceRepositoryProvider).getById(note.sourceId);
    final spineColor = sourceSpineColor(source?.colorIndex ?? 0);

    final progress = (_dragOffset.abs() / 110).clamp(0.0, 1.0);
    final isSwipeRight = _dragOffset > 12;
    final isSwipeLeft = _dragOffset < -12;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          alignment: Alignment.topCenter,
          children: [
            if (widget.cards.length > 1)
              Positioned.fill(
                top: 10,
                left: 12,
                right: 12,
                child: ExcludeSemantics(
                  child: IgnorePointer(
                    child: Transform.translate(
                      offset: const Offset(0, 8),
                      child: Container(
                        decoration: BoxDecoration(
                          color: palette.secondarySurface,
                          borderRadius: BorderRadius.circular(
                            DipnotDesignConfig.cardRadius,
                          ),
                          border: Border.all(
                            color: palette.borderSubtle,
                            width: DipnotDesignConfig.hairline,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Semantics(
              customSemanticsActions: {
                const CustomSemanticsAction(label: 'Hatırladım'): () =>
                    _commitReview(ReviewResult.remembered),
                const CustomSemanticsAction(label: 'Tekrar Göster'): () =>
                    _commitReview(ReviewResult.again),
              },
              child: GestureDetector(
                onHorizontalDragUpdate: (details) {
                  setState(() => _dragOffset += details.delta.dx);
                },
                onHorizontalDragEnd: (details) {
                  if (_dragOffset > 96) {
                    _commitReview(ReviewResult.remembered);
                  } else if (_dragOffset < -96) {
                    _commitReview(ReviewResult.again);
                  } else {
                    setState(() => _dragOffset = 0);
                  }
                },
                onHorizontalDragCancel: () => setState(() => _dragOffset = 0),
                child: AnimatedContainer(
                  duration: _dragOffset == 0
                      ? DipnotDesignConfig.cardSwipeDuration
                      : Duration.zero,
                  curve: DipnotDesignConfig.motionCurve,
                  transform: Matrix4.identity()
                    ..translateByDouble(_dragOffset, 0, 0, 1)
                    ..rotateZ(_dragOffset * 0.0005),
                  decoration: BoxDecoration(
                    color: palette.cardSurface,
                    borderRadius:
                        BorderRadius.circular(DipnotDesignConfig.cardRadius),
                    border: Border.all(
                      color: isSwipeRight
                          ? palette.success
                              .withValues(alpha: 0.45 + 0.55 * progress)
                          : isSwipeLeft
                              ? palette.accent
                                  .withValues(alpha: 0.45 + 0.55 * progress)
                              : palette.borderSubtle,
                      width: (isSwipeRight || isSwipeLeft) ? 1.8 : 1.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black
                            .withValues(alpha: isDark ? 0.28 : 0.045),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 4,
                              height: 18,
                              decoration: BoxDecoration(
                                color: spineColor,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: RichText(
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                text: TextSpan(
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelLarge
                                      ?.copyWith(
                                        color: palette.accent,
                                        fontWeight: FontWeight.w700,
                                      ),
                                  children: [
                                    TextSpan(
                                      text: source?.title ?? 'Genel Alıntılar',
                                    ),
                                    if (note.pageNumber.isNotEmpty)
                                      TextSpan(
                                        text: ' · s. ${note.pageNumber}',
                                        style: AppTheme.quoteStyle(
                                          context,
                                          fontSize: 13,
                                          italic: true,
                                          color: palette.textSecondary,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            if (note.isPinned)
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: Icon(
                                  Icons.push_pin,
                                  size: 16,
                                  color: palette.accent,
                                  semanticLabel: 'Sabitli',
                                ),
                              ),
                            _LeitnerBoxPill(boxLevel: note.boxLevel),
                          ],
                        ),
                        if (isSwipeRight || isSwipeLeft) ...[
                          const SizedBox(height: 10),
                          Align(
                            alignment: isSwipeRight
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: (isSwipeRight
                                        ? palette.success
                                        : palette.accent)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(
                                  DipnotDesignConfig.pillRadius,
                                ),
                              ),
                              child: Text(
                                isSwipeRight
                                    ? 'Hatırladım →'
                                    : '← Tekrar Göster',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: isSwipeRight
                                          ? palette.success
                                          : palette.accent,
                                    ),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Semantics(
                          button: true,
                          hint: 'Not detayını aç',
                          child: InkWell(
                            onTap: () => context.push('/note/${note.id}'),
                            borderRadius: BorderRadius.circular(10),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 48),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  note.content,
                                  style: AppTheme.quoteStyle(
                                    context,
                                    fontSize: 21,
                                    height: 1.52,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (note.reflection.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: ColoredBox(
                              color: palette.secondarySurface,
                              child: IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Container(
                                      width: 3.5,
                                      color: palette.accent,
                                    ),
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          12,
                                          10,
                                          12,
                                          10,
                                        ),
                                        child: Text(
                                          note.reflection,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyMedium
                                              ?.copyWith(
                                                color: palette.textPrimary,
                                              ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                        if (note.tags.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: note.tags
                                .map(
                                  (tag) => Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: palette.secondarySurface,
                                      borderRadius: BorderRadius.circular(
                                        DipnotDesignConfig.pillRadius,
                                      ),
                                    ),
                                    child: Text(
                                      '#$tag',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(
                                            color: palette.textSecondary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                        const SizedBox(height: 20),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final useCompactWrap = constraints.maxWidth < 310 ||
                                MediaQuery.textScalerOf(context).scale(14) > 19;
                            final againBtn = OutlinedButton(
                              key: const Key('review_again_button'),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                              ),
                              onPressed: () =>
                                  _commitReview(ReviewResult.again),
                              child: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text('Tekrar Göster', maxLines: 1),
                              ),
                            );
                            final convertBtn = IconButton.outlined(
                              key: const Key('convert_note_button'),
                              onPressed: () =>
                                  showConvertNoteToTaskSheet(context, note),
                              icon: const Icon(Icons.bolt_outlined),
                              tooltip: 'Göreve / Alışkanlığa Çevir',
                              constraints: const BoxConstraints(
                                minWidth: DipnotDesignConfig.minTouchTarget,
                                minHeight: DipnotDesignConfig.minTouchTarget,
                              ),
                            );
                            final rememberedBtn = FilledButton(
                              key: const Key('review_remembered_button'),
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                              ),
                              onPressed: () =>
                                  _commitReview(ReviewResult.remembered),
                              child: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text('Hatırladım', maxLines: 1),
                              ),
                            );

                            if (useCompactWrap) {
                              return Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                alignment: WrapAlignment.spaceBetween,
                                children: [againBtn, convertBtn, rememberedBtn],
                              );
                            }

                            return Row(
                              children: [
                                Expanded(child: againBtn),
                                const SizedBox(width: 8),
                                convertBtn,
                                const SizedBox(width: 8),
                                Expanded(child: rememberedBtn),
                              ],
                            );
                          },
                        ),
                        if (widget.cards.length > 1) ...[
                          const SizedBox(height: 12),
                          Center(
                            child: Text(
                              'Sırada ${widget.cards.length - 1} kart daha var · Düğmeleri kullan veya kaydır',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(color: palette.textSecondary),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _LeitnerBoxPill extends StatelessWidget {
  const _LeitnerBoxPill({required this.boxLevel});

  final int boxLevel;

  @override
  Widget build(BuildContext context) {
    final palette = context.dipnotColors;
    final clamped = math.max(1, math.min(6, boxLevel));
    return Semantics(
      label: 'Leitner Basamak $clamped / 6',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: palette.secondarySurface,
          borderRadius: BorderRadius.circular(DipnotDesignConfig.pillRadius),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'B$clamped',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: palette.textSecondary,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
            ),
            const SizedBox(width: 5),
            ...List.generate(6, (i) {
              final filled = i < clamped;
              return Container(
                width: 4,
                height: 4,
                margin: const EdgeInsets.only(left: 2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: filled
                      ? palette.accent
                      : palette.textSecondary.withValues(alpha: 0.25),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
