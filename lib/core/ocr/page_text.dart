import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'ocr_punctuation.dart';

/// OCR'dan gelen bir satır; konum sayfaya oranla (0-1, sol üstten).
class OcrLine {
  const OcrLine(this.text, this.box);

  final String text;
  final Rect box;
}

/// Ham OCR satırlarının veritabanında saklanan biçimi (JSON).
String encodeOcrLines(List<OcrLine> lines) => jsonEncode([
  for (final l in lines)
    [l.text, l.box.left, l.box.top, l.box.right, l.box.bottom],
]);

/// Veritabanında saklanan ham OCR satırlarını (JSON) geri açar.
List<OcrLine> decodeOcrLines(String json) => [
  for (final l in jsonDecode(json) as List)
    OcrLine(
      l[0] as String,
      Rect.fromLTRB(
        (l[1] as num).toDouble(),
        (l[2] as num).toDouble(),
        (l[3] as num).toDouble(),
        (l[4] as num).toDouble(),
      ),
    ),
];

class PageText {
  const PageText(this.text, this.printedPageNo);

  /// Paragraflar boş satırla ayrılmış; sayfa numarası ve üst bilgi çıkarılmış.
  final String text;
  final int? printedPageNo;
}

/// Bir sayfanın OCR satırlarını okunabilir metne çevirir:
/// - Üst ya da alt kenardaki tek başına sayı basılı sayfa numarasıdır.
/// - Sayfa numarasıyla aynı satırdaki ya da kitap adı/yazarıyla eşleşen
///   üst satırlar (sayfa üst bilgisi) atılır.
/// - Satırlar paragraflara birleştirilir (bkz. [buildParagraphs]).
/// - Noktalama hataları [language] kurallarıyla düzeltilir (bkz.
///   [fixOcrPunctuation]).
PageText analyzePage(
  List<OcrLine> lines, {
  List<String> runningHeaders = const [],
  double edge = 0.1,
  String language = 'en',
}) {
  bool isNumber(OcrLine l) => parsePageNumber(l) != null;

  final bottom =
      lines.where((l) => l.box.center.dy > 1 - edge && isNumber(l)).toList()
        ..sort((a, b) => b.box.center.dy.compareTo(a.box.center.dy));
  final top = lines.where((l) => l.box.center.dy < edge && isNumber(l)).toList()
    ..sort((a, b) => a.box.center.dy.compareTo(b.box.center.dy));
  final pageLine = bottom.isNotEmpty
      ? bottom.first
      : (top.isNotEmpty ? top.first : null);

  final headers = runningHeaders.map(_normalize).where((h) => h.length >= 3);
  bool isHeader(OcrLine l) {
    if (l.box.center.dy >= edge) return false;
    // Sayfa numarasıyla aynı yükseklikteki kısa üst satır (ör. "I, ROBOT
    // 3"). Eğik sayfada metnin ilk satırının kutusu da numaraya
    // yaklaşabildiği için sayfa genişliğindeki satırlar üst bilgi sayılmaz.
    if (pageLine != null &&
        pageLine.box.center.dy < edge &&
        l.box.width < 0.6 &&
        (l.box.center.dy - pageLine.box.center.dy).abs() <
            math.min(l.box.height, pageLine.box.height)) {
      return true;
    }
    final n = _normalize(l.text);
    return n.isNotEmpty && headers.any((h) => n == h || n.contains(h));
  }

  // Vision satırları okuma sırasıyla verir. Kavisli ya da eğik sayfalarda
  // kutular üst üste bindiği için yeniden sıralamak sırayı bozuyordu; bu
  // yüzden gelen sıra korunur.
  var body = lines
      .where((l) => !identical(l, pageLine) && !isHeader(l))
      .where((l) => l.text.trim().isNotEmpty)
      .map((l) => OcrLine(fixOcrPunctuation(l.text, language: language), l.box))
      .toList();

  // İngiliz dizgisinde konuşmalar tek tırnakla; OCR'ın çift okuduğu
  // tırnaklar düzeltilir, eksik kalanlar paragrafta tamamlanır.
  final single =
      language == 'en' && prefersSingleQuotes(body.map((l) => l.text));
  if (single) {
    body = [for (final l in body) OcrLine(toSingleQuotes(l.text), l.box)];
  }
  var text = buildParagraphs(body);
  if (single) {
    final paragraphs = text.split('\n\n');
    text = [
      for (var i = 0; i < paragraphs.length; i++)
        balanceDialogue(
          paragraphs[i],
          first: i == 0,
          last: i == paragraphs.length - 1,
        ),
    ].join('\n\n');
  }

  return PageText(text, pageLine == null ? null : parsePageNumber(pageLine));
}

/// Sayfa kenarındaki bir satırı sayfa numarası olarak okur. Eski stil
/// rakamlarda OCR 1'i "I" ya da "l", 0'ı "O" verebilir ("IO" = 10); bu
/// yüzden harfli yazımlar, rakam içeriyorsa ya da sayfanın köşesindeyse
/// (ortadaki "I" bölüm numarası olabilir) kabul edilir.
int? parsePageNumber(OcrLine line) {
  final t = line.text.trim();
  if (RegExp(r'^\d{1,4}$').hasMatch(t)) return int.parse(t);
  if (!RegExp(r'^[\dIlO|]{1,4}$').hasMatch(t)) return null;
  final atCorner = line.box.left < 0.2 || line.box.right > 0.8;
  if (!atCorner && !RegExp(r'\d').hasMatch(t)) return null;
  return parseLooseNumber(t);
}

/// "IO2" gibi harfle okunmuş eski stil rakamları sayıya çevirir.
int? parseLooseNumber(String text) {
  final t = text.trim();
  if (!RegExp(r'^[\dIlO|]{1,4}$').hasMatch(t)) return null;
  final n = int.parse(t.replaceAll(RegExp(r'[Il|]'), '1').replaceAll('O', '0'));
  return n == 0 ? null : n;
}

/// Satırları paragraflara birleştirir. Yeni paragraf başlar:
/// - satır, önceki ve sonraki satırdan belirgin içeriden başlıyorsa
///   (girinti; komşulara göre bakıldığı için eğik sayfada da çalışır),
/// - önceki satırla arasında normalden büyük boşluk varsa,
/// - önceki satır sağ kenara varmadan bitmişse (kısa son satır).
/// Satır sonunda tireyle bölünmüş kelimeler birleştirilir.
String buildParagraphs(List<OcrLine> lines) {
  if (lines.isEmpty) return '';
  double median(List<double> v) => (v..sort())[v.length ~/ 2];
  final lefts = lines.map((l) => l.box.left).toList()..sort();
  final rights = lines.map((l) => l.box.right).toList()..sort();
  final margin = lefts[(lefts.length * 0.1).floor()];
  final rightEdge =
      rights[(rights.length * 0.9).floor().clamp(0, rights.length - 1)];
  final width = rightEdge - margin;
  final spacing = lines.length < 3
      ? median(lines.map((l) => l.box.height).toList())
      : median([
          for (var i = 1; i < lines.length; i++)
            (lines[i].box.center.dy - lines[i - 1].box.center.dy).abs(),
        ]);

  bool indented(int i) {
    final neighbours = [
      if (i > 0) lines[i - 1].box.left,
      if (i + 1 < lines.length) lines[i + 1].box.left,
    ];
    if (neighbours.isEmpty) return false;
    final base = neighbours.reduce((a, b) => a < b ? a : b);
    return lines[i].box.left - base > width * 0.02;
  }

  final paragraphs = <String>[];
  var current = StringBuffer();
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    final text = line.text.trim();
    if (i > 0) {
      final prev = lines[i - 1];
      final gap = line.box.center.dy - prev.box.center.dy > spacing * 1.7;
      final prevShort = rightEdge - prev.box.right > width * 0.12;
      if (indented(i) || gap || prevShort) {
        paragraphs.add(current.toString());
        current = StringBuffer();
      }
    }
    if (current.isEmpty) {
      current.write(text);
    } else {
      final soFar = current.toString();
      final hyphenated =
          RegExp(r'\p{L}[-‐]$', unicode: true).hasMatch(soFar) &&
          RegExp(r'^\p{Ll}', unicode: true).hasMatch(text);
      current = StringBuffer(
        hyphenated
            ? soFar.substring(0, soFar.length - 1) + text
            : '$soFar $text',
      );
    }
  }
  paragraphs.add(current.toString());
  return paragraphs.where((p) => p.isNotEmpty).join('\n\n');
}

/// Üst bilgi karşılaştırması için: küçük harf, yalnızca harfler; OCR'ın
/// sık karıştırdığı 1/I ve 0/O eşitlenir.
String _normalize(String s) => s
    .toLowerCase()
    .replaceAll('1', 'i')
    .replaceAll('0', 'o')
    .replaceAll(RegExp(r'[^\p{L}]', unicode: true), '');
