import 'package:bookworm/core/dictionary/dictionary.dart';
import 'package:bookworm/features/chapter_words/chapter_words.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Dictionary dict;
  setUpAll(() => dict = Dictionary.file('assets/dict/en_tr.sqlite'));
  tearDownAll(() => dict.close());

  const page1 =
      'Susan Calvin glanced at the robot. It murmured something eerie. '
      'The house was quiet and she gave him a reluctant smile.';
  const page2 =
      'He glanced again; the robot was murmuring. Susan sighed and went home.';

  test('bölüm kelimeleri: yaygın, özel ad ve kartlardakiler çıkar', () {
    final words = chapterWords(dict, [page1, page2]);
    final lemmas = words.map((w) => w.lemma).toList();
    // Yaygın kelimeler ve özel adlar yok.
    for (final w in ['the', 'house', 'give', 'susan', 'calvin', 'quiet']) {
      expect(lemmas, isNot(contains(w)), reason: w);
    }
    expect(lemmas, containsAll(['glance', 'murmur', 'eerie']));
    // İki kez geçenler önde.
    expect(lemmas.take(3), containsAll(['glance', 'murmur', 'robot']));
    final glance = words.firstWhere((w) => w.lemma == 'glance');
    expect(glance.count, 2);
    expect(glance.surface, 'glanced');
    expect(glance.sentence, 'Susan Calvin glanced at the robot.');
    expect(glance.pageIndex, 0);
    expect(glance.meaning, isNotEmpty);

    final without = chapterWords(dict, [page1, page2], known: {'glance'});
    expect(without.map((w) => w.lemma), isNot(contains('glance')));
  });
}
