/// Sözlükte bulunamayan çekimli İngilizce kelimeler için olası kökler.
/// Önce sözlükteki çekim tablosuna bakılır; bu kurallar yedektir.
/// Sıra önemlidir: daha olası kök önce gelir.
List<String> englishLemmaCandidates(String word) {
  final w = word.toLowerCase();
  final out = <String>[];
  void add(String s) {
    if (s.length >= 2 && s != w && !out.contains(s)) out.add(s);
  }

  bool doubled(String s) =>
      s.length >= 2 &&
      s[s.length - 1] == s[s.length - 2] &&
      !'aeiouls'.contains(s[s.length - 1]);

  // İyelik: robot's, robots'
  if (w.endsWith("'s") || w.endsWith('’s')) add(w.substring(0, w.length - 2));
  if (w.endsWith("s'") || w.endsWith('s’')) add(w.substring(0, w.length - 1));

  if (w.endsWith('ies') && w.length > 4) {
    add('${w.substring(0, w.length - 3)}y');
  }
  if (w.endsWith('ves') && w.length > 4) {
    add('${w.substring(0, w.length - 3)}f');
    add('${w.substring(0, w.length - 3)}fe');
  }
  if (w.endsWith('es') && w.length > 3) add(w.substring(0, w.length - 2));
  if (w.endsWith('s') && !w.endsWith('ss') && w.length > 3) {
    add(w.substring(0, w.length - 1));
  }

  if (w.endsWith('ied') && w.length > 4) {
    add('${w.substring(0, w.length - 3)}y');
  }
  if (w.endsWith('ed') && w.length > 3) {
    final stem = w.substring(0, w.length - 2);
    if (doubled(stem)) add(stem.substring(0, stem.length - 1));
    add('${stem}e');
    add(stem);
    add(w.substring(0, w.length - 1)); // loved → love
  }

  if (w.endsWith('ying') && w.length > 5) {
    add('${w.substring(0, w.length - 4)}ie'); // lying → lie
  }
  if (w.endsWith('ing') && w.length > 4) {
    final stem = w.substring(0, w.length - 3);
    if (doubled(stem)) add(stem.substring(0, stem.length - 1));
    add(stem);
    add('${stem}e');
  }

  if (w.endsWith('iest') && w.length > 5) {
    add('${w.substring(0, w.length - 4)}y');
  }
  if (w.endsWith('ier') && w.length > 4) {
    add('${w.substring(0, w.length - 3)}y');
  }
  if (w.endsWith('est') && w.length > 4) {
    final stem = w.substring(0, w.length - 3);
    if (doubled(stem)) add(stem.substring(0, stem.length - 1));
    add(stem);
    add('${stem}e');
  }
  if (w.endsWith('er') && w.length > 3) {
    final stem = w.substring(0, w.length - 2);
    if (doubled(stem)) add(stem.substring(0, stem.length - 1));
    add(stem);
    add('${stem}e');
  }
  if (w.endsWith('ily') && w.length > 4) {
    add('${w.substring(0, w.length - 3)}y');
  }
  if (w.endsWith('ly') && w.length > 4) add(w.substring(0, w.length - 2));
  return out;
}

/// Dokunulan yerdeki kelime: harf, kesme ve kelime içi tire.
final wordPattern = RegExp(
  r"[\p{L}\p{M}]+(?:['’-][\p{L}\p{M}]+)*",
  unicode: true,
);

/// [text] içinde [offset] konumundaki kelime ve aralığı.
({String word, int start, int end})? wordAt(String text, int offset) {
  for (final m in wordPattern.allMatches(text)) {
    if (offset >= m.start && offset < m.end) {
      return (word: m.group(0)!, start: m.start, end: m.end);
    }
    if (m.start > offset) break;
  }
  return null;
}

/// [offset] konumunu içeren cümle (kart için bağlam).
String sentenceAt(String text, int offset) {
  final ends = RegExp(r'[.!?…]+["”’)\]]*\s+|\n\s*\n');
  var start = 0;
  var end = text.length;
  for (final m in ends.allMatches(text)) {
    if (m.end <= offset) {
      start = m.end;
    } else if (m.start >= offset) {
      end = m.end;
      break;
    }
  }
  return text.substring(start, end).replaceAll(RegExp(r'\s+'), ' ').trim();
}
