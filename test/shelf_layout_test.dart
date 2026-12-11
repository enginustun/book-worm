import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/features/bookshelf/shelf_layout.dart';
import 'package:flutter_test/flutter_test.dart';

Book book(int id, {int? shelf, int? order}) => Book(
  id: id,
  title: 'B$id',
  author: '',
  language: 'en',
  scanStatus: ScanStatus.none,
  createdAt: DateTime(2026),
  shelf: shelf,
  shelfOrder: order,
);

void main() {
  test('yerleşik kitaplar yerinde, yenileri sığdığı ilk rafa', () {
    final layout = arrangeShelves(
      [
        book(1, shelf: 1, order: 1),
        book(2, shelf: 1, order: 0),
        book(3),
        book(4),
        book(5),
      ],
      shelfCount: 2,
      capacity: 100,
      spineWidth: (_) => 40,
    );
    // 0. raf boştu: 3 ve 4 sığar, 5 sığmaz; 1. raf dolu (80) olduğundan
    // 5 son rafa gider.
    expect(layout, [
      [3, 4],
      [2, 1, 5],
    ]);
  });

  test('kayıtlı raf sayıyı aşarsa raf eklenir', () {
    final layout = arrangeShelves(
      [book(1, shelf: 3, order: 0)],
      shelfCount: 2,
      capacity: 100,
      spineWidth: (_) => 10,
    );
    expect(layout.length, 4);
    expect(layout[3], [1]);
  });

  test('kitap taşıma: başka rafa ve aynı rafta sağa', () {
    const layout = [
      [1, 2, 3],
      [4],
    ];
    expect(moveBook(layout, 2, toShelf: 1, toIndex: 0), [
      [1, 3],
      [2, 4],
    ]);
    // 1'i 3'ün sonrasına (boşluk 3): kendi boşluğu kayar.
    expect(moveBook(layout, 1, toShelf: 0, toIndex: 3), [
      [2, 3, 1],
      [4],
    ]);
    expect(moveBook(layout, 3, toShelf: 0, toIndex: 0), [
      [3, 1, 2],
      [4],
    ]);
  });

  test('yalnız boş raf kaldırılır, geri alınır', () {
    const layout = [
      [1],
      <int>[],
      [2],
    ];
    final removed = removeShelf(layout, 1);
    expect(removed, [
      [1],
      [2],
    ]);
    expect(removeShelf(layout, 0), layout);
    expect(removeShelf(const [<int>[]], 0), const [<int>[]]);
    expect(insertShelf(removed, 1), layout);
  });

  test('sıralama rafları baştan doldurur', () {
    Book named(int id, String title, String author) => Book(
      id: id,
      title: title,
      author: author,
      language: 'en',
      scanStatus: ScanStatus.none,
      createdAt: DateTime(2026),
    );
    final books = [
      named(1, 'Neuromancer', 'William Gibson'),
      named(2, 'Dune', 'Frank Herbert'),
      named(3, 'Anathem', ''),
    ];
    expect(
      sortedLayout(
        books,
        ShelfSort.title,
        capacity: 100,
        spineWidth: (_) => 40,
        minShelves: 3,
      ),
      [
        [3, 2],
        [1],
        <int>[],
      ],
    );
    // Yazarı olmayan sona.
    expect(
      sortedLayout(
        books,
        ShelfSort.author,
        capacity: 1000,
        spineWidth: (_) => 40,
      ),
      [
        [2, 1, 3],
      ],
    );
  });
}
