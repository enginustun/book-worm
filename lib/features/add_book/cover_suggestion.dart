import 'package:material_ui/material_ui.dart';

/// Kapakta okunan bir satır: metin ve kapağa oranla konumu (0-1).
class CoverLine {
  const CoverLine(this.text, this.box);

  final String text;
  final Rect box;
}

class CoverSuggestion {
  const CoverSuggestion({this.title = '', this.author = ''});

  final String title;
  final String author;
}

/// Kapaktaki en büyük yazıyı başlık, sonraki en büyüğü yazar olarak önerir.
/// Başlığa yakın ve neredeyse aynı boydaki satırlar başlığa eklenir.
CoverSuggestion suggestFromCover(List<CoverLine> raw) {
  final lines = raw
      .map((l) => CoverLine(_clean(l.text), l.box))
      .where((l) => l.text.length >= 2)
      .toList();
  if (lines.isEmpty) return const CoverSuggestion();

  lines.sort((a, b) => b.box.height.compareTo(a.box.height));
  final tallest = lines.first;
  final titleLines =
      lines
          .where(
            (l) =>
                l.box.height >= tallest.box.height * 0.8 &&
                (l.box.center.dy - tallest.box.center.dy).abs() <
                    tallest.box.height * 3,
          )
          .toList()
        ..sort((a, b) => a.box.top.compareTo(b.box.top));
  final rest = lines.where((l) => !titleLines.contains(l)).toList();

  return CoverSuggestion(
    title: titleLines.map((l) => l.text).join(' '),
    author: rest.isEmpty ? '' : rest.first.text,
  );
}

/// Seyrek dizilmiş harfleri ("I S A A C") birleştirir, boşlukları sadeleştirir.
String _clean(String text) {
  var t = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  final tokens = t.split(' ');
  final singles = tokens.where((w) => w.length == 1).length;
  if (tokens.length >= 3 && singles >= tokens.length - 1) {
    t = tokens.join();
  }
  return t;
}
