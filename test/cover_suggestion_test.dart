import 'package:bookworm/features/add_book/cover_suggestion.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('en büyük yazı başlık, sonraki yazar', () {
    final s = suggestFromCover(const [
      CoverLine('I S AAC', Rect.fromLTWH(0.3, 0.10, 0.4, 0.04)),
      CoverLine('ASIMOV', Rect.fromLTWH(0.2, 0.15, 0.6, 0.09)),
      CoverLine('I, ROBOT', Rect.fromLTWH(0.25, 0.80, 0.5, 0.06)),
    ]);
    expect(s.title, 'ASIMOV');
    expect(s.author, 'I, ROBOT');
  });

  test('yan yana aynı boydaki satırlar başlıkta birleşir', () {
    final s = suggestFromCover(const [
      CoverLine('THE LORD', Rect.fromLTWH(0.1, 0.20, 0.8, 0.08)),
      CoverLine('OF THE RINGS', Rect.fromLTWH(0.1, 0.30, 0.8, 0.075)),
      CoverLine('J.R.R. Tolkien', Rect.fromLTWH(0.2, 0.85, 0.6, 0.04)),
    ]);
    expect(s.title, 'THE LORD OF THE RINGS');
    expect(s.author, 'J.R.R. Tolkien');
  });

  test('seyrek harfler birleşir', () {
    final s = suggestFromCover(const [
      CoverLine('I S A A C', Rect.fromLTWH(0.3, 0.1, 0.4, 0.05)),
    ]);
    expect(s.title, 'ISAAC');
  });
}
