import 'dart:ui';

import 'package:bookworm/core/ocr/page_numbering.dart';
import 'package:bookworm/core/ocr/page_text.dart';
import 'package:flutter_test/flutter_test.dart';

({int? number, bool manual}) p(int? n, {bool manual = false}) =>
    (number: n, manual: manual);

List<String> show(List<PageNo?> r) => [
  for (final n in r) n == null ? '-' : '${n.number}${n.inferred ? '?' : ''}',
];

void main() {
  test('numarasız sayfalar sıradan devam eder, ön sayfalar boş kalır', () {
    // İçindekiler, kurallar, giriş(1), 2, 3, numarasız, numarasız, 6, 7
    final r = inferPageNumbers([
      p(null),
      p(null),
      p(null),
      p(2),
      p(3),
      p(null),
      p(null),
      p(6),
      p(7),
    ]);
    expect(show(r), ['-', '-', '1?', '2', '3', '4?', '5?', '6', '7']);
  });

  test('yanlış okunmuş tek numara sırayı bozmaz', () {
    final r = inferPageNumbers([p(5), p(6), p(31), p(8), p(9)]);
    expect(show(r), ['5', '6', '7?', '8', '9']);
  });

  test('elle girilen numaradan sonrakiler devam eder', () {
    final r = inferPageNumbers([
      p(null),
      p(10, manual: true),
      p(null),
      p(null),
    ]);
    expect(show(r), ['9?', '10', '11?', '12?']);
  });

  test('köşedeki harfli eski stil rakamlar sayfa numarası olur', () {
    OcrLine at(String t, double left) =>
        OcrLine(t, Rect.fromLTRB(left, 0.06, left + 0.03, 0.08));
    expect(parsePageNumber(at('IO', 0.07)), 10);
    expect(parsePageNumber(at('II', 0.88)), 11);
    expect(parsePageNumber(at('3I', 0.5)), 31);
    expect(parsePageNumber(at('I', 0.48)), isNull);
    expect(parsePageNumber(at('Robbie', 0.07)), isNull);
  });
}
