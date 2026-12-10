import 'dart:ui';

import 'package:bookworm/core/ocr/chapters.dart';
import 'package:bookworm/core/ocr/page_text.dart';
import 'package:flutter_test/flutter_test.dart';

OcrLine l(String t, double left, double top, double right, double bottom) =>
    OcrLine(t, Rect.fromLTRB(left, top, right, bottom));

void main() {
  test('bölüm açılış sayfasında ortalanmış başlık bulunur', () {
    // Telefonda taranan "1 Robbie" sayfasının satırları.
    final heading = detectChapterHeading([
      l('1', 0.485, 0.153, 0.501, 0.169),
      l('Robbie', 0.430, 0.192, 0.570, 0.218),
      l(
        "'Ninety-eight - ninety-nine - one hundred. Gloria withdrew",
        0.085,
        0.360,
        0.910,
        0.381,
      ),
      l(
        'her chubby little forearm from before her eyes and stood for a',
        0.083,
        0.385,
        0.910,
        0.406,
      ),
    ]);
    expect(heading, '1 Robbie');
  });

  test('sola dayalı başlık ya da üstten başlayan metin bölüm sayılmaz', () {
    expect(
      detectChapterHeading([
        l('The Three Laws of Robotics', 0.106, 0.224, 0.469, 0.247),
        l(
          'I - A robot may not injure a human being, or, through inaction,',
          0.050,
          0.279,
          0.948,
          0.304,
        ),
      ]),
      isNull,
    );
    expect(
      detectChapterHeading([
        l('ISAAC ASIMOV', 0.38, 0.04, 0.64, 0.06),
        l(
          'She obtained her bachelor\'s degree at Columbia in 2003 and began',
          0.097,
          0.074,
          0.95,
          0.114,
        ),
        l('graduate work in cybernetics.', 0.06, 0.108, 0.435, 0.149),
      ]),
      isNull,
    );
  });
}
