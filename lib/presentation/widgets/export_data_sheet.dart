import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/services/export_import_service.dart';
import '../providers/app_providers.dart';

enum _ExportFormat { markdown, json }

Future<void> showExportDataSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const _ExportDataSheet(),
  );
}

class _ExportDataSheet extends ConsumerStatefulWidget {
  const _ExportDataSheet();

  @override
  ConsumerState<_ExportDataSheet> createState() => _ExportDataSheetState();
}

class _ExportDataSheetState extends ConsumerState<_ExportDataSheet> {
  _ExportFormat _format = _ExportFormat.markdown;

  Future<void> _showImportDialog() async {
    final ctrl = TextEditingController();
    final imported = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('JSON Yedeğinden İçe Aktar'),
        content: TextField(
          controller: ctrl,
          minLines: 4,
          maxLines: 8,
          decoration: const InputDecoration(
            hintText: 'Dipnot JSON yedeğini buraya yapıştır...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () {
              try {
                ExportImportService.importFromJson(
                  ref.read(inMemoryStoreProvider),
                  ctrl.text,
                  merge: true,
                );
                Navigator.of(ctx).pop(true);
              } catch (e) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(content: Text('İçe aktarılamadı: $e')),
                );
              }
            },
            child: const Text('İçe Aktar'),
          ),
        ],
      ),
    );
    ctrl.dispose();

    if (imported == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Yedek başarıyla içe aktarıldı')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.dipnotColors;
    final store = ref.watch(inMemoryStoreProvider);
    final content = _format == _ExportFormat.markdown
        ? ExportImportService.exportToMarkdown(store)
        : ExportImportService.exportToJson(store);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Verileri Dışa Aktar & Yedekle',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          SegmentedButton<_ExportFormat>(
            segments: const [
              ButtonSegment(
                value: _ExportFormat.markdown,
                label: Text('Markdown (.md)'),
              ),
              ButtonSegment(
                value: _ExportFormat.json,
                label: Text('Tam Yedek (.json)'),
              ),
            ],
            selected: {_format},
            onSelectionChanged: (v) => setState(() => _format = v.first),
          ),
          const SizedBox(height: 12),
          Container(
            height: 200,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: palette.secondarySurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: palette.borderSubtle),
            ),
            child: SingleChildScrollView(
              child: SelectableText(
                content,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                    ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: content));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Panoya kopyalandı')),
                      );
                    }
                  },
                  icon: const Icon(Icons.copy_outlined, size: 18),
                  label: const Text('Kopyala'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () async {
                    await SharePlus.instance.share(
                      ShareParams(
                        text: content,
                        subject: _format == _ExportFormat.markdown
                            ? 'Dipnot Kütüphanesi (Markdown)'
                            : 'Dipnot Tam Yedek (JSON)',
                      ),
                    );
                  },
                  icon: const Icon(Icons.ios_share, size: 18),
                  label: const Text('Paylaş'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _showImportDialog,
            icon: const Icon(Icons.restore_outlined, size: 18),
            label: const Text('JSON Yedeğinden İçe Aktar'),
          ),
        ],
      ),
    );
  }
}
