import 'package:bookworm/core/dictionary/dictionary.dart';
import 'package:bookworm/core/dictionary/lemmatizer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('gömülü sözlük', () {
    late Dictionary dict;
    setUpAll(() => dict = Dictionary.file('assets/dict/en_tr.sqlite'));
    tearDownAll(() => dict.close());

    test('running → run, ilk anlam koşmak', () {
      final r = dict.lookup('running');
      expect(r.lemma, 'run');
      expect(r.entries.first.word, 'run');
      expect(r.entries.first.pos, 'verb');
      expect(r.entries.first.meanings, contains('koşmak'));
      expect(r.examples, isNotEmpty);
    });

    test('çekimli biçimler köke gider', () {
      expect(dict.lookup('robots').lemma, 'robot');
      expect(dict.lookup('went').lemma, 'go');
      expect(dict.lookup('Books').entries.first.meanings, contains('kitap'));
    });

    test('kökün biçimleri', () {
      expect(dict.formsOf('run'), containsAll(['ran', 'running', 'runs']));
    });

    test('yazım yanlışı eşleşmesi yok, çekimin türü öne gelir', () {
      final though = dict.lookup('though');
      expect(though.lemma, 'though');
      expect(though.entries.first.word, 'though');
      final braving = dict.lookup('braving');
      expect(braving.lemma, 'brave');
      expect(braving.entries.first.pos, 'verb');
      // Sıfat olarak geçen "brave" ise yine önce sıfat.
      expect(dict.lookup('brave').entries.first.pos, 'adj');
      expect(dict.lookup('thought').lemma, 'think');
    });

    test('olmayan kelime boş döner', () {
      expect(dict.lookup('qzxvbn').isEmpty, isTrue);
    });

    test('deyimler: çekimli ilk kelimeyle de bulunur', () {
      expect(dict.lookup('gave up').lemma, 'give up');
      expect(dict.lookup('giving up').lemma, 'give up');
      expect(dict.lookup('in spite of').entries, isNotEmpty);
    });
  });

  test('kural tabanlı kök tahmini', () {
    expect(englishLemmaCandidates('stopped'), contains('stop'));
    expect(englishLemmaCandidates('studies'), contains('study'));
    expect(englishLemmaCandidates('making'), contains('make'));
    expect(englishLemmaCandidates("robot's"), contains('robot'));
  });

  test('dokunulan kelime ve cümlesi', () {
    const text = 'He ran home. Robbie was waiting there!\n\nNew one.';
    final w = wordAt(text, 15)!;
    expect(w.word, 'Robbie');
    expect(sentenceAt(text, w.start), 'Robbie was waiting there!');
    expect(wordAt(text, 12), isNull);
  });
}
