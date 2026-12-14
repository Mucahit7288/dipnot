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

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'author': author,
        'type': type.name,
        'isSystem': isSystem,
        'colorIndex': colorIndex,
        'pendingDelete': pendingDelete?.name,
        'isDeleted': isDeleted,
        'deletedAt': deletedAt?.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Source.fromJson(Map<String, dynamic> json) {
    final typeName = json['type'] as String? ?? 'book';
    final pendingName = json['pendingDelete'] as String?;
    return Source(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      author: json['author'] as String? ?? '',
      type: SourceType.values.firstWhere(
        (t) => t.name == typeName,
        orElse: () => SourceType.book,
      ),
      isSystem: json['isSystem'] as bool? ?? false,
      colorIndex: (json['colorIndex'] as num?)?.toInt() ?? 0,
      pendingDelete: pendingName == null
          ? null
          : PendingDeleteMode.values.firstWhere(
              (m) => m.name == pendingName,
              orElse: () => PendingDeleteMode.move,
            ),
      isDeleted: json['isDeleted'] as bool? ?? false,
      deletedAt: json['deletedAt'] == null
          ? null
          : DateTime.tryParse(json['deletedAt'] as String),
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
