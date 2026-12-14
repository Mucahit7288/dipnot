import 'package:flutter/foundation.dart';

/// Reserved Firestore document ID for the undeletable system source.
const kGeneralSourceId = 'general';

enum SourceType { book, article, podcast, general }

enum PendingDeleteMode { move, cascade }

@immutable
class Source {
  const Source({
    required this.id,
    required this.title,
    this.author = '',
    this.type = SourceType.book,
    this.isSystem = false,
    this.colorIndex = 0,
    this.pendingDelete,
    this.isDeleted = false,
    this.deletedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String author;
  final SourceType type;
  final bool isSystem;
  final int colorIndex;
  final PendingDeleteMode? pendingDelete;
  final bool isDeleted;
  final DateTime? deletedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  Source copyWith({
    String? id,
    String? title,
    String? author,
    SourceType? type,
    bool? isSystem,
    int? colorIndex,
    PendingDeleteMode? pendingDelete,
    bool clearPendingDelete = false,
    bool? isDeleted,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Source(
      id: id ?? this.id,
      title: title ?? this.title,
      author: author ?? this.author,
      type: type ?? this.type,
      isSystem: isSystem ?? this.isSystem,
      colorIndex: colorIndex ?? this.colorIndex,
      pendingDelete:
          clearPendingDelete ? null : (pendingDelete ?? this.pendingDelete),
      isDeleted: isDeleted ?? this.isDeleted,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
