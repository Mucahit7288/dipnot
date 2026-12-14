import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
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

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(source.title),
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
      body: notes.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Bu kaynakta henüz not yok. Sağ alttaki + butonuyla ilk alıntını ekleyebilirsin.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: palette.textSecondary),
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              itemCount: notes.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final note = notes[index];
                return NotePreviewCard(
                  note: note,
                  source: source,
                  onTap: () => context.push('/note/${note.id}'),
                );
              },
            ),
    );
  }
}
