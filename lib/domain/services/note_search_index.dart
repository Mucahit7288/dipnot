import '../../core/utils/turkish_normalizer.dart';
import '../models/note.dart';

/// Abstraction for local full-text & tag search over notes.
abstract interface class NoteSearchIndex {
  void upsert(Note note);
  void remove(String noteId);
  void clear();
  List<Note> search(String query, {bool includeArchived = false});
}

/// In-memory implementation of [NoteSearchIndex] using Turkish normalization.
///
/// Designed so a Drift/SQLite FTS5 implementation can replace it behind the
/// same interface as libraries grow past thousands of notes.
class InMemoryNoteSearchIndex implements NoteSearchIndex {
  final Map<String, _IndexedNote> _entries = {};

  @override
  void upsert(Note note) {
    if (note.isDeleted) {
      _entries.remove(note.id);
      return;
    }

    final normalizedContent = normalizeTurkish(note.content);
    final normalizedReflection = normalizeTurkish(note.reflection);
    final normalizedTags =
        note.tags.map((t) => normalizeTurkish(t.replaceFirst('#', ''))).toList();

    _entries[note.id] = _IndexedNote(
      note: note,
      normalizedText: '$normalizedContent $normalizedReflection',
      normalizedTags: normalizedTags,
    );
  }

  @override
  void remove(String noteId) {
    _entries.remove(noteId);
  }

  @override
  void clear() {
    _entries.clear();
  }

  @override
  List<Note> search(String query, {bool includeArchived = false}) {
    final rawTokens = query
        .trim()
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();

    final tagFilters = <String>[];
    final textTokens = <String>[];

    for (final raw in rawTokens) {
      if (raw.startsWith('#') && raw.length > 1) {
        final normTag = normalizeTurkish(raw.substring(1));
        if (normTag.isNotEmpty) tagFilters.add(normTag);
      } else {
        final normText = normalizeTurkish(raw);
        if (normText.isNotEmpty) textTokens.add(normText);
      }
    }

    final matches = _entries.values.where((entry) {
      if (!includeArchived && entry.note.isArchived) return false;

      for (final tag in tagFilters) {
        final hasTag = entry.normalizedTags.any((t) => t.contains(tag));
        if (!hasTag) return false;
      }

      for (final token in textTokens) {
        final inText = entry.normalizedText.contains(token);
        final inTags = entry.normalizedTags.any((t) => t.contains(token));
        if (!inText && !inTags) return false;
      }

      return true;
    }).map((e) => e.note).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return matches;
  }
}

class _IndexedNote {
  const _IndexedNote({
    required this.note,
    required this.normalizedText,
    required this.normalizedTags,
  });

  final Note note;
  final String normalizedText;
  final List<String> normalizedTags;
}
