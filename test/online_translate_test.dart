import 'package:bookworm/core/dictionary/meanings.dart';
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

  test('baş harf Türkçe kurallarıyla küçülür', () {
    expect(
      parseTranslations('cold', {
        'responseData': {'translatedText': 'Isık'},
      }),
      ['ısık'],
    );
    expect(lowercaseFirst('İyi'), 'iyi');
    expect(lowercaseFirst('Cesur'), 'cesur');
    expect(lowercaseFirst('Ice', language: 'en'), 'ice');
    expect(lowercaseFirst('NATO'), 'NATO');
  });
}
