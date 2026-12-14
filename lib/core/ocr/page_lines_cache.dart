import '../db/database.dart';
import 'chapters.dart';
import 'page_text.dart';
import 'toc_parser.dart';

/// Sayfanın ham OCR satırlarından çıkarılan içindekiler ve bölüm başlığı,
/// sayfa başına önbellekte. Sayfa listesi her değiştiğinde (tarama sürerken
/// sık) bütün sayfaların JSON'unu yeniden açmamak için; satırlar değişince
/// (uzunluk ve özet farklı) yeniden hesaplanır.
final _toc = <int, ({int key, List<TocEntry> value})>{};
final _heading = <int, ({int key, String? value})>{};

int _keyOf(String lines) => Object.hash(lines.length, lines.hashCode);

/// İçindekiler sayfasının bölümleri; içindekiler değilse ya da satırı
/// yoksa boş.
List<TocEntry> tocOfPage(BookPage page) {
  final lines = page.ocrLines;
  if (!page.isToc || lines == null) return const [];
  final key = _keyOf(lines);
  final cached = _toc[page.id];
  if (cached != null && cached.key == key) return cached.value;
  final value = parseToc(decodeOcrLines(lines));
  _toc[page.id] = (key: key, value: value);
  return value;
}

/// Sayfa bir bölümün açılışıysa başlığı.
String? chapterHeadingOfPage(BookPage page) {
  final lines = page.ocrLines;
  if (page.isToc || lines == null) return null;
  final key = _keyOf(lines);
  final cached = _heading[page.id];
  if (cached != null && cached.key == key) return cached.value;
  final value = detectChapterHeading(decodeOcrLines(lines));
  _heading[page.id] = (key: key, value: value);
  return value;
}
