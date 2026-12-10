import '../../core/db/database.dart';
import '../../core/ocr/page_text.dart';
import '../../core/ocr/toc_parser.dart';

/// Okuma ekranında bir sayfa: paragrafları ve önceki sayfadan devam edip
/// etmediği.
class ReaderPage {
  const ReaderPage(
    this.page,
    this.paragraphs, {
    this.continues = false,
    this.toc = const [],
  });

  final BookPage page;
  final List<String> paragraphs;

  /// İçindekiler sayfasıysa bölümler; paragraf yerine liste olarak
  /// gösterilir.
  final List<TocEntry> toc;

  /// Önceki sayfanın son paragrafı cümle ortasında bittiyse bu sayfanın
  /// ilk paragrafı onun devamıdır.
  final bool continues;
}

final _paragraphBreak = RegExp(r'\n\s*\n');
final _sentenceEnd = RegExp('[.!?…:;"”’\'»)\\]]\$');

/// Sayfaların metnini (elle düzeltilmişse o) paragraflara böler.
List<ReaderPage> buildReaderPages(List<BookPage> pages) {
  final result = <ReaderPage>[];
  String? previousLast;
  for (final page in pages) {
    final toc = page.isToc && page.ocrLines != null
        ? parseToc(decodeOcrLines(page.ocrLines!))
        : const <TocEntry>[];
    if (toc.isNotEmpty) {
      result.add(ReaderPage(page, const [], toc: toc));
      previousLast = null;
      continue;
    }
    final text = page.editedText ?? page.ocrText;
    final paragraphs = [
      for (final p in text.split(_paragraphBreak))
        if (p.trim().isNotEmpty) p.replaceAll('\n', ' ').trim(),
    ];
    result.add(
      ReaderPage(
        page,
        paragraphs,
        continues:
            paragraphs.isNotEmpty &&
            previousLast != null &&
            !_sentenceEnd.hasMatch(previousLast),
      ),
    );
    if (paragraphs.isNotEmpty) previousLast = paragraphs.last;
  }
  return result;
}

String _norm(String s) => s
    .toLowerCase()
    .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
    .trim();

/// Bölüm açılış sayfasında başlığı ayırır: sayfanın ilk paragrafları
/// başlığın parçalarıysa (ör. "1" ve "Robbie") onları, ilk paragraf
/// başlıkla başlayıp metinle sürüyorsa başlık kısmını ayrı paragraf yapar.
/// Sayfa paragrafları ve baştaki başlık paragrafı sayısını döndürür.
(List<String>, int) splitChapterHeading(List<String> paragraphs, String title) {
  final t = _norm(title);
  if (t.isEmpty || paragraphs.isEmpty) return (paragraphs, 0);
  var count = 0;
  var covered = '';
  while (count < paragraphs.length && count < 3) {
    final p = _norm(paragraphs[count]);
    final next = covered.isEmpty ? p : '$covered $p';
    if (p.isEmpty || paragraphs[count].length > 80 || !t.contains(next)) break;
    covered = next;
    count++;
  }
  if (count > 0) return (paragraphs, count);
  // Başlık ilk paragrafın başına yapışmış.
  final first = paragraphs.first;
  final words = first.split(' ');
  for (var n = 1; n < words.length && n <= 12; n++) {
    final head = words.take(n).join(' ');
    if (_norm(head) == t) {
      return ([head, words.skip(n).join(' '), ...paragraphs.skip(1)], 1);
    }
  }
  return (paragraphs, 0);
}
