import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/note.dart';
import '../../domain/models/source.dart';

/// Shared editorial card used across Library, Search, and Source views.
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
      'B${note.boxLevel}',
    ];

    return Card(
      child: MergeSemantics(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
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
                                  color: palette.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (note.isPinned)
                      Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Icon(
                          Icons.push_pin,
                          size: 16,
                          color: palette.accent,
                          semanticLabel: 'Sabitli',
                        ),
                      ),
                    if (note.isArchived)
                      Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Icon(
                          Icons.archive_outlined,
                          size: 16,
                          color: palette.textSecondary,
                          semanticLabel: 'Arşivlenmiş',
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  note.content,
                  style:
                      AppTheme.quoteStyle(context, fontSize: 16, height: 1.45),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                ),
                if (note.reflection.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    note.reflection,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: palette.textSecondary,
                        ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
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
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: palette.secondarySurface,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '#$tag',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(color: palette.textSecondary),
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
