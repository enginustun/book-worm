/// OCR'ın noktalamada yaptığı tipik hataları düzeltir. Kurallar satır
/// satır, sayfa metni çıkarılırken (`analyzePage`) uygulanır; ham OCR
/// satırları değişmez, kurallar değişince `PageOcrQueue.textVersion`
/// artırılarak var olan sayfalar da yeniden çıkarılır.
///
/// - Kelime içindeki kesme işareti (‘ ´ ` ′ ʼ ' ’) tek biçime, ’ olur:
///   "don`t" → "don’t", "Ankara'da" → "Ankara’da".
/// - Kesme yerine okunan virgül ya da nokta: "don,t" → "don’t",
///   "he.ll" → "he’ll" (yalnız kısaltma ekleriyle).
/// - İngilizcede kesmesi düşmüş kısaltmalar: "dont" → "don’t", "Im" → "I’m"
///   (yalnız sözlükte kendi başına kelime olmayanlar; "cant", "wont",
///   "its", "lets", "ill" dokunulmaz).
/// - İngilizcede düz tırnaklar yönüne göre kıvrık olur: "…" → “…”,
///   'x' → ‘x’; iki tek tırnak ('' ya da ‘‘) çift tırnaktır.
/// - Noktalamadan önceki ve açılan tırnaktan sonraki fazla boşluk silinir
///   (Fransızcada ; : ! ? öncesi boşluk kuraldır, orada dokunulmaz).
String fixOcrPunctuation(String line, {String language = 'en'}) {
  var s = line;
  final english = language == 'en';

  // İki tek tırnak çift tırnaktır (OCR “ işaretini çoğu zaman böyle okur).
  s = s.replaceAll(RegExp("(?:''|‘‘|``|’’|´´)"), '"');
  s = s.replaceAllMapped(RegExp(r'^,,(?=\p{L})', unicode: true), (_) => '"');

  // Kelime içindeki kesme işareti.
  s = s.replaceAllMapped(
    RegExp(r"(?<=\p{L})['‘´`′ʼ](?=\p{L})", unicode: true),
    (_) => '’',
  );

  // Kesme yerine virgül ya da nokta: "don,t", "she.ll", "John,s".
  s = s.replaceAllMapped(
    RegExp(r"(?<=\p{Ll}n)[,.](?=t\b)", unicode: true),
    (_) => '’',
  );
  if (english) {
    s = s.replaceAllMapped(
      RegExp(r"(?<=\b\p{L}{2,})[,.](?=(?:s|ll|re|ve|d|m)\b)", unicode: true),
      (_) => '’',
    );
    s = s.replaceAllMapped(
      RegExp(r"(?<=\bI)[,.`´‘'](?=(?:m|ll|ve|d)\b)"),
      (_) => '’',
    );
    s = s.replaceAllMapped(
      RegExp(r"\b\p{L}+\b", unicode: true),
      (m) => _restoreContraction(m[0]!),
    );
  }

  // Satır sonundaki ’ işaretini OCR çoğu zaman önündeki noktayla birlikte
  // "?" okur: "much.?" → "much.’", "me??" → "me?’".
  s = s.replaceAllMapped(
    RegExp(r"(?<=\p{L})(\.|\?)\?(?=\s|$)", unicode: true),
    (m) => '${m[1]}’',
  );

  if (english) {
    // Boşluklu kısa çizgi İngiliz dizgisinde konuşma çizgisidir (–).
    s = s.replaceAll(RegExp(r'(?<=\S) - (?=\S)'), ' – ');
    s = _curlQuotes(s);
  }

  // Fazla boşluklar.
  final before = language == 'fr' ? r'[,.)\]”…]' : r'[,.;:!?)\]”…]';
  s = s.replaceAllMapped(RegExp('(?<=\\S) +(?=$before)'), (_) => '');
  s = s.replaceAllMapped(RegExp(r'(?<=^[“‘]|[“(\[]) +(?=\S)'), (_) => '');
  // Kapanan tek tırnaktan önceki boşluk (kelime sonunda): "said ’" → "said’".
  s = s.replaceAllMapped(
    RegExp(r"(?<=[\p{L}.,!?]) +’(?=\s|$|[,.;:!?”])", unicode: true),
    (_) => '’',
  );
  return s;
}

/// Kesmesi düşmüş İngilizce kısaltmalar (küçük harfle). Her biri kesmesiz
/// haliyle İngilizcede kelime değil.
const _contractions = <String, String>{
  'dont': 'don’t',
  'doesnt': 'doesn’t',
  'didnt': 'didn’t',
  'isnt': 'isn’t',
  'wasnt': 'wasn’t',
  'arent': 'aren’t',
  'werent': 'weren’t',
  'hasnt': 'hasn’t',
  'havent': 'haven’t',
  'hadnt': 'hadn’t',
  'couldnt': 'couldn’t',
  'wouldnt': 'wouldn’t',
  'shouldnt': 'shouldn’t',
  'mustnt': 'mustn’t',
  'neednt': 'needn’t',
  'aint': 'ain’t',
  'im': 'i’m',
  'ive': 'i’ve',
  'youre': 'you’re',
  'youve': 'you’ve',
  'youll': 'you’ll',
  'youd': 'you’d',
  'theyre': 'they’re',
  'theyve': 'they’ve',
  'theyll': 'they’ll',
  'theyd': 'they’d',
  'weve': 'we’ve',
  'thats': 'that’s',
  'whats': 'what’s',
  'wheres': 'where’s',
  'theres': 'there’s',
  'heres': 'here’s',
  'whos': 'who’s',
  'hows': 'how’s',
  'shes': 'she’s',
  'itll': 'it’ll',
  'thatll': 'that’ll',
  'shouldve': 'should’ve',
  'wouldve': 'would’ve',
  'couldve': 'could’ve',
};

String _restoreContraction(String word) {
  final fixed = _contractions[word.toLowerCase()];
  if (fixed == null) return word;
  // "Im" ve "Ive" yalnız büyük I ile ("im" bir kısaltma eki de olabilir).
  if (fixed.startsWith('i’') && !word.startsWith('I')) return word;
  if (word == word.toUpperCase() && word.length > 1 && !word.startsWith('I')) {
    return fixed.toUpperCase();
  }
  final first = fixed.startsWith('i’') || word[0] != word[0].toLowerCase();
  return first ? fixed[0].toUpperCase() + fixed.substring(1) : fixed;
}

/// Düz ve ters yönde okunmuş tırnakları yönüne göre kıvrık yapar: önünde
/// satır başı, boşluk ya da açılan ayraç varsa açılış, yoksa kapanış.
/// Kelime içindeki kesmeler bu noktada zaten ’ olmuştur.
String _curlQuotes(String s) {
  final out = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final c = s[i];
    final isDouble = c == '"' || c == '“' || c == '”' || c == '„';
    final isSingle = c == "'" || c == '‘' || c == '`' || c == '´';
    if (!isDouble && !isSingle) {
      out.write(c);
      continue;
    }
    final prev = i == 0 ? ' ' : s[i - 1];
    final next = i + 1 < s.length ? s[i + 1] : ' ';
    final opensAfter = RegExp(r'[\s(\[“‘—–-]').hasMatch(prev);
    final nextIsSpace = RegExp(r'\s').hasMatch(next);
    // "’Tis", "’em", "’90s": kelime başındaki kesme; açılış tırnağı değil.
    final elision =
        isSingle &&
        opensAfter &&
        RegExp(
          r'^(?:tis|twas|em|cause|til|round|\d\d)s?\b',
          caseSensitive: false,
        ).hasMatch(s.substring(i + 1));
    // Satır başındaki tırnak (ardından boşluk okunsa da) açılıştır.
    final opening = (i == 0 || opensAfter && !nextIsSpace) && !elision;
    if (isDouble) {
      out.write(opening ? '“' : '”');
    } else {
      out.write(opening ? '‘' : '’');
    }
  }
  return out.toString();
}

/// Sayfa tek tırnaklı konuşma kullanıyor mu (İngiliz dizgisi: ‘…’)?
/// Satırlar [fixOcrPunctuation]'dan geçmiş olmalı. Tek tırnaklar açık ara
/// çoksa, OCR'ın çift okuduğu tırnaklar da tek sayılır.
bool prefersSingleQuotes(Iterable<String> lines) {
  var single = 0;
  var double = 0;
  for (final l in lines) {
    single += _quoteSingle.allMatches(l).length;
    double += RegExp('[“”]').allMatches(l).length;
  }
  return single >= 2 && double * 3 <= single;
}

/// Kelime içi kesme olmayan tek tırnaklar: ‘ ya da noktalamadan sonra,
/// satır sonunda veya boşluktan önce gelen ’.
final _quoteSingle = RegExp(r"‘|(?<![\p{L}\p{N}])’|’(?=\s|$)", unicode: true);

/// Çift tırnakları tek tırnağa çevirir (bkz. [prefersSingleQuotes]).
String toSingleQuotes(String line) =>
    line.replaceAll('“', '‘').replaceAll('”', '’');

/// Tek tırnaklı sayfada konuşma paragrafının eksik tırnağını tamamlar:
/// - ‘ ile başlayıp kapanmayan kısa paragraf (ör. "‘Hmpph?") kapatılır.
///   Uzun paragrafta dokunulmaz: birden çok paragraflık konuşmada ara
///   paragraflar kapanmaz.
/// - Açılışı olmadan noktalamadan sonra kapanan paragrafın başına ‘ eklenir
///   ("You know what it is … machine.’"). Sayfanın ilk paragrafı önceki
///   sayfadan sürüyor olabileceği için [first] iken eklenmez; son paragraf
///   da sonraki sayfada sürebileceği için [last] iken kapatılmaz.
String balanceDialogue(
  String paragraph, {
  bool first = false,
  bool last = false,
}) {
  final p = paragraph;
  if (p.isEmpty) return p;
  final closings = RegExp(r"(?<=[.!?,…—–-])’(?=\s|$)").allMatches(p).toList();
  final opens = '‘'.allMatches(p).length;
  if (p.startsWith('‘')) {
    final lastOpen = p.lastIndexOf('‘');
    final closedAfter = closings.any((m) => m.start > lastOpen);
    if (!last &&
        !closedAfter &&
        !p.endsWith('’') &&
        p.length <= 80 &&
        RegExp(r'[.!?…]$').hasMatch(p)) {
      return '$p’';
    }
    return p;
  }
  if (!first && opens == 0 && closings.isNotEmpty) return '‘$p';
  return p;
}
