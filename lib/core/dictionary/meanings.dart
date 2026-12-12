/// Anlam listeleri: kartta ve kullanıcı sözlüğünde anlamlar "; " ile
/// ayrılmış tek metin olarak tutulur.
List<String> splitMeanings(String text) => [
  for (final m in text.split(RegExp(r'[;\n]')))
    if (m.trim().isNotEmpty) m.trim(),
];

/// Kullanıcının yazdığı metin: virgül de ayırır.
List<String> parseTypedMeanings(String text) => [
  for (final m in splitMeanings(text))
    for (final p in m.split(','))
      if (p.trim().isNotEmpty) p.trim(),
];

/// Karşılaştırma için: büyük/küçük harf farkı (Türkçe i/ı dahil) sayılmaz.
String meaningKey(String m) =>
    m.trim().replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();

/// [added] içindekileri, aynısı yoksa, sona ekler.
List<String> mergeMeanings(List<String> existing, List<String> added) {
  final result = <String>[];
  final seen = <String>{};
  for (final m in [...existing, ...added]) {
    if (seen.add(meaningKey(m))) result.add(m);
  }
  return result;
}

/// Baş harfi küçültür; Türkçede İ → i, I → ı. Kısaltmalara (NATO) dokunmaz.
String lowercaseFirst(String s, {String language = 'tr'}) {
  if (s.isEmpty) return s;
  if (s.length > 1) {
    final second = s[1];
    if (second != second.toLowerCase()) return s;
  }
  final first = switch (s[0]) {
    'İ' => 'i',
    'I' when language == 'tr' => 'ı',
    final c => c.toLowerCase(),
  };
  return first + s.substring(1);
}
