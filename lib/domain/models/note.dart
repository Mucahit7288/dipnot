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
      lastReviewedAt: lastReviewedAt ?? this.lastReviewedAt,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
