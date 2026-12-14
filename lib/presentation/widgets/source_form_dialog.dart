import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/source_colors.dart';
import '../../domain/models/source.dart';
import '../../presentation/providers/app_providers.dart';

Future<Source?> showSourceFormDialog(
  BuildContext context,
  WidgetRef ref, {
  Source? existing,
}) async {
  final titleCtrl = TextEditingController(text: existing?.title ?? '');
  final authorCtrl = TextEditingController(text: existing?.author ?? '');
  var selectedType = existing?.type ?? SourceType.book;
  var selectedColorIndex = existing?.colorIndex ?? 0;

  final result = await showDialog<Source>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) {
        final isSystem = existing?.isSystem ?? false;
        return AlertDialog(
          title: Text(existing == null ? 'Yeni Kaynak / Kitap' : 'Kaynağı Düzenle'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: titleCtrl,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Başlık',
                    hintText: 'Örn. Atomik Alışkanlıklar',
                  ),
                ),
                const SizedBox(height: 10),
                if (!isSystem) ...[
                  TextField(
                    controller: authorCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Yazar (isteğe bağlı)',
                      hintText: 'Örn. James Clear',
                    ),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<SourceType>(
                    segments: const [
                      ButtonSegment(value: SourceType.book, label: Text('Kitap')),
                      ButtonSegment(
                        value: SourceType.article,
                        label: Text('Makale'),
                      ),
                      ButtonSegment(
                        value: SourceType.podcast,
                        label: Text('Podcast'),
                      ),
                    ],
                    selected: {
                      selectedType == SourceType.general
                          ? SourceType.book
                          : selectedType,
                    },
                    onSelectionChanged: (v) =>
                        setDialogState(() => selectedType = v.first),
                  ),
                  const SizedBox(height: 14),
                ],
                Text(
                  'Sırt Rengi',
                  style: Theme.of(ctx).textTheme.labelMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: List.generate(kSourceSpineColors.length, (i) {
                    final color = kSourceSpineColors[i];
                    final selected = selectedColorIndex == i;
                    return Semantics(
                      button: true,
                      selected: selected,
                      label: 'Sırt rengi: ${sourceSpineColorName(i)}',
                      child: InkWell(
                        onTap: () =>
                            setDialogState(() => selectedColorIndex = i),
                        borderRadius: BorderRadius.circular(24),
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: Center(
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                                border: selected
                                    ? Border.all(
                                        color:
                                            Theme.of(ctx).colorScheme.onSurface,
                                        width: 2.5,
                                      )
                                    : null,
                              ),
                              child: selected
                                  ? const Icon(
                                      Icons.check,
                                      size: 16,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('İptal'),
            ),
            FilledButton(
              onPressed: () {
                final title = titleCtrl.text.trim();
                if (title.isEmpty) return;
                final repo = ref.read(sourceRepositoryProvider);
                if (existing == null) {
                  final created = repo.createSource(
                    title: title,
                    author: authorCtrl.text.trim(),
                    type: selectedType,
                    colorIndex: selectedColorIndex,
                  );
                  Navigator.of(ctx).pop(created);
                } else {
                  final updated = existing.copyWith(
                    title: title,
                    author: isSystem ? existing.author : authorCtrl.text.trim(),
                    type: isSystem ? existing.type : selectedType,
                    colorIndex: selectedColorIndex,
                  );
                  repo.updateSource(updated);
                  Navigator.of(ctx).pop(updated);
                }
              },
              child: Text(existing == null ? 'Ekle' : 'Kaydet'),
            ),
          ],
        );
      },
    ),
  );

  titleCtrl.dispose();
  authorCtrl.dispose();
  return result;
}
