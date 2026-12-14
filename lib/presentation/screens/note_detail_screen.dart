import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../providers/app_providers.dart';
import '../widgets/convert_note_to_task_sheet.dart';

class NoteDetailScreen extends ConsumerWidget {
  const NoteDetailScreen({super.key, required this.noteId});

  final String noteId;

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Not silinsin mi?'),
        content: const Text(
          'Not içeriği kalıcı olarak temizlenir. Bu nottan türetilen görevlerin önizlemesi korunur.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      ref.read(noteRepositoryProvider).deleteNote(noteId);
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(storeRevisionProvider);
    final palette = context.dipnotColors;
    final noteRepo = ref.watch(noteRepositoryProvider);
    final note = noteRepo.getById(noteId);
    final todayKey = ref.watch(todayKeyProvider);

    if (note == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Not')),
        body: const Center(child: Text('Not bulunamadı veya silinmiş.')),
      );
    }

    final source = ref.watch(sourceRepositoryProvider).getById(note.sourceId);

    return Scaffold(
      appBar: AppBar(
        title: Text(source?.title ?? 'Genel Alıntılar'),
        actions: [
          IconButton(
            onPressed: () => noteRepo.togglePin(note.id, todayKey),
            icon: Icon(
              note.isPinned ? Icons.push_pin : Icons.push_pin_outlined,
              color: note.isPinned ? palette.accent : null,
            ),
            tooltip: note.isPinned ? 'Sabitlemeyi kaldır' : 'Sabitle (en fazla 7 gün)',
          ),
          IconButton(
            onPressed: () {
              final nextArchived = !note.isArchived;
              noteRepo.setArchived(note.id, nextArchived);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    nextArchived ? 'Arşive taşındı' : 'Arşivden çıkarıldı',
                  ),
                ),
              );
            },
            icon: Icon(
              note.isArchived
                  ? Icons.unarchive_outlined
                  : Icons.archive_outlined,
            ),
            tooltip: note.isArchived ? 'Arşivden çıkar' : 'Arşivle',
          ),
          IconButton(
            onPressed: () => _confirmDelete(context, ref),
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Notu sil',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              Chip(
                label: Text('Basamak ${note.boxLevel}'),
                avatar: const Icon(Icons.repeat, size: 16),
              ),
              Chip(
                label: Text('Sonraki tekrar: ${note.nextReviewDateKey}'),
                avatar: const Icon(Icons.event_outlined, size: 16),
              ),
              if (note.pageNumber.isNotEmpty)
                Chip(label: Text('Sayfa ${note.pageNumber}')),
              if (note.isPinned)
                Chip(
                  label: Text(
                    'Sabitli (en fazla B3)',
                    style: TextStyle(color: palette.accent),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                note.content,
                style: AppTheme.quoteStyle(context, fontSize: 21, height: 1.55),
              ),
            ),
          ),
          if (note.reflection.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Kişisel Yorumun',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: palette.textSecondary,
                  ),
            ),
            const SizedBox(height: 8),
            Card(
              color: palette.secondarySurface,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  note.reflection,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            ),
          ],
          if (note.tags.isNotEmpty) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: note.tags.map((t) => Chip(label: Text('#$t'))).toList(),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => showConvertNoteToTaskSheet(context, note),
            icon: const Icon(Icons.bolt_outlined),
            label: const Text('Göreve veya Alışkanlığa Çevir'),
          ),
        ],
      ),
    );
  }
}
