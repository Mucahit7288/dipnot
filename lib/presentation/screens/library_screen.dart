import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/design/design_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/source_colors.dart';
import '../../domain/models/source.dart';
import '../providers/app_providers.dart';
import '../widgets/dipnot_ui_kit.dart';
import '../widgets/note_card.dart';
import '../widgets/source_form_dialog.dart';

enum _LibrarySegment { sources, archive }

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  final TextEditingController _searchController = TextEditingController();
  _LibrarySegment _segment = _LibrarySegment.sources;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmDeleteSource(Source source) async {
    if (source.isSystem) return;

    final mode = await showDialog<PendingDeleteMode>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${source.title} silinsin mi?'),
        content: const Text(
          'Bu kaynaktaki notlara ne yapılsın?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('İptal'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(PendingDeleteMode.move),
            child: const Text('Notları Genel Alıntılar\'a Taşı'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(PendingDeleteMode.cascade),
            child: const Text('Notlarla Birlikte Sil'),
          ),
        ],
      ),
    );

    if (mode != null) {
      ref.read(sourceRepositoryProvider).deleteSource(source.id, mode);
    }
  }

  List<String> _collectTopTags(WidgetRef ref) {
    final notes = ref.watch(noteRepositoryProvider).getActiveNotes();
    final counts = <String, int>{};
    for (final note in notes) {
      for (final tag in note.tags) {
        counts[tag] = (counts[tag] ?? 0) + 1;
      }
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.take(8).map((e) => e.key).toList();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.dipnotColors;
    final query = ref.watch(searchQueryProvider);
    final searchResults = ref.watch(searchResultsProvider);
    final sources = ref.watch(activeSourcesProvider);
    final counts = ref.watch(noteCountBySourceProvider);
    final archivedNotes = ref.watch(archivedNotesProvider);
    final sourceRepo = ref.watch(sourceRepositoryProvider);
    final topTags = _collectTopTags(ref);
    final totalNotes =
        counts.values.fold<int>(0, (sum, value) => sum + value);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(
            bottom: DipnotDesignConfig.listBottomPadding,
          ),
          children: [
            DipnotEditorialHeader(
              eyebrow: '${sources.length} kaynak · $totalNotes not',
              title: 'Kütüphane',
              trailing: DipnotHeaderIconButton(
                key: const Key('create_source_button'),
                icon: Icons.create_new_folder_outlined,
                tooltip: 'Yeni Kaynak Ekle',
                onPressed: () => showSourceFormDialog(context, ref),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: DipnotDesignConfig.pageHorizontalPadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    key: const Key('library_search_field'),
                    controller: _searchController,
                    onChanged: (value) =>
                        ref.read(searchQueryProvider.notifier).setQuery(value),
                    decoration: InputDecoration(
                      hintText: 'Not, yorum veya #etiket ara (ör. israr)',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          DipnotDesignConfig.pillRadius,
                        ),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          DipnotDesignConfig.pillRadius,
                        ),
                        borderSide: BorderSide(color: palette.borderSubtle),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          DipnotDesignConfig.pillRadius,
                        ),
                        borderSide:
                            BorderSide(color: palette.accent, width: 1.5),
                      ),
                      suffixIcon: query.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close),
                              tooltip: 'Aramayı temizle',
                              onPressed: () {
                                _searchController.clear();
                                ref.read(searchQueryProvider.notifier).clear();
                              },
                            ),
                    ),
                  ),
                  if (topTags.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 48,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: topTags.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 6),
                        itemBuilder: (context, index) {
                          final tag = topTags[index];
                          final tagQuery = '#$tag';
                          final isSelected = query.trim() == tagQuery;
                          return FilterChip(
                            label: Text(tagQuery),
                            selected: isSelected,
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? palette.onAccent
                                  : palette.textPrimary,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                            onSelected: (selected) {
                              final next = selected ? tagQuery : '';
                              _searchController.text = next;
                              ref
                                  .read(searchQueryProvider.notifier)
                                  .setQuery(next);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  if (query.trim().isNotEmpty) ...[
                    Text(
                      'Arama Sonuçları (${searchResults.length})',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: palette.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 10),
                    if (searchResults.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            'Eşleşen bir not bulunamadı.',
                            style: TextStyle(color: palette.textSecondary),
                          ),
                        ),
                      )
                    else
                      ...searchResults.map(
                        (note) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: NotePreviewCard(
                            note: note,
                            source: sourceRepo.getById(note.sourceId),
                            onTap: () => context.push('/note/${note.id}'),
                          ),
                        ),
                      ),
                  ] else ...[
                    SegmentedButton<_LibrarySegment>(
                      segments: const [
                        ButtonSegment(
                          value: _LibrarySegment.sources,
                          label: Text('Kaynaklar'),
                        ),
                        ButtonSegment(
                          value: _LibrarySegment.archive,
                          label: Text('Arşiv'),
                        ),
                      ],
                      selected: {_segment},
                      onSelectionChanged: (v) =>
                          setState(() => _segment = v.first),
                    ),
                    const SizedBox(height: 14),
                    if (_segment == _LibrarySegment.sources)
                      ...sources.map(
                        (source) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _SourceShelfCard(
                            source: source,
                            noteCount: counts[source.id] ?? 0,
                            onTap: () =>
                                context.push('/library/source/${source.id}'),
                            onEdit: () => showSourceFormDialog(
                              context,
                              ref,
                              existing: source,
                            ),
                            onDelete: source.isSystem
                                ? null
                                : () => _confirmDeleteSource(source),
                          ),
                        ),
                      )
                    else if (archivedNotes.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            'Arşivlenmiş notun yok. Bir notun detay ekranından "Arşivle" seçeneğini kullanabilirsin.',
                            style: TextStyle(color: palette.textSecondary),
                          ),
                        ),
                      )
                    else
                      ...archivedNotes.map(
                        (note) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: NotePreviewCard(
                            note: note,
                            source: sourceRepo.getById(note.sourceId),
                            onTap: () => context.push('/note/${note.id}'),
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceShelfCard extends StatelessWidget {
  const _SourceShelfCard({
    required this.source,
    required this.noteCount,
    required this.onTap,
    required this.onEdit,
    this.onDelete,
  });

  final Source source;
  final int noteCount;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final palette = context.dipnotColors;
    final brightness = Theme.of(context).brightness;
    final spineColor = sourceSpineColor(source.colorIndex);
    final iconFg = sourceSpineIconColor(source.colorIndex, brightness);
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DipnotDesignConfig.bentoRadius),
        side: BorderSide(
          color: palette.borderSubtle,
          width: DipnotDesignConfig.hairline,
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExcludeSemantics(
              child: Container(width: 6, color: spineColor),
            ),
            Expanded(
              child: MergeSemantics(
                child: InkWell(
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 14, 8, 14),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: iconFg.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            sourceTypeIcon(source.type),
                            size: 20,
                            color: iconFg,
                            semanticLabel: sourceTypeLabel(source.type),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                source.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      [
                                        if (!source.isSystem)
                                          sourceTypeLabel(source.type),
                                        if (source.author.isNotEmpty)
                                          source.author,
                                      ].join(' · '),
                                      style: TextStyle(
                                        color: palette.textSecondary,
                                        fontSize: 12.5,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (!source.isSystem &&
                                      source.author.isNotEmpty)
                                    const SizedBox(width: 6),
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
                                      '$noteCount not',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(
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
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              onPressed: onEdit,
              icon: Icon(
                Icons.edit_outlined,
                size: 19,
                color: palette.textSecondary,
              ),
              tooltip: '${source.title} kaynağını düzenle',
              constraints: const BoxConstraints(
                minWidth: DipnotDesignConfig.minTouchTarget,
                minHeight: DipnotDesignConfig.minTouchTarget,
              ),
            ),
            if (onDelete != null)
              IconButton(
                onPressed: onDelete,
                icon: Icon(
                  Icons.delete_outline,
                  size: 19,
                  color: palette.textSecondary,
                ),
                tooltip: '${source.title} kaynağını sil',
                constraints: const BoxConstraints(
                  minWidth: DipnotDesignConfig.minTouchTarget,
                  minHeight: DipnotDesignConfig.minTouchTarget,
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ExcludeSemantics(
                child: Icon(
                  Icons.chevron_right,
                  color: palette.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
