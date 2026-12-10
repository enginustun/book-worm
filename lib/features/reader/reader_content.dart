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

/// Kaydırmalı mod için: sayfa sonunda yarım kalan paragrafı sonraki
/// sayfadaki devamıyla birleştirir. Sayfa ayracı birleşen paragraftan sonra
/// görünür.
List<ReaderPage> mergeContinuations(List<ReaderPage> pages) {
  final result = [...pages];
  for (var i = 1; i < result.length; i++) {
    final page = result[i];
    if (!page.continues) continue;
    // Önceki sayfa boşsa (okunmamış) daha geriye bakılır.
    var j = i - 1;
    while (j >= 0 && result[j].paragraphs.isEmpty) {
      j--;
    }
    if (j < 0) continue;
    final prev = result[j];
    final last = prev.paragraphs.last;
    final first = page.paragraphs.first;
    final joined =
        RegExp(r'\p{L}[-‐]$', unicode: true).hasMatch(last) &&
            RegExp(r'^\p{Ll}', unicode: true).hasMatch(first)
        ? last.substring(0, last.length - 1) + first
        : '$last $first';
    result[j] = ReaderPage(prev.page, [
      ...prev.paragraphs.sublist(0, prev.paragraphs.length - 1),
      joined,
    ], continues: prev.continues);
    result[i] = ReaderPage(page.page, page.paragraphs.sublist(1));
  }
  return result;
}
