import 'dart:ui';

import 'package:bookworm/core/ocr/page_text.dart';
import 'package:flutter_test/flutter_test.dart';

OcrLine line(String t, double top, {double left = 0.10, double right = 0.90}) =>
    OcrLine(t, Rect.fromLTRB(left, top, right, top + 0.02));

void main() {
  test('alttaki sayı sayfa numarası olur ve metinden çıkar', () {
    final r = analyzePage([
      line('It was a bright cold day', 0.2),
      line('42', 0.95, left: 0.48, right: 0.52),
    ]);
    expect(r.printedPageNo, 42);
    expect(r.text, 'It was a bright cold day');
  });

  test('üstteki sayı ve aynı satırdaki üst bilgi atılır', () {
    final r = analyzePage([
      line('1, ROBOT', 0.067, left: 0.43, right: 0.57),
      line('3', 0.067, left: 0.88, right: 0.90),
      line('1984', 0.5),
    ]);
    expect(r.printedPageNo, 3);
    expect(r.text, '1984');
  });

  test('kitap adıyla eşleşen üst satır atılır', () {
    final r = analyzePage(
      [line('I, ROBOT', 0.05, left: 0.4, right: 0.6), line('Body text', 0.3)],
      runningHeaders: ['I, Robot'],
    );
    expect(r.text, 'Body text');
  });

  test('girintiyle paragraflar ayrılır, satırlar birleşir', () {
    final text = buildParagraphs([
      line("'No, doctor. Out of you.'", 0.10, left: 0.135, right: 0.5),
      line(
        "'Well, I've been called a robot myself. Surely, they've told",
        0.13,
        left: 0.133,
      ),
      line("you I'm not human.'", 0.16, left: 0.10, right: 0.3),
      line(
        'She got up from her chair. She wasn\'t tall and she looked',
        0.19,
        left: 0.135,
      ),
      line('frail. It was a long exam-', 0.22),
      line('ination of the room.', 0.25, right: 0.4),
    ]);
    expect(text.split('\n\n'), [
      "'No, doctor. Out of you.'",
      "'Well, I've been called a robot myself. Surely, they've told you I'm not human.'",
      "She got up from her chair. She wasn't tall and she looked frail. It was a long examination of the room.",
    ]);
  });

  test('büyük boşluk yeni paragraf başlatır', () {
    final text = buildParagraphs([
      line('CHAPTER ONE', 0.10),
      line('It was a bright cold day', 0.20),
    ]);
    expect(text, 'CHAPTER ONE\n\nIt was a bright cold day');
  });

  test('eğik sayfada girinti komşu satırlara göre bulunur', () {
    // Sayfa eğik: sol kenar aşağı indikçe sola kayıyor, kutular üst üste biniyor.
    final text = buildParagraphs([
      line('Body line one of a paragraph that goes', 0.10, left: 0.165),
      line('on and ends here.', 0.125, left: 0.162, right: 0.5),
      line('Indented new paragraph starts here and', 0.15, left: 0.185),
      line('continues on this line which is long', 0.175, left: 0.155),
      line('and keeps on going to the edge of it', 0.20, left: 0.150),
      line('Another indented one at the bottom', 0.225, left: 0.170),
      line('that wraps.', 0.25, left: 0.142, right: 0.3),
    ]);
    expect(text.split('\n\n').length, 3);
  });

  test('eğik sayfada numaraya yakın ilk metin satırı atılmaz', () {
    final r = analyzePage(
      [
        line('ISAAC ASIMOV', 0.042, left: 0.38, right: 0.64),
        OcrLine('2', const Rect.fromLTRB(0.067, 0.061, 0.089, 0.078)),
        OcrLine(
          "She obtained her bachelor's degree at Columbia in 2003 and began",
          const Rect.fromLTRB(0.097, 0.074, 0.95, 0.114),
        ),
        OcrLine(
          'graduate work in cybernetics.',
          const Rect.fromLTRB(0.06, 0.108, 0.435, 0.149),
        ),
      ],
      runningHeaders: ['Isaac Asimov'],
    );
    expect(r.printedPageNo, 2);
    expect(r.text, startsWith('She obtained'));
  });
}
