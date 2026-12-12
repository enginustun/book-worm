import 'dart:math' as math;

import 'package:bookworm/core/levels/cefr.dart';
import 'package:bookworm/core/settings/app_settings.dart';
import 'package:bookworm/features/reader/reader_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// OKLab'a çevirir: renkler arası uzaklık gözün gördüğü farka yakın.
List<double> _lab(Color c) {
  double lin(double v) =>
      v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  double root(double v) => math.pow(v, 1 / 3).toDouble();
  final r = lin(c.r), g = lin(c.g), b = lin(c.b);
  final l = root(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
  final m = root(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
  final s = root(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
  return [
    0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s,
    1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s,
    0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s,
  ];
}

double _distance(Color a, Color b) {
  final x = _lab(a), y = _lab(b);
  var sum = 0.0;
  for (var i = 0; i < 3; i++) {
    sum += (x[i] - y[i]) * (x[i] - y[i]);
  }
  return 100 * math.sqrt(sum);
}

double _contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

void main() {
  final pages = {
    for (final t in ReaderTheme.values)
      if (t != ReaderTheme.auto) t.name: ReaderColors.of(t),
    for (final s in ShelfTheme.values)
      'raf ${s.name}': ReaderColors.of(ReaderTheme.auto, s),
  };
  for (final MapEntry(key: name, value: page) in pages.entries) {
    test('seviye renkleri ayırt edilir, yazı okunur: $name', () {
      final fills = [
        for (var v = 1; v <= 6; v++)
          Color.alphaBlend(cefrColor(v, dark: page.isDark), page.background),
      ];
      for (var i = 0; i < 6; i++) {
        final code = cefrCode(i + 1);
        expect(
          _distance(fills[i], page.background),
          greaterThan(10),
          reason: '$code zeminden',
        );
        expect(
          _contrast(fills[i], page.text),
          greaterThanOrEqualTo(4.5),
          reason: '$code üstünde yazı',
        );
        for (var j = i + 1; j < 6; j++) {
          expect(
            _distance(fills[i], fills[j]),
            greaterThan(10),
            reason: '$code ile ${cefrCode(j + 1)}',
          );
        }
      }
    });
  }
}
