import 'page_text.dart';

/// Bir bölüm: başlığı, kitaptaki sayfa numarası ve taranmışsa sayfanın
/// sıradaki yeri.
class Chapter {
  const Chapter(this.title, {this.pageNo, this.pageIndex});

  final String title;
  final int? pageNo;

  /// Taranan sayfalar arasındaki yeri; bölüm henüz taranmadıysa null.
  final int? pageIndex;
}

/// Sayfa bir bölümün açılış sayfasıysa başlığını döndürür.
///
/// Bölüm açılışları çoğu kitapta aynı görünür: metin sayfanın aşağısından
/// başlar ve üstte ortalanmış kısa satırlar (bölüm numarası, adı) durur;
/// başlıkla metin arasında büyük bir boşluk vardır. Üst bilgi ve sayfa
/// numarası satırları (sayfanın en üstü) hesaba katılmaz.
String? detectChapterHeading(List<OcrLine> lines, {double edge = 0.1}) {
  final usable = [
    for (final l in lines)
      if (l.box.center.dy >= edge && l.text.trim().isNotEmpty) l,
  ];
  final bodyIndex = usable.indexWhere((l) => l.box.width > 0.5);
  if (bodyIndex <= 0) return null;
  final body = usable[bodyIndex];
  if (body.box.top < 0.25) return null;

  final above = usable.sublist(0, bodyIndex);
  final centered = above.every(
    (l) => (l.box.center.dx - 0.5).abs() < 0.12 && l.box.width < 0.6,
  );
  if (!centered) return null;

  final heights = [for (final l in usable) l.box.height]..sort();
  final lineHeight = heights[heights.length ~/ 2];
  final gap = body.box.top - above.last.box.bottom;
  if (gap < lineHeight * 3) return null;

  return above.map((l) => l.text.trim()).join(' ');
}
