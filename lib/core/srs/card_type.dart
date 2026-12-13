import '../db/database.dart';

/// Çalışırken kartın nasıl sorulacağı. Tekrar bilgisi (SM-2) türden
/// bağımsız, kartta ortaktır.
enum StudyCardType {
  /// Kelime ve kitaptaki cümle → anlam.
  classic,

  /// Anlam → kelime.
  reverse,

  /// Kitaptaki cümlede kelime gizli → kelime.
  cloze,

  /// Kelime sesli okunur → kelime ve anlam.
  listening,
}

const defaultStudyCardTypes = {
  StudyCardType.classic,
  StudyCardType.reverse,
  StudyCardType.cloze,
};

/// Cümlede kelimenin geçtiği yer (büyük/küçük harf ayırmadan, tam kelime).
/// Bulunamazsa null.
(int, int)? findWordIn(String sentence, String word) =>
    findWordsIn(sentence, word).firstOrNull;

/// Kelimenin geçtiği bütün yerler.
Iterable<(int, int)> findWordsIn(String text, String word) {
  final w = word.trim();
  if (w.isEmpty) return const [];
  return RegExp(
    '(?<![\\p{L}\\p{N}])${RegExp.escape(w)}(?![\\p{L}\\p{N}])',
    caseSensitive: false,
    unicode: true,
  ).allMatches(text).map((m) => (m.start, m.end));
}

bool canAsk(VocabCard card, StudyCardType type) => switch (type) {
  StudyCardType.classic || StudyCardType.listening => true,
  StudyCardType.reverse => card.meaning.trim().isNotEmpty,
  StudyCardType.cloze =>
    card.contextSentence != null &&
        findWordIn(card.contextSentence!, card.surfaceForm) != null,
};

/// Kartın bu tekrarda soruluş türü. Seçili türlerden karta uyanlar arasında
/// tekrar sayısına göre sırayla döner; böylece aynı kart her seferinde başka
/// biçimde gelir ve sonuç tekrarlanabilir.
StudyCardType pickCardType(VocabCard card, Set<StudyCardType> enabled) {
  final options = [
    for (final t in StudyCardType.values)
      if (enabled.contains(t) && canAsk(card, t)) t,
  ];
  if (options.isEmpty) return StudyCardType.classic;
  return options[(card.id + card.repetitions + card.lapses) % options.length];
}

/// Boşluklu cümle için ipucu: ilk harf ve kalan harf sayısı kadar çizgi.
String clozeHint(String word) =>
    word.isEmpty ? '' : '${word[0]}${'_' * (word.length - 1).clamp(2, 12)}';
