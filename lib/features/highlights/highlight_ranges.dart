/// Okuma ekranında bir sayfanın metni, paragraflar [paragraphSeparator] ile
/// birleştirilmiş olarak tek parça çizilir. Seçilen metin bu dizenin bir
/// parçasıdır; vurgular da bu dizede aranır.
const paragraphSeparator = '\n\n';

String pageString(List<String> paragraphs) =>
    paragraphs.join(paragraphSeparator);

/// Sayfa sınırında bölünen vurgunun parça olarak eşleşmesi için en az
/// uzunluk; daha kısası rastlantıyla eşleşebilir.
const _minPartial = 8;

/// Metinde vurgulanacak bölüm.
class HighlightRange {
  const HighlightRange(this.start, this.end, this.id);

  final int start;
  final int end;

  /// Vurgunun kimliği.
  final int id;
}

/// Vurgunun aranacak bilgisi; veritabanı satırından bağımsız tutulur.
class HighlightRef {
  const HighlightRef({
    required this.id,
    required this.pageId,
    required this.content,
    this.start = 0,
  });

  final int id;
  final int pageId;
  final String content;
  final int start;
}

/// [text] içinde vurguların yerini bulur.
///
/// - Bu sayfaya ait vurgu tam olarak aranır; birden çok geçerse kayıtlı
///   konuma en yakını seçilir. Bulunamazsa ve sayfa vurgunun başıyla
///   bitiyorsa (vurgu sonraki sayfaya taşmış) o baş kısım vurgulanır.
/// - Önceki sayfaya ait vurgunun sonu bu sayfanın başındaysa o kısım
///   vurgulanır (sayfa sayfa modunda bölünen paragraf).
List<HighlightRange> findHighlightRanges(
  String text,
  int pageId,
  int? previousPageId,
  List<HighlightRef> highlights,
) {
  final result = <HighlightRange>[];
  final trimmedEnd = text.trimRight();
  for (final h in highlights) {
    final content = h.content.trim();
    if (content.isEmpty) continue;
    if (h.pageId == pageId) {
      final at = _nearest(text, content, h.start);
      if (at >= 0) {
        result.add(HighlightRange(at, at + content.length, h.id));
        continue;
      }
      for (var k = content.length - 1; k >= _minPartial; k--) {
        final head = content.substring(0, k).trimRight();
        if (head.length >= _minPartial && trimmedEnd.endsWith(head)) {
          result.add(
            HighlightRange(
              trimmedEnd.length - head.length,
              trimmedEnd.length,
              h.id,
            ),
          );
          break;
        }
      }
    } else if (previousPageId != null && h.pageId == previousPageId) {
      if (text.contains(content)) continue; // Tamamı başka sayfada olmalı.
      final lead = text.length - text.trimLeft().length;
      for (var k = content.length - 1; k >= _minPartial; k--) {
        final tail = content.substring(content.length - k).trimLeft();
        if (tail.length >= _minPartial && text.startsWith(tail, lead)) {
          result.add(HighlightRange(lead, lead + tail.length, h.id));
          break;
        }
      }
    }
  }
  result.sort((a, b) => a.start.compareTo(b.start));
  return result;
}

int _nearest(String text, String content, int hint) {
  var best = -1;
  for (
    var i = text.indexOf(content);
    i >= 0;
    i = text.indexOf(content, i + 1)
  ) {
    if (best < 0 || (i - hint).abs() < (best - hint).abs()) best = i;
  }
  return best;
}
