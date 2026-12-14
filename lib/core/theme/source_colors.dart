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

/// High-contrast dark-mode variants for icons on dark card surfaces (>= 4.5:1).
const List<Color> kSourceSpineDarkForegrounds = [
  Color(0xFFE08E6D), // Terracotta light
  Color(0xFF72C292), // Deep Forest light
  Color(0xFF8FB0D0), // Slate Indigo light
  Color(0xFFE0B368), // Warm Ochre light
  Color(0xFFC999B8), // Muted Plum light
  Color(0xFFA7B87D), // Warm Olive light
  Color(0xFFB5ABA0), // Espresso light
  Color(0xFFD98F98), // Rosewood light
];

const List<String> kSourceSpineColorNames = [
  'Kiremit',
  'Orman Yeşili',
  'Arduvaz Lacivert',
  'Sıcak Hardal',
  'Mürdüm',
  'Zeytin Yeşili',
  'Espresso',
  'Gül Kurusu',
];

Color sourceSpineColor(int colorIndex) {
  if (colorIndex < 0) return kSourceSpineColors.first;
  return kSourceSpineColors[colorIndex % kSourceSpineColors.length];
}

Color sourceSpineIconColor(int colorIndex, Brightness brightness) {
  final idx = colorIndex < 0 ? 0 : colorIndex % kSourceSpineColors.length;
  return brightness == Brightness.dark
      ? kSourceSpineDarkForegrounds[idx]
      : kSourceSpineColors[idx];
}

String sourceSpineColorName(int colorIndex) {
  final idx = colorIndex < 0 ? 0 : colorIndex % kSourceSpineColorNames.length;
  return kSourceSpineColorNames[idx];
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
