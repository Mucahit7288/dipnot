const _turkishFoldMap = <String, String>{
  'ı': 'i',
  'ş': 's',
  'ğ': 'g',
  'ü': 'u',
  'ö': 'o',
  'ç': 'c',
  'â': 'a',
  'î': 'i',
  'û': 'u',
};

/// Normalizes Turkish text for case-insensitive, diacritic-folded search.
///
/// Maps `İ -> i` and `I -> ı` before calling [String.toLowerCase], then folds
/// Turkish diacritics so queries like `israr` match `ısrar` and `ISRAR`.
String normalizeTurkish(String input) {
  if (input.isEmpty) return '';

  final lower = input
      .replaceAll('İ', 'i')
      .replaceAll('I', 'ı')
      .toLowerCase();

  final buffer = StringBuffer();
  var lastWasSpace = true;

  for (final rune in lower.runes) {
    final ch = String.fromCharCode(rune);
    final isWhitespace = ch.trim().isEmpty;
    if (isWhitespace) {
      if (!lastWasSpace) {
        buffer.write(' ');
        lastWasSpace = true;
      }
      continue;
    }
    buffer.write(_turkishFoldMap[ch] ?? ch);
    lastWasSpace = false;
  }

  return buffer.toString().trimRight();
}
