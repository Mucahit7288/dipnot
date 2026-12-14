import 'package:flutter/material.dart';

import '../../domain/models/source.dart';

/// Curated warm editorial spine palette for Sources (books, articles, podcasts).
const List<Color> kSourceSpineColors = [
  Color(0xFF9E4728), // Terracotta
  Color(0xFF2E6B49), // Deep Forest
  Color(0xFF3E566E), // Slate Indigo
  Color(0xFFB57F2E), // Warm Ochre
  Color(0xFF6B485F), // Muted Plum
  Color(0xFF5D6B3C), // Warm Olive
  Color(0xFF4A443E), // Espresso Charcoal
  Color(0xFF8C4A52), // Rosewood
];

Color sourceSpineColor(int colorIndex) {
  if (colorIndex < 0) return kSourceSpineColors.first;
  return kSourceSpineColors[colorIndex % kSourceSpineColors.length];
}

IconData sourceTypeIcon(SourceType type) {
  return switch (type) {
    SourceType.book => Icons.menu_book_outlined,
    SourceType.article => Icons.article_outlined,
    SourceType.podcast => Icons.podcasts_outlined,
    SourceType.general => Icons.bookmarks_outlined,
  };
}

String sourceTypeLabel(SourceType type) {
  return switch (type) {
    SourceType.book => 'Kitap',
    SourceType.article => 'Makale',
    SourceType.podcast => 'Podcast',
    SourceType.general => 'Genel',
  };
}
