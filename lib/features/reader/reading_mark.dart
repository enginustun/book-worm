import 'package:material_ui/material_ui.dart';

import '../../core/dictionary/lemmatizer.dart';
import '../../core/srs/card_type.dart' show findWordsIn;

/// Kullanıcının "Burada kaldım" diye işaretlediği kelime. Her kitapta bir
/// tane; ayarlarda `read_mark_<kitapId>` altında durur.
class ReadingMark {
  const ReadingMark(this.pageId, this.offset, this.word);

  static String keyOf(int bookId) => 'read_mark_$bookId';

  static ReadingMark? parse(String? value) {
    final parts = value?.split(':') ?? const [];
    if (parts.length != 3 || parts[2].isEmpty) return null;
    final page = int.tryParse(parts[0]), offset = int.tryParse(parts[1]);
    return page == null || offset == null
        ? null
        : ReadingMark(page, offset, parts[2]);
  }

  final int pageId;

  /// Kelimenin sayfa metnindeki yeri.
  final int offset;
  final String word;

  String encode() => '$pageId:$offset:$word';

  /// Kelimenin [text] içindeki şimdiki aralığı. Sayfa düzeltilince ya da
  /// yeniden okununca yer kayabilir: kelimenin en yakın geçtiği yere, hiç
  /// yoksa aynı yerdeki kelimeye bakılır.
  (int, int)? rangeIn(String text) {
    (int, int)? best;
    for (final r in findWordsIn(text, word)) {
      if (best == null || (r.$1 - offset).abs() < (best.$1 - offset).abs()) {
        best = r;
      }
    }
    if (best != null) return best;
    final w = wordAt(text, offset);
    return w == null ? null : (w.start, w.end);
  }
}

/// İşaretli satırın solundaki boşluğa küçük bir bayrak çizer. Metnin içine
/// öğe eklenmez: konumlar (vurgu, seçim) kaymasın.
class ReadingMarkPainter extends CustomPainter {
  ReadingMarkPainter({required this.line, required this.color});

  /// İşaretli kelimenin kutusu (çizim alanına göre); yerleşimden sonra
  /// sorulur.
  final Rect? Function() line;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = line();
    if (r == null) return;
    const icon = Icons.flag;
    final glyph = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontSize: 17,
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          color: color,
        ),
      ),
    )..layout();
    glyph.paint(canvas, Offset(-20, r.center.dy - glyph.height / 2));
    glyph.dispose();
  }

  @override
  bool shouldRepaint(ReadingMarkPainter old) => true;
}
