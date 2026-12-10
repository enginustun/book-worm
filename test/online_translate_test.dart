import 'package:bookworm/core/dictionary/online_translate.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('makine çevirisi ve kelimenin kendi kayıtları, tekrarsız', () {
    final r = parseTranslations('scramble', {
      'responseData': {'translatedText': 'Karıştırma'},
      'matches': [
        {'segment': 'scramble', 'translation': 'karıştırma'},
        {'segment': 'Scramble', 'translation': 'İtişip kakışmak.'},
        {'segment': 'Primal scramble', 'translation': 'İlkel yumurta'},
      ],
    });
    expect(r, ['karıştırma', 'itişip kakışmak']);
  });

  test('I ile başlayan çeviri Türkçe küçülür', () {
    expect(
      parseTranslations('cold', {
        'responseData': {'translatedText': 'Isık'},
      }),
      ['ısık'],
    );
  });
}
