import 'package:dipnot/core/utils/turkish_normalizer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('normalizeTurkish', () {
    test('handles Turkish dotted and dotless I/i correctly', () {
      expect(normalizeTurkish('İSTANBUL'), 'istanbul');
      expect(normalizeTurkish('ISPARTA'), 'isparta');
      expect(normalizeTurkish('Israr'), 'israr');
      expect(normalizeTurkish('ısrar'), 'israr');
    });

    test('folds all Turkish diacritics and collapses whitespace', () {
      expect(
        normalizeTurkish('  Alışkanlıklar   Şekillendirir  Öğrenmeyi  Çünkü  '),
        'aliskanliklar sekillendirir ogrenmeyi cunku',
      );
      expect(normalizeTurkish('ĞÜŞÖÇİ'), 'gusoci');
    });
  });
}
