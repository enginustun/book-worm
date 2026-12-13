import 'dart:ui';

import 'package:bookworm/core/ocr/ocr_punctuation.dart';
import 'package:bookworm/core/ocr/page_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('fixOcrPunctuation (İngilizce)', () {
    const cases = {
      // Kelime içindeki kesme tek biçime iner.
      'I don`t know, he said .': 'I don’t know, he said.',
      "Mr. Weston's robot": 'Mr. Weston’s robot',
      // Kesme yerine virgül ya da nokta.
      'It wasn,t his fault': 'It wasn’t his fault',
      'She.ll come, I,m sure': 'She’ll come, I’m sure',
      // Kesmesi düşmüş kısaltmalar; kendi başına kelime olanlara dokunulmaz.
      'Im fine and Ive gone': 'I’m fine and I’ve gone',
      'Dont do that': 'Don’t do that',
      'DONT do that': 'DON’T do that',
      'I cant and wont, its lets': 'I cant and wont, its lets',
      // Tırnaklar yönüne göre kıvrılır.
      '"Hello ," said Susan.': '“Hello,” said Susan.',
      "''Robbie, \" she called": '“Robbie,” she called',
      '‘‘No!’’': '“No!”',
      "' Come here, ' he said": '‘Come here,’ he said',
      "'Tis the dogs' bone": '’Tis the dogs’ bone',
      // Kısaltmalar ve ayraçlar.
      'at 3 p.m. and a.m.': 'at 3 p.m. and a.m.',
      'U.S. Robots': 'U.S. Robots',
      '( see ) [ x ]': '(see) [x]',
      // Satır sonunda ’ yerine okunan "?".
      'it so much.?': 'it so much.’',
      'look at me??': 'look at me?’',
      // Boşluklu kısa çizgi konuşma çizgisidir.
      'shirtless chest - how could': 'shirtless chest – how could',
      'Lefebre-Yoshida': 'Lefebre-Yoshida',
    };
    cases.forEach((input, expected) {
      test(input, () => expect(fixOcrPunctuation(input), expected));
    });
  });

  test('Türkçede ek kesmesi ve boşluk düzelir, tırnaklar kıvrılmaz', () {
    expect(
      fixOcrPunctuation('Ankara`da , "evet" dedi', language: 'tr'),
      'Ankara’da, "evet" dedi',
    );
  });

  test('Fransızcada ; : ! ? öncesi boşluk korunur', () {
    expect(fixOcrPunctuation('Quoi ? Oui !', language: 'fr'), 'Quoi ? Oui !');
  });

  group('tek tırnaklı sayfa', () {
    test('çift okunan tırnak tek olur, eksik tırnaklar tamamlanır', () {
      final lines = [
        "'Gloria, if you don't stop this at once.'",
        "'George!'",
        '"Hmpph?',
        '"George, I say. Will you look at me??',
        'You know what it is, George. It\'s that',
        "machine.'",
        "'Now don't pretend you don't know.",
      ];
      final r = analyzePage([
        for (var i = 0; i < lines.length; i++)
          OcrLine(
            lines[i],
            Rect.fromLTRB(
              i == 4 || i == 5 ? 0.1 : 0.15,
              0.1 + i * 0.03,
              i == 4 ? 0.9 : 0.5,
              0.12 + i * 0.03,
            ),
          ),
      ]);
      expect(r.text.split('\n\n'), [
        '‘Gloria, if you don’t stop this at once.’',
        '‘George!’',
        '‘Hmpph?’',
        '‘George, I say. Will you look at me?’',
        '‘You know what it is, George. It’s that machine.’',
        // Son paragraf sonraki sayfada sürebilir: kapatılmaz.
        '‘Now don’t pretend you don’t know.',
      ]);
    });

    test('çift tırnaklı sayfada tırnaklar olduğu gibi kalır', () {
      expect(
        prefersSingleQuotes(['“Hello,” she said.', '“Yes.”', 'It’s fine.']),
        isFalse,
      );
    });

    test('ilk paragrafa açılış eklenmez, uzun konuşma kapatılmaz', () {
      expect(
        balanceDialogue('end of it.’ He left.', first: true),
        'end of it.’ He left.',
      );
      final long = '‘${'word ' * 20}end.';
      expect(balanceDialogue(long), long);
    });
  });

  test('analyzePage satırlara noktalama düzeltmesini uygular', () {
    final r = analyzePage([
      OcrLine("\"I don't", const Rect.fromLTRB(0.1, 0.2, 0.9, 0.22)),
      OcrLine(
        'think so ," he said.',
        const Rect.fromLTRB(0.1, 0.23, 0.5, 0.25),
      ),
    ]);
    expect(r.text, '“I don’t think so,” he said.');
  });
}
