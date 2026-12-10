import 'dart:ui';

import 'package:bookworm/core/ocr/page_text.dart';
import 'package:bookworm/core/ocr/toc_parser.dart';
import 'package:flutter_test/flutter_test.dart';

OcrLine l(String t, double left, double top, double right) =>
    OcrLine(t, Rect.fromLTRB(left, top, right, top + 0.025));

void main() {
  test('başlıklar sağdaki numaralarla eşleşir, başlık satırı atlanır', () {
    final toc = parseToc([
      l('Contents', 0.39, 0.16, 0.58),
      l('Introduction', 0.28, 0.33, 0.47),
      l('1 Robbie', 0.25, 0.38, 0.39),
      l('2 Runaround', 0.25, 0.41, 0.45),
      l('I', 0.72, 0.325, 0.74),
      l('5', 0.73, 0.377, 0.74),
      l('3I', 0.71, 0.405, 0.74),
    ]);
    expect(
      [for (final e in toc) '${e.title}:${e.page}'],
      ['Introduction:1', '1 Robbie:5', '2 Runaround:31'],
    );
  });

  test('aynı satırdaki numara ayrılır', () {
    final toc = parseToc([l('Chapter One ........ 12', 0.1, 0.2, 0.9)]);
    expect(toc.single.title, 'Chapter One');
    expect(toc.single.page, 12);
  });
}
