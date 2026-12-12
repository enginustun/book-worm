import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/features/bookshelf/shelf_layout.dart';
import 'package:flutter_test/flutter_test.dart';

Book book(int id, {int? shelf, int? order, int? on}) => Book(
  id: id,
  title: 'B$id',
  author: '',
  language: 'en',
  scanStatus: ScanStatus.none,
  createdAt: DateTime(2026),
  shelf: shelf,
  shelfOrder: order,
  stackedOn: on,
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
    // 5 yeni rafa gider (raflar yana taşmaz).
    expect(layout, [
      [3, 4],
      [2, 1],
      [5],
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

  test('yığınlar stackedOn bağlarından kurulur, döngü dik durur', () {
    final books = [
      book(1),
      book(2, on: 1),
      book(3, on: 2),
      book(4, on: 9), // altındaki yok
      book(5, on: 6),
      book(6, on: 5), // döngü
      book(7, on: 7), // tek başına yatıyor
    ];
    final piles = pilesOf(books);
    expect(piles, {
      1: [2, 3],
      7: <int>[],
    });
    expect(stackedIds(piles), {2, 3});
  });

  test('yığından kitap alınınca üsttekiler düşer, alttaki alınınca üstteki yerine geçer', () {
    final layout = [
      [1, 4],
    ];
    final piles = {
      1: [2, 3],
    };
    // Ortadan: 3, 1'in üstüne düşer.
    var (l, p) = liftBook(layout, piles, 2);
    expect(l, [
      [1, 4],
    ]);
    expect(p, {
      1: [3],
    });
    // Alttan: 2 yerine geçer, 3 onun üstünde kalır.
    (l, p) = liftBook(layout, piles, 1);
    expect(l, [
      [2, 4],
    ]);
    expect(p, {
      2: [3],
    });
    // Yığında tek kalan kitap yatık durur.
    (l, p) = liftBook(layout, {
      1: [2],
    }, 2);
    expect(p, {1: <int>[]});
    // Yatan tek kitap kaldırılınca yığın biter.
    (l, p) = liftBook(layout, {1: []}, 1);
    expect(l, [
      [4],
    ]);
    expect(p, isEmpty);
  });

  test('kitap tabana yatırılır, yığında sırası değişir', () {
    var (l, p) = layBook(
      [
        [1, 2, 3],
        [],
      ],
      const {},
      1,
      toShelf: 1,
      toIndex: 0,
    );
    expect(l, [
      [2, 3],
      [1],
    ]);
    expect(p, {1: <int>[]});
    (l, p) = stackBook(l, p, 2, baseId: 1);
    (l, p) = stackBook(l, p, 3, baseId: 1, level: 1);
    expect(p, {
      1: [3, 2],
    });
    // Üstteki en alta: yığının tabanı değişir.
    (l, p) = stackBook(l, p, 2, baseId: 1, level: 0);
    expect(l, [
      <int>[],
      [2],
    ]);
    expect(p, {
      2: [1, 3],
    });
    // Alttaki en üste.
    (l, p) = stackBook(l, p, 2, baseId: 2, level: 2);
    expect(l[1], [1]);
    expect(p, {
      1: [3, 2],
    });
    // Kendi yerine bırakmak bir şey değiştirmez.
    (l, p) = stackBook(l, p, 3, baseId: 1, level: 1);
    expect(p, {
      1: [3, 2],
    });
  });

  test('yığındaki sıra kitabın altına en yakın sınırdan bulunur', () {
    expect(pileLevel([20, 30], -5), 0);
    expect(pileLevel([20, 30], 12), 1);
    expect(pileLevel([20, 30], 34), 1);
    expect(pileLevel([20, 30], 36), 2);
    expect(pileLevel([20, 30], 200), 2);
  });

  test('kitap yığına yatırılır ve yığından rafa dikilir', () {
    final layout = [
      [1, 4, 5],
    ];
    var (l, p) = stackBook(layout, const {}, 4, baseId: 1);
    expect(l, [
      [1, 5],
    ]);
    expect(p, {
      1: [4],
    });
    (l, p) = stackBook(l, p, 5, baseId: 1);
    expect(p, {
      1: [4, 5],
    });
    (l, p) = placeBook(l, p, 4, toShelf: 0, toIndex: 1);
    expect(l, [
      [1, 4],
    ]);
    expect(p, {
      1: [5],
    });
    // Dik kitabı sağa taşırken kendi boşluğu kayar.
    (l, p) = placeBook(
      [
        [1, 2, 3],
      ],
      const {},
      1,
      toShelf: 0,
      toIndex: 3,
    );
    expect(l, [
      [2, 3, 1],
    ]);
  });

  test('taşan raftaki kitaplar alt rafa geçer', () {
    final layout = arrangeShelves(
      [for (var i = 1; i <= 4; i++) book(i, shelf: 0, order: i)],
      shelfCount: 2,
      capacity: 100,
      spineWidth: (_) => 40,
    );
    expect(layout, [
      [1, 2],
      [3, 4],
    ]);
  });
}
