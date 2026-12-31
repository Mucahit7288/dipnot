import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/design/design_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/source_colors.dart';
import '../providers/app_providers.dart';
import '../widgets/note_card.dart';
import '../widgets/quick_capture_sheet.dart';
import '../widgets/source_form_dialog.dart';

class SourceDetailScreen extends ConsumerWidget {
  const SourceDetailScreen({super.key, required this.sourceId});

  final String sourceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(storeRevisionProvider);
    final palette = context.dipnotColors;
    final source = ref.watch(sourceRepositoryProvider).getById(sourceId);
    final notes =
        ref.watch(noteRepositoryProvider).getActiveNotes(sourceId: sourceId);

    if (source == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Kaynak')),
        body: const Center(child: Text('Kaynak bulunamadı.')),
      );
    }

    final spineColor = sourceSpineColor(source.colorIndex);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              source.title,
              style: AppTheme.editorialDisplayStyle(
                context,
                fontSize: 21,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (source.author.isNotEmpty)
              Text(
                source.author,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: palette.textSecondary,
                    ),
              ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () =>
                showSourceFormDialog(context, ref, existing: source),
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Kaynağı düzenle',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () =>
            showQuickCaptureSheet(context, initialSourceId: source.id),
        tooltip: 'Bu kaynağa not ekle',
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          DipnotDesignConfig.pageHorizontalPadding,
          12,
          DipnotDesignConfig.pageHorizontalPadding,
          DipnotDesignConfig.listBottomPadding,
        ),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: palette.secondarySurface,
              borderRadius:
                  BorderRadius.circular(DipnotDesignConfig.bentoRadius),
              border: Border.all(
                color: palette.borderSubtle,
                width: DipnotDesignConfig.hairline,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 5,
                  height: 36,
                  decoration: BoxDecoration(
                    color: spineColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sourceTypeLabel(source.type),
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: palette.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      Text(
                        '${notes.length} aktif not',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (notes.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Bu kaynakta henüz not yok. Sağ alttaki + butonuyla ilk alıntını ekleyebilirsin.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: palette.textSecondary),
                ),
              ),
            )
          else
            ...notes.map(
              (note) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: NotePreviewCard(
                  note: note,
                  source: source,
                  onTap: () => context.push('/note/${note.id}'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
