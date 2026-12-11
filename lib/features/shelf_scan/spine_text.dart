/// Sırt yazısından kitap adı ve yazar tahmini. Vision bir sırttaki
/// sütunları çoğu zaman tek satırda birleştirir ("FAHRENHEIT 451 RAY
/// BRADBURY"); yaygın bir ön ad bulunursa ad + soyad yazar sayılır, kalanı
/// başlıktır. Ön ad yoksa sözlükte en az kelimesi bulunan satır yazardır.
/// Yayınevi adları ve çok küçük yazılar (alt etiketler) atılır.
library;

import 'first_names.dart';

class SpineLine {
  const SpineLine(this.text, this.size);

  final String text;

  /// Harf boyu (piksel).
  final double size;
}

class SpineGuess {
  const SpineGuess(this.title, this.author);

  final String title;
  final String author;

  @override
  String toString() => '$title / $author';
}

/// Sırtlarda sık görülen yayınevi ve dizi adları.
const _publisherWords = {
  'masterworks',
  'essentials',
  'penguin',
  'random',
  'house',
  'harper',
  'voyager',
  'tor',
  'ace',
  'pan',
  'classroom',
  'edition',
  'vintage',
  'ballantine',
  'books',
  'book',
  'press',
  'publishing',
  'classics',
  'collins',
  'orbit',
  'gollancz',
  'picador',
  'bantam',
  'del',
  'rey',
  'macmillan',
  'faber',
  'simon',
  'schuster',
  'anchor',
  'signet',
  'puffin',
  'oxford',
  'world\'s',
  'wordsworth',
  'yayınları',
  'yayınevi',
  'kitap',
  'yky',
  'iletişim',
  'can',
  'everest',
  'ithaki',
  'domingo',
  'pegasus',
};

final _tokenSplit = RegExp(r'\s+');
final _letters = RegExp(r"[A-Za-zÇĞİÖŞÜçğıöşü]");

List<String> _tokens(String s) =>
    s.trim().split(_tokenSplit).where((t) => t.isNotEmpty).toList();

/// Baştaki ve sondaki tek karakterli gürültüyü atar ("1 SAAC", "WEIR O").
List<String> _clean(List<String> tokens) {
  final t = [...tokens];
  bool junk(String s) => s.length == 1 && s != 'I' && s != 'A' && s != 'a';
  while (t.isNotEmpty && junk(t.first)) {
    t.removeAt(0);
  }
  while (t.isNotEmpty && junk(t.last)) {
    t.removeLast();
  }
  return t;
}

String _bare(String t) =>
    t.toLowerCase().replaceAll(RegExp(r"[^a-zçğıöşü0-9']"), '');

bool _isPublisherLine(List<String> tokens) =>
    tokens.isNotEmpty &&
    tokens.every((t) => _publisherWords.contains(_bare(t)) || _bare(t).isEmpty);

bool _isName(String t) => firstNames.contains(_bare(t));

bool _alphabetic(String t) =>
    _letters.hasMatch(t) && !RegExp(r'\d').hasMatch(t);

/// Küçük harfle kalan bağlaçlar (başta değilse).
const _small = {
  'a',
  'an',
  'and',
  'as',
  'at',
  'but',
  'by',
  'for',
  'in',
  'of',
  'on',
  'or',
  'the',
  'to',
  'vs',
  've',
  'ile',
  'bir',
};

/// TAMAMI BÜYÜK ya da tamamı küçük yazıyı başlık düzenine çevirir; karışık
/// yazıya dokunmaz.
String titleCase(String s) {
  final letters = s.replaceAll(RegExp(r'[^A-Za-zÇĞİÖŞÜçğıöşü]'), '');
  if (letters.isEmpty) return s;
  final upper = letters == letters.toUpperCase();
  final lower = letters == letters.toLowerCase();
  if (!upper && !lower) return s;
  final words = s.toLowerCase().split(' ');
  return [
    for (var i = 0; i < words.length; i++)
      if (i > 0 && _small.contains(words[i]))
        words[i]
      else if (words[i].isEmpty)
        words[i]
      else
        words[i][0].toUpperCase() + words[i].substring(1),
  ].join(' ');
}

SpineGuess guessTitleAuthor(
  List<SpineLine> lines, {
  bool Function(String word)? isWord,
}) {
  var kept = [
    for (final l in lines)
      if (_clean(_tokens(l.text)) case final t when t.isNotEmpty)
        if (!_isPublisherLine(t)) (t, l.size),
  ];
  if (kept.isEmpty) return const SpineGuess('', '');

  // Ayrı satırlara bölünmüş ön ad + soyad ("ERNEST" / "CLINE").
  for (var i = 0; i + 1 < kept.length; i++) {
    final (a, sa) = kept[i];
    final (b, _) = kept[i + 1];
    if (a.length == 1 &&
        _isName(a.first) &&
        b.length == 1 &&
        _alphabetic(b.first)) {
      kept[i] = ([a.first, b.first], sa);
      kept.removeAt(i + 1);
    }
  }

  // Ön adla başlayan ad + soyad.
  List<String>? author;
  for (var li = 0; li < kept.length && author == null; li++) {
    final t = kept[li].$1;
    for (var i = 0; i + 1 < t.length; i++) {
      if (!_isName(t[i]) || !_alphabetic(t[i + 1])) continue;
      var end = i + 2;
      // "John R. R. Tolkien", "H. G. Wells" gibi baş harfler.
      while (end < t.length &&
          RegExp(r'^[A-Za-z]\.$').hasMatch(t[end - 1]) &&
          _alphabetic(t[end])) {
        end++;
      }
      author = t.sublist(i, end);
      final rest = [...t.sublist(0, i), ...t.sublist(end)];
      kept[li] = (rest, kept[li].$2);
      break;
    }
  }
  kept = [
    for (final k in kept)
      if (k.$1.isNotEmpty) k,
  ];

  // Küçük yazılar (alt etiket, dizi adı) başlığa girmez.
  if (kept.isNotEmpty) {
    final maxSize = kept.map((k) => k.$2).reduce((a, b) => a > b ? a : b);
    final big = [
      for (final k in kept)
        if (k.$2 >= maxSize * 0.5) k,
    ];
    if (big.isNotEmpty) kept = big;
  }

  if (author == null && kept.length >= 2 && isWord != null) {
    double ratio(List<String> t) {
      final words = [
        for (final w in t)
          if (_alphabetic(w)) _bare(w),
      ];
      if (words.isEmpty) return 1;
      return words.where(isWord).length / words.length;
    }

    var best = 0;
    for (var i = 1; i < kept.length; i++) {
      if (ratio(kept[i].$1) < ratio(kept[best].$1)) best = i;
    }
    if (ratio(kept[best].$1) < 0.5) {
      author = kept[best].$1;
      kept.removeAt(best);
    }
  }

  final title = kept.map((k) => k.$1.join(' ')).join(' ');
  return SpineGuess(
    _trimPunctuation(titleCase(title)),
    _trimPunctuation(titleCase(author?.join(' ') ?? '')),
  );
}

/// Sondaki ve baştaki başıboş noktalama (OCR'ın "Douglas Adams:" gibi).
String _trimPunctuation(String s) =>
    s.replaceAll(RegExp(r'^[\s:;,.\-–—|]+|[\s:;,\-–—|]+$'), '');

/// Karşılaştırma için: küçük harf, yalnız harf ve rakam.
String normalizeTitle(String s) =>
    s.toLowerCase().replaceAll(RegExp(r'[^a-zçğıöşü0-9]'), '');

int _distance(String a, String b) {
  var prev = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final cur = [i, ...List<int>.filled(b.length, 0)];
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      cur[j] = [
        prev[j] + 1,
        cur[j - 1] + 1,
        prev[j - 1] + cost,
      ].reduce((x, y) => x < y ? x : y);
    }
    prev = cur;
  }
  return prev[b.length];
}

/// İki başlık aynı kitap mı (OCR hatasına toleranslı)?
bool sameTitle(String a, String b) {
  final x = normalizeTitle(a), y = normalizeTitle(b);
  if (x.isEmpty || y.isEmpty) return false;
  if (x == y) return true;
  final shorter = x.length < y.length ? x : y;
  final longer = x.length < y.length ? y : x;
  if (shorter.length >= 5 && longer.contains(shorter)) return true;
  return shorter.length >= 6 && _distance(x, y) <= 2;
}
