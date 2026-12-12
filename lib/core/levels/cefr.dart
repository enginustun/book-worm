import 'package:material_ui/material_ui.dart';

import '../dictionary/dictionary.dart';
import '../../l10n/app_localizations.dart';

/// Kelime seviyeleri (CEFR): 1 A1 … 6 C2. Seviyeler sözlükteki `cefr`
/// tablosundan (CEFR-J Wordlist 1.5 ve Octanove C1/C2 listesi).
const cefrCodes = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

String cefrCode(int level) => cefrCodes[level.clamp(1, 6) - 1];

String cefrName(AppLocalizations l10n, int level) => switch (level) {
  1 => l10n.levelA1,
  2 => l10n.levelA2,
  3 => l10n.levelB1,
  4 => l10n.levelB2,
  5 => l10n.levelC1,
  _ => l10n.levelC2,
};

/// Seviyenin zemin rengi. Açık ve koyu sayfa için ayrı altı renk: gri,
/// turkuaz, sarı, turuncu, kırmızı, pembe. Tonlar, okuma zeminlerinin
/// hepsinde birbirinden ve zeminden ayırt edilecek, üstündeki yazı da
/// okunacak (en az 4,5) şekilde seçildi; test/cefr_colors_test.dart ölçer.
/// Mor, bakılan kelimenin işaretine ayrıldı.
Color cefrColor(int level, {required bool dark}) {
  final colors = dark ? _darkColors : _lightColors;
  return colors[level.clamp(1, 6) - 1].withAlpha(cefrAlpha);
}

/// Seviye renginin opaklığı (0-255).
const cefrAlpha = 179;

const _lightColors = [
  Color(0xFFB0B4B8),
  Color(0xFF5FF2F8),
  Color(0xFFF9E845),
  Color(0xFFFAA231),
  Color(0xFFF8614D),
  Color(0xFFE271CC),
];

const _darkColors = [
  Color(0xFF46505F),
  Color(0xFF0F8286),
  Color(0xFF6E6A00),
  Color(0xFFBF640F),
  Color(0xFFA01414),
  Color(0xFFE8218F),
];

/// Kitabın seviyesi ve kelimelerin seviyelere dağılımı.
class BookLevel {
  const BookLevel(this.level, this.shares, this.words);

  /// Metindeki kelimelerin en az %95'ini kapsayan en düşük seviye.
  final int level;

  /// Seviye başına kelime payı (indeks 0 = A1); toplamı 1.
  final List<double> shares;

  /// Sayılan kelime sayısı.
  final int words;
}

final _word = RegExp(r"[A-Za-z]+(?:['’][A-Za-z]+)?");

/// Kitabın seviyesini metinden çıkarır. Özel adlar (büyük harfle başlayıp
/// listede olmayanlar) ve sözlükte olmayan OCR çöpleri sayılmaz; listede
/// olmayan ama sözlükte olan kelimeler C2 sayılır. %95: metni rahat
/// okumak için gereken yaygın kelime kapsama oranı.
BookLevel? bookLevelOf(Iterable<String> texts, Dictionary dict) {
  final counts = List.filled(6, 0);
  for (final text in texts) {
    _count(text, dict, counts);
  }
  return _result(counts);
}

/// [bookLevelOf] gibi, ama arayüz takılmasın diye birkaç sayfada bir ara
/// verir (uzun kitapta sözlük sorguları birikir).
Future<BookLevel?> bookLevelOfAsync(List<String> texts, Dictionary dict) async {
  final counts = List.filled(6, 0);
  for (var i = 0; i < texts.length; i++) {
    _count(texts[i], dict, counts);
    if (i % 8 == 7) await Future<void>.delayed(Duration.zero);
  }
  return _result(counts);
}

void _count(String text, Dictionary dict, List<int> counts) {
  {
    for (final m in _word.allMatches(text)) {
      final w = m.group(0)!;
      if (w.length < 2 && w.toLowerCase() != 'a' && w != 'I') continue;
      final level = dict.levelOf(w);
      if (level != null) {
        counts[level - 1]++;
        continue;
      }
      final capital = w[0] != w[0].toLowerCase();
      if (capital || !dict.isKnownWord(w)) continue;
      counts[5]++;
    }
  }
}

BookLevel? _result(List<int> counts) {
  final total = counts.fold(0, (a, b) => a + b);
  if (total < 50) return null;
  var sum = 0;
  var level = 6;
  for (var i = 0; i < 6; i++) {
    sum += counts[i];
    if (sum / total >= 0.95) {
      level = i + 1;
      break;
    }
  }
  return BookLevel(level, [for (final c in counts) c / total], total);
}

/// Seviye rozeti: "B1", metindeki işaretle aynı zemin renginde. Okuma
/// ekranında [page] ve [text] verilir: sayfadaki görünümün aynısı olur.
class CefrBadge extends StatelessWidget {
  const CefrBadge({
    super.key,
    required this.level,
    this.size = 12,
    this.page,
    this.text,
  });

  final int level;
  final double size;
  final Color? page;
  final Color? text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final background = page ?? scheme.surface;
    final foreground = text ?? scheme.onSurface;
    final dark =
        ThemeData.estimateBrightnessForColor(background) == Brightness.dark;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: size * 0.5, vertical: 1),
      decoration: BoxDecoration(
        color: Color.alphaBlend(cefrColor(level, dark: dark), background),
        borderRadius: BorderRadius.circular(size),
        border: Border.all(color: foreground.withValues(alpha: 0.35)),
      ),
      child: Text(
        cefrCode(level),
        style: TextStyle(
          color: foreground,
          fontSize: size,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
