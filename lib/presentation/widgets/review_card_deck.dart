import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/source_colors.dart';
import '../../domain/models/note.dart';
import '../../domain/services/leitner_engine.dart';
import '../providers/app_providers.dart';
import 'convert_note_to_task_sheet.dart';

/// Swipeable editorial Leitner review card deck for the Today screen.
///
/// Supports drag-right (`Hatırladım`), drag-left (`Tekrar Göster`), subtle stack
/// depth behind the active card, haptic feedback, and accessible tap buttons.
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
                left: 10,
                right: 10,
                child: ExcludeSemantics(
                  child: IgnorePointer(
                    child: Transform.translate(
                      offset: const Offset(0, 8),
                      child: Card(
                        color: palette.secondarySurface,
                        child: const SizedBox.expand(),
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
                    ? const Duration(milliseconds: 220)
                    : Duration.zero,
                curve: Curves.easeOutCubic,
                transform: Matrix4.identity()
                  ..translateByDouble(_dragOffset, 0, 0, 1)
                  ..rotateZ(_dragOffset * 0.0005),
                child: Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(
                      color: isSwipeRight
                          ? palette.success.withValues(alpha: 0.4 + 0.6 * progress)
                          : isSwipeLeft
                              ? palette.accent.withValues(alpha: 0.4 + 0.6 * progress)
                              : palette.borderSubtle,
                      width: (isSwipeRight || isSwipeLeft) ? 1.8 : 1,
                    ),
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
                              height: 16,
                              decoration: BoxDecoration(
                                color: spineColor,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                [
                                  source?.title ?? 'Genel Alıntılar',
                                  if (note.pageNumber.isNotEmpty)
                                    's. ${note.pageNumber}',
                                ].join(' · '),
                                style: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(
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
                                borderRadius: BorderRadius.circular(8),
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
                        const SizedBox(height: 14),
                        Semantics(
                          button: true,
                          hint: 'Not detayını aç',
                          child: InkWell(
                            onTap: () => context.push('/note/${note.id}'),
                            borderRadius: BorderRadius.circular(8),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 48),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  note.content,
                                  style: AppTheme.quoteStyle(
                                    context,
                                    fontSize: 20,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ),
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
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: palette.textPrimary),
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
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final useCompactWrap = constraints.maxWidth < 310 ||
                                MediaQuery.textScalerOf(context).scale(14) > 19;
                            final againBtn = OutlinedButton(
                              key: const Key('review_again_button'),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 12,
                                ),
                              ),
                              onPressed: () => _commitReview(ReviewResult.again),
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
                            );
                            final rememberedBtn = FilledButton(
                              key: const Key('review_remembered_button'),
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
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
                          const SizedBox(height: 10),
                          Center(
                            child: Text(
                              'Sırada ${widget.cards.length - 1} kart daha var · Düğmeleri kullan veya kaydır',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(color: palette.textSecondary),
                            ),
                          ),
                        ],
                      ],
                    ),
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
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: palette.secondarySurface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'B$clamped',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: palette.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(width: 4),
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
