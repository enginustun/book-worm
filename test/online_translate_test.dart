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
    expect(r, ['Karıştırma', 'İtişip kakışmak']);
  });

  test('baş harf Türkçe kurallarıyla büyür', () {
    expect(
      parseTranslations('cold', {
        'responseData': {'translatedText': 'ısık'},
      }),
      ['Isık'],
    );
    expect(capitalizeFirst('iyi'), 'İyi');
    expect(capitalizeFirst('cesur'), 'Cesur');
  });
}
