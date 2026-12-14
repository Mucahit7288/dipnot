import 'package:dipnot/core/utils/ocr_text_cleaner.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cleanOcrText repairs Turkish hyphenation and unwraps book lines', () {
    const raw = '''
142
Küçük alışkan-\nlıklar zaman içinde bileşik etki ya-\nratır.

İkinci paragraf burada baş-\nlar ve devam eder.
- 142 -
''';

    final cleaned = cleanOcrText(raw);
    expect(
      cleaned,
      'Küçük alışkanlıklar zaman içinde bileşik etki yaratır.\n\n'
      'İkinci paragraf burada başlar ve devam eder.',
    );
  });

  test('cleanOcrText handles empty and whitespace-only strings', () {
    expect(cleanOcrText('   \n  \r\n '), '');
  });
}
