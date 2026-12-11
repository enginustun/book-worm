import '../../core/dictionary/dictionary.dart';
import '../../core/dictionary/lemmatizer.dart';
import '../dictionary/meaning_sheet.dart' show cardMeaning;

/// Bölümde geçen, öğrenmeye değer bir kelime.
class ChapterWord {
  ChapterWord({
    required this.lemma,
    required this.surface,
    required this.meaning,
    required this.sentence,
    required this.pageIndex,
    this.rank,
  });

  final String lemma;

  /// Metinde ilk geçtiği biçim.
  final String surface;
  final String meaning;

  /// İlk geçtiği cümle (kart bağlamı).
  final String sentence;

  /// İlk geçtiği sayfanın bölümdeki sırası (verilen metinler listesinde).
  final int pageIndex;
  final int? rank;
  int count = 0;
}

/// Bu sıradan daha yaygın kelimeler (the, house, give…) listelenmez.
const commonRankLimit = 1000;

/// Kısa ya da işlev kelimeleri; sıklık listesinde eksik kalabiliyorlar.
const _stopWords = {
  'the',
  'and',
  'but',
  'for',
  'not',
  'you',
  'your',
  'his',
  'her',
  'she',
  'him',
  'they',
  'them',
  'their',
  'our',
  'its',
  'this',
  'that',
  'these',
  'those',
  'with',
  'from',
  'into',
  'onto',
  'upon',
  'was',
  'were',
  'are',
  'has',
  'had',
  'have',
  'been',
  'being',
  'will',
  'would',
  'shall',
  'should',
  'can',
  'could',
  'may',
  'might',
  'must',
  'did',
  'does',
  'doing',
  'what',
  'which',
  'who',
  'whom',
  'whose',
  'when',
  'where',
  'why',
  'how',
  'than',
  'then',
  'there',
  'here',
  'very',
  'just',
  'also',
  'only',
  'any',
  'all',
  'some',
  'each',
  'every',
  'both',
  'either',
  'neither',
  'nor',
  'yet',
  'out',
  'off',
  'over',
  'under',
  'about',
  'after',
  'before',
  'again',
  'once',
};

final _word = RegExp(r"[A-Za-z]+(?:['’-][A-Za-z]+)*");

/// Bölümün sayfa metinlerinden öğrenilecek kelimeleri çıkarır: sözlükte
/// olan, yaygın olmayan, kartlarda bulunmayan ([known] kökleri) ve özel ad
/// olmayan kelimeler. Bölümde en çok geçenler önce, eşitse seyrek olan.
List<ChapterWord> chapterWords(
  Dictionary dict,
  List<String> pageTexts, {
  Set<String> known = const {},
  int limit = 80,
}) {
  final byLemma = <String, ChapterWord>{};
  final lemmaOf = <String, String?>{};
  // Yalnız büyük harfle geçen kelimeler özel addır (cümle başı dahil).
  final lowerSeen = <String>{};
  for (final text in pageTexts) {
    for (final m in _word.allMatches(text)) {
      final w = m[0]!;
      if (w == w.toLowerCase()) lowerSeen.add(w);
    }
  }
  for (var p = 0; p < pageTexts.length; p++) {
    final text = pageTexts[p];
    for (final m in _word.allMatches(text)) {
      final surface = m[0]!.replaceAll('’', "'");
      final lower = surface.toLowerCase();
      if (lower.length < 3 || _stopWords.contains(lower)) continue;
      if (!lowerSeen.contains(lower)) continue;
      final lemma = lemmaOf.putIfAbsent(lower, () {
        final r = dict.lookup(lower);
        if (r.isEmpty) return null;
        final rank = dict.rankOf(r.lemma);
        if (rank != null && rank <= commonRankLimit) return null;
        if (_stopWords.contains(r.lemma) || known.contains(r.lemma)) {
          return null;
        }
        byLemma.putIfAbsent(
          r.lemma,
          () => ChapterWord(
            lemma: r.lemma,
            surface: lower,
            meaning: cardMeaning(r),
            sentence: sentenceAt(text, m.start),
            pageIndex: p,
            rank: rank,
          ),
        );
        return r.lemma;
      });
      if (lemma != null) byLemma[lemma]!.count++;
    }
  }
  final list = byLemma.values.where((w) => w.meaning.isNotEmpty).toList()
    ..sort((a, b) {
      final c = b.count.compareTo(a.count);
      if (c != 0) return c;
      // Seyrek (sırası olmayan) en sona değil öne: daha çok işe yarar.
      return (b.rank ?? 1 << 30).compareTo(a.rank ?? 1 << 30);
    });
  return list.take(limit).toList();
}
