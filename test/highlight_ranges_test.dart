import 'package:bookworm/features/highlights/highlight_ranges.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  HighlightRef ref(int id, int pageId, String content, [int start = 0]) =>
      HighlightRef(id: id, pageId: pageId, content: content, start: start);

  test('sayfadaki vurgu bulunur', () {
    final text = pageString(['Bir iki üç.', 'Dört beş altı yedi.']);
    final r = findHighlightRanges(text, 1, null, [ref(5, 1, 'beş altı')]);
    expect(r, hasLength(1));
    expect(text.substring(r.single.start, r.single.end), 'beş altı');
  });

  test('aynı metin iki kez geçerse kayıtlı konuma yakın olan seçilir', () {
    const text = 'the cat and the cat';
    final r = findHighlightRanges(text, 1, null, [ref(1, 1, 'the cat', 12)]);
    expect(r.single.start, 12);
  });

  test('paragraflar arası vurgu bulunur', () {
    final text = pageString(['First paragraph ends.', 'Second starts here.']);
    final r = findHighlightRanges(text, 1, null, [
      ref(1, 1, 'ends.\n\nSecond'),
    ]);
    expect(r, hasLength(1));
  });

  test('sonraki sayfaya taşan vurgu iki sayfada parça parça görünür', () {
    const content = 'robots were never meant to obey';
    final page1 = pageString(['Long ago, robots were never']);
    final page2 = pageString(['meant to obey their makers.']);
    final r1 = findHighlightRanges(page1, 1, null, [ref(1, 1, content)]);
    expect(
      page1.substring(r1.single.start, r1.single.end),
      'robots were never',
    );
    final r2 = findHighlightRanges(page2, 2, 1, [ref(1, 1, content)]);
    expect(page2.substring(r2.single.start, r2.single.end), 'meant to obey');
  });

  test('başka sayfanın vurgusu bu sayfada aranmaz', () {
    final r = findHighlightRanges('same words here', 3, 2, [
      ref(1, 1, 'same words'),
    ]);
    expect(r, isEmpty);
  });
}
