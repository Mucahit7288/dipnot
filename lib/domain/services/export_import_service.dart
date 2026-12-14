import 'dart:convert';

import '../../data/in_memory/in_memory_store.dart';

class ImportResult {
  const ImportResult({
    required this.sourcesCount,
    required this.notesCount,
    required this.tasksCount,
  });

  final int sourcesCount;
  final int notesCount;
  final int tasksCount;
}

class ExportImportService {
  const ExportImportService._();

  static String exportToJson(InMemoryStore store) {
    final snapshot = {
      'app': 'Dipnot',
      'exportedAt': store.now().toIso8601String(),
      ...store.toSnapshotJson(),
    };
    return const JsonEncoder.withIndent('  ').convert(snapshot);
  }

  static String exportToMarkdown(InMemoryStore store) {
    final buf = StringBuffer()
      ..writeln('# Dipnot Kütüphanesi')
      ..writeln()
      ..writeln('Dışa aktarma tarihi: ${store.now().toIso8601String()}')
      ..writeln();

    final sources = store.activeSources;
    for (final source in sources) {
      final notes = store.activeNotes(sourceId: source.id);
      if (notes.isEmpty && source.isSystem) continue;

      buf.writeln('## ${source.title}');
      if (source.author.isNotEmpty) {
        buf.writeln('*Yazar: ${source.author}*');
      }
      buf.writeln();

      if (notes.isEmpty) {
        buf.writeln('_Bu kaynakta aktif not yok._');
        buf.writeln();
      }

      for (final note in notes) {
        buf.writeln('> ${note.content}');
        buf.writeln();
        if (note.reflection.isNotEmpty) {
          buf.writeln('Yorum: ${note.reflection}');
          buf.writeln();
        }
        final meta = <String>[
          if (note.pageNumber.isNotEmpty) 's. ${note.pageNumber}',
          'Basamak ${note.boxLevel}',
          if (note.isPinned) 'Sabitli',
          ...note.tags.map((t) => '#$t'),
        ];
        if (meta.isNotEmpty) {
          buf.writeln('- ${meta.join(' · ')}');
          buf.writeln();
        }
      }
    }

    final archived = store.archivedNotes();
    if (archived.isNotEmpty) {
      buf.writeln('## Arşivlenen Notlar');
      buf.writeln();
      for (final note in archived) {
        buf.writeln('> ${note.content}');
        buf.writeln();
      }
    }

    final tasks = store.allActiveTasks();
    if (tasks.isNotEmpty) {
      buf.writeln('## Görevler & Alışkanlıklar');
      buf.writeln();
      for (final task in tasks) {
        final mark = task.isCompleted ? 'x' : ' ';
        final extra = <String>[
          if (task.isHabit) 'Alışkanlık (${task.currentStreak} gün seri)',
          if (task.reminderTime != null) 'Saat ${task.reminderTime}',
        ];
        buf.writeln(
          '- [$mark] ${task.title}${extra.isEmpty ? "" : " — ${extra.join(', ')}"}',
        );
      }
      buf.writeln();
    }

    return buf.toString();
  }

  static ImportResult importFromJson(
    InMemoryStore store,
    String rawJson, {
    bool merge = true,
  }) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Geçersiz Dipnot JSON yedeği.');
    }
    if (!decoded.containsKey('notes') && !decoded.containsKey('sources')) {
      throw const FormatException(
        'JSON dosyasında kaynak veya not listesi bulunamadı.',
      );
    }

    store.loadFromSnapshotJson(decoded, merge: merge);
    return ImportResult(
      sourcesCount: (decoded['sources'] as List<dynamic>? ?? const []).length,
      notesCount: (decoded['notes'] as List<dynamic>? ?? const []).length,
      tasksCount: (decoded['tasks'] as List<dynamic>? ?? const []).length,
    );
  }
}
