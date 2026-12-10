import 'page_text.dart';

class TocEntry {
  const TocEntry(this.title, this.page);

  final String title;
  final int page;
}

/// İçindekiler sayfasının OCR satırlarından bölüm listesi çıkarır.
/// Vision başlıkları ve sağdaki sayfa numaralarını çoğu zaman ayrı satırlar
/// olarak verir; numara, aynı yükseklikteki başlıkla eşleştirilir. Başlık ve
/// numara tek satırdaysa ("Robbie ..... 5") doğrudan ayrılır. Numarası
/// olmayan satırlar ("Contents" gibi başlıklar) atlanır.
List<TocEntry> parseToc(List<OcrLine> lines) {
  final numbers = <OcrLine>[];
  final titles = <OcrLine>[];
  for (final l in lines) {
    (parseLooseNumber(l.text) != null ? numbers : titles).add(l);
  }
  final used = <OcrLine>{};
  final entries = <(double, TocEntry)>[];
  final inline = RegExp(r'^(.*?\S)[\s.·…_]+([\dIlO]{1,4})$');
  for (final t in titles) {
    final text = t.text.trim();
    // Önce aynı satırdaki sayıya bak.
    final m = inline.firstMatch(text);
    if (m != null) {
      final n = parseLooseNumber(m.group(2)!);
      if (n != null && RegExp(r'\d').hasMatch(m.group(2)!)) {
        entries.add((t.box.center.dy, TocEntry(m.group(1)!, n)));
        continue;
      }
    }
    OcrLine? best;
    var bestDist = double.infinity;
    for (final n in numbers) {
      if (used.contains(n) || n.box.left < t.box.left) continue;
      final d = (n.box.center.dy - t.box.center.dy).abs();
      if (d < bestDist) {
        best = n;
        bestDist = d;
      }
    }
    if (best == null || bestDist > t.box.height * 0.8) continue;
    used.add(best);
    entries.add((
      t.box.center.dy,
      TocEntry(text, parseLooseNumber(best.text)!),
    ));
  }
  entries.sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final e in entries) e.$2];
}
