import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/core/srs/card_type.dart';
import 'package:flutter_test/flutter_test.dart';

VocabCard card({
  int id = 1,
  int reps = 0,
  String? sentence = 'He was running home.',
  String form = 'running',
}) => VocabCard(
  id: id,
  surfaceForm: form,
  lemma: 'run',
  sourceLanguage: 'en',
  targetLanguage: 'tr',
  meaning: 'koşmak',
  contextSentence: sentence,
  status: 'new',
  ease: 2.5,
  interval: 0,
  repetitions: reps,
  lapses: 0,
  createdAt: DateTime(2026),
);

void main() {
  test('kelime cümlede tam kelime olarak bulunur', () {
    expect(findWordIn('He was Running home.', 'running'), (7, 14));
    expect(findWordIn('outrunning them', 'running'), isNull);
    expect(clozeHint('running'), 'r______');
  });

  test('tür karta uyanlar arasında tekrar sayısıyla döner', () {
    const all = {...StudyCardType.values};
    final types = {
      for (var r = 0; r < 4; r++) pickCardType(card(reps: r), all.toSet()),
    };
    expect(types, StudyCardType.values.toSet());
    // Cümlesi olmayan kart boşluk doldurmaya gelmez.
    for (var r = 0; r < 4; r++) {
      expect(
        pickCardType(card(reps: r, sentence: null), all.toSet()),
        isNot(StudyCardType.cloze),
      );
    }
    expect(pickCardType(card(), {StudyCardType.cloze}), StudyCardType.cloze);
    expect(
      pickCardType(card(sentence: null), {StudyCardType.cloze}),
      StudyCardType.classic,
    );
  });
}
