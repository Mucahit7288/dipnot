/// Cleans raw OCR output from photographed book pages into readable paragraphs.
///
/// - Repairs end-of-line hyphenated Turkish/Latin words (`alışkan-\nlıklar`).
/// - Preserves true paragraph breaks (`\n\n`).
/// - Unwraps soft line breaks inside a paragraph.
/// - Drops isolated numeric page headers/footers on leading/trailing lines.
String cleanOcrText(String raw) {
  if (raw.trim().isEmpty) return '';

  var normalized = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n');

  // Rejoin hyphenated word breaks across line boundaries (supports Turkish letters).
  normalized = normalized.replaceAllMapped(
    RegExp(r'([\p{L}])-\s*\n\s*([\p{L}])', unicode: true),
    (m) => '${m.group(1)}${m.group(2)}',
  );

  // Split into paragraph blocks separated by one or more blank lines.
  final rawBlocks = normalized.split(RegExp(r'\n{2,}'));
  final cleanedParagraphs = <String>[];

  for (final block in rawBlocks) {
    final lines = block
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty && !_isStandalonePageNumber(l))
        .toList();
    if (lines.isEmpty) continue;

    final joined = lines.join(' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (joined.isNotEmpty) {
      cleanedParagraphs.add(joined);
    }
  }

  return cleanedParagraphs.join('\n\n');
}

bool _isStandalonePageNumber(String line) {
  return RegExp(r'^[-–—\s]*\d{1,4}[-–—\s]*$').hasMatch(line);
}
