import 'package:flutter/foundation.dart';

enum CaptureMethod { text, ocr, voice }

@immutable
class Note {
  const Note({
    required this.id,
    required this.sourceId,
    required this.content,
    this.reflection = '',
    this.pageNumber = '',
    this.tags = const [],
    this.captureMethod = CaptureMethod.text,
    this.boxLevel = 1,
    this.isPinned = false,
    this.isArchived = false,
    this.isDeleted = false,
    required this.nextReviewDateKey,
    this.lastReviewedAt,
    this.deletedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String sourceId;
  final String content;
  final String reflection;
  final String pageNumber;
  final List<String> tags;
  final CaptureMethod captureMethod;
  final int boxLevel;
  final bool isPinned;
  final bool isArchived;
  final bool isDeleted;
  final String nextReviewDateKey;
  final DateTime? lastReviewedAt;
  final DateTime? deletedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  Note copyWith({
    String? id,
    String? sourceId,
    String? content,
    String? reflection,
    String? pageNumber,
    List<String>? tags,
    CaptureMethod? captureMethod,
    int? boxLevel,
    bool? isPinned,
    bool? isArchived,
    bool? isDeleted,
    String? nextReviewDateKey,
    DateTime? lastReviewedAt,
    bool clearLastReviewedAt = false,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Note(
      id: id ?? this.id,
      sourceId: sourceId ?? this.sourceId,
      content: content ?? this.content,
      reflection: reflection ?? this.reflection,
      pageNumber: pageNumber ?? this.pageNumber,
      tags: tags ?? this.tags,
      captureMethod: captureMethod ?? this.captureMethod,
      boxLevel: boxLevel ?? this.boxLevel,
      isPinned: isPinned ?? this.isPinned,
      isArchived: isArchived ?? this.isArchived,
      isDeleted: isDeleted ?? this.isDeleted,
      nextReviewDateKey: nextReviewDateKey ?? this.nextReviewDateKey,
      lastReviewedAt: clearLastReviewedAt
          ? null
          : (lastReviewedAt ?? this.lastReviewedAt),
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'sourceId': sourceId,
        'content': content,
        'reflection': reflection,
        'pageNumber': pageNumber,
        'tags': tags,
        'captureMethod': captureMethod.name,
        'boxLevel': boxLevel,
        'isPinned': isPinned,
        'isArchived': isArchived,
        'isDeleted': isDeleted,
        'nextReviewDateKey': nextReviewDateKey,
        'lastReviewedAt': lastReviewedAt?.toIso8601String(),
        'deletedAt': deletedAt?.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Note.fromJson(Map<String, dynamic> json) {
    final methodName = json['captureMethod'] as String? ?? 'text';
    final rawTags = json['tags'] as List<dynamic>? ?? const [];
    return Note(
      id: json['id'] as String? ?? '',
      sourceId: json['sourceId'] as String? ?? 'general',
      content: json['content'] as String? ?? '',
      reflection: json['reflection'] as String? ?? '',
      pageNumber: json['pageNumber'] as String? ?? '',
      tags: rawTags.map((e) => e.toString()).toList(),
      captureMethod: CaptureMethod.values.firstWhere(
        (m) => m.name == methodName,
        orElse: () => CaptureMethod.text,
      ),
      boxLevel: (json['boxLevel'] as num?)?.toInt() ?? 1,
      isPinned: json['isPinned'] as bool? ?? false,
      isArchived: json['isArchived'] as bool? ?? false,
      isDeleted: json['isDeleted'] as bool? ?? false,
      nextReviewDateKey: json['nextReviewDateKey'] as String? ?? '',
      lastReviewedAt: json['lastReviewedAt'] == null
          ? null
          : DateTime.tryParse(json['lastReviewedAt'] as String),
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
