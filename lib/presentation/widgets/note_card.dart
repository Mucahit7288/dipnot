import 'package:flutter/material.dart';

import '../../core/design/design_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/note.dart';
import '../../domain/models/source.dart';

/// Shared Editorial v2 card used across Library, Search, and Source views.
class NotePreviewCard extends StatelessWidget {
  const NotePreviewCard({
    super.key,
    required this.note,
    this.source,
    required this.onTap,
  });

  final Note note;
  final Source? source;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.dipnotColors;
    final metaParts = <String>[
      if (source != null) source!.title,
      if (note.pageNumber.isNotEmpty) 's. ${note.pageNumber}',
    ];

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DipnotDesignConfig.bentoRadius),
        side: BorderSide(
          color: palette.borderSubtle,
          width: DipnotDesignConfig.hairline,
        ),
      ),
      child: MergeSemantics(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(DipnotDesignConfig.bentoRadius),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        metaParts.join(' · '),
                        style:
                            Theme.of(context).textTheme.labelMedium?.copyWith(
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
                          size: 15,
                          color: palette.accent,
                          semanticLabel: 'Sabitli',
                        ),
                      ),
                    if (note.isArchived)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Icon(
                          Icons.archive_outlined,
                          size: 15,
                          color: palette.textSecondary,
                          semanticLabel: 'Arşivlenmiş',
                        ),
                      ),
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
                        'B${note.boxLevel}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: palette.textSecondary,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  note.content,
                  style:
                      AppTheme.quoteStyle(context, fontSize: 17, height: 1.48),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                ),
                if (note.reflection.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: ColoredBox(
                      color: palette.secondarySurface.withValues(alpha: 0.7),
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(width: 3, color: palette.accent),
                            Expanded(
                              child: Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(10, 6, 10, 6),
                                child: Text(
                                  note.reflection,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(color: palette.textSecondary),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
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
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: note.tags
                        .map(
                          (tag) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}
