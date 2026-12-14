import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/features/bookshelf/shelf_search.dart';
import 'package:flutter_test/flutter_test.dart';

Book book(String title, [String author = '']) => Book(
  id: 1,
  title: title,
  author: author,
  language: 'tr',
  scanStatus: ScanStatus.none,
  createdAt: DateTime(2026),
);

void main() {
  final monti = book('UTANGAÇ AYI MONTİ', 'DUNCAN BEEDIE');

  test('Türkçe harfsiz ve küçük harfle yazılan ad bulunur', () {
    expect(shelfSearchMatches(monti, 'utangac ayi'), isTrue);
    expect(shelfSearchMatches(monti, 'monti'), isTrue);
    expect(shelfSearchMatches(monti, 'Utangaç Ayı'), isTrue);
  });

  test('yazar da aranır, sözcüklerin hepsi geçmeli', () {
    expect(shelfSearchMatches(monti, 'beedie'), isTrue);
    expect(shelfSearchMatches(monti, 'monti beedie'), isTrue);
    expect(shelfSearchMatches(monti, 'monti tolstoy'), isFalse);
  });

  test('boş arama her kitaba uyar', () {
    expect(shelfSearchMatches(monti, ''), isTrue);
    expect(shelfSearchMatches(monti, '   '), isTrue);
  });

  test('sadeleştirme', () {
    expect(foldForSearch('İMAM GAZALİ'), 'imam gazali');
    expect(foldForSearch('Üretken Müslüman'), 'uretken musluman');
    expect(foldForSearch('ŞĞÇÖ ı'), 'sgco i');
  });
}
