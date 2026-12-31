import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/note.dart';
import '../../domain/models/source.dart';
import '../providers/app_providers.dart';

Future<void> showEditNoteSheet(BuildContext context, Note note) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _EditNoteSheet(note: note),
  );
}

class _EditNoteSheet extends ConsumerStatefulWidget {
  const _EditNoteSheet({required this.note});

  final Note note;

  @override
  ConsumerState<_EditNoteSheet> createState() => _EditNoteSheetState();
}

class _EditNoteSheetState extends ConsumerState<_EditNoteSheet> {
  late final TextEditingController _contentController;
  late final TextEditingController _reflectionController;
  late final TextEditingController _pageController;
  late final TextEditingController _tagsController;
  late String _sourceId;

  @override
  void initState() {
    super.initState();
    _contentController = TextEditingController(text: widget.note.content);
    _reflectionController = TextEditingController(text: widget.note.reflection);
    _pageController = TextEditingController(text: widget.note.pageNumber);
    _tagsController = TextEditingController(
      text: widget.note.tags.map((t) => '#$t').join(' '),
    );
    _sourceId = widget.note.sourceId;
  }

  @override
  void dispose() {
    _contentController.dispose();
    _reflectionController.dispose();
    _pageController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  List<String> _parseTags(String raw) {
    return raw
        .split(RegExp(r'[\s,]+'))
        .map((t) => t.trim().replaceFirst(RegExp(r'^#+'), ''))
        .where((t) => t.isNotEmpty)
        .toSet()
        .toList();
  }

  void _save() {
    final content = _contentController.text.trim();
    if (content.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Not içeriği boş olamaz')),
      );
      return;
    }

    final updated = widget.note.copyWith(
      sourceId: _sourceId,
      content: content,
      reflection: _reflectionController.text.trim(),
      pageNumber: _pageController.text.trim(),
      tags: _parseTags(_tagsController.text),
    );
    ref.read(noteRepositoryProvider).updateNote(updated);
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Not güncellendi')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sources = ref.watch(activeSourcesProvider);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final validSourceId = sources.any((s) => s.id == _sourceId)
        ? _sourceId
        : kGeneralSourceId;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 4, 20, bottomInset + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Notu Düzenle',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: validSourceId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Kaynak / Kitap'),
            items: sources
                .map(
                  (s) => DropdownMenuItem(
                    value: s.id,
                    child: Text(s.title, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _sourceId = value);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('edit_note_content_field'),
            controller: _contentController,
            minLines: 3,
            maxLines: 6,
            decoration: const InputDecoration(labelText: 'Alıntı veya not'),
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('edit_note_reflection_field'),
            controller: _reflectionController,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(labelText: 'Kişisel yorumun'),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              SizedBox(
                width: 110,
                child: TextField(
                  controller: _pageController,
                  decoration: const InputDecoration(labelText: 'Sayfa'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _tagsController,
                  decoration: const InputDecoration(
                    labelText: 'Etiketler',
                    hintText: '#alışkanlık #odak',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          FilledButton(
            key: const Key('save_edit_note_button'),
            onPressed: _save,
            child: const Text('Değişiklikleri Kaydet'),
          ),
        ],
      ),
    );
  }
}
