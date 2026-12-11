import '../../core/db/database.dart';

/// Kitapların raflara dağılımı: her raf için soldan sağa kitap kimlikleri.
typedef ShelfLayout = List<List<int>>;

/// Rafları kurar. Yeri kayıtlı kitaplar kendi raf ve sırasında durur;
/// yeri olmayanlar (yeni eklenenler) sığdıkları ilk rafın sonuna, hiçbirine
/// sığmazlarsa son rafa eklenir. [spineWidth] kitabın raftaki eni,
/// [capacity] bir rafın kullanılabilir eni.
ShelfLayout arrangeShelves(
  List<Book> books, {
  required int shelfCount,
  required double capacity,
  required double Function(Book) spineWidth,
}) {
  var count = shelfCount < 1 ? 1 : shelfCount;
  for (final b in books) {
    if (b.shelf != null && b.shelf! + 1 > count) count = b.shelf! + 1;
  }
  final shelves = List.generate(count, (_) => <Book>[]);
  final placed = books.where((b) => b.shelf != null).toList()
    ..sort((a, b) {
      final s = a.shelf!.compareTo(b.shelf!);
      if (s != 0) return s;
      final o = (a.shelfOrder ?? 0).compareTo(b.shelfOrder ?? 0);
      return o != 0 ? o : a.id.compareTo(b.id);
    });
  for (final b in placed) {
    shelves[b.shelf!].add(b);
  }
  double used(List<Book> shelf) =>
      shelf.fold(0, (sum, b) => sum + spineWidth(b));
  final unplaced = books.where((b) => b.shelf == null).toList()
    ..sort((a, b) => a.id.compareTo(b.id));
  for (final b in unplaced) {
    final w = spineWidth(b);
    final target = shelves.firstWhere(
      (s) => used(s) + w <= capacity,
      orElse: () => shelves.last,
    );
    target.add(b);
  }
  return [
    for (final s in shelves) [for (final b in s) b.id],
  ];
}

/// [bookId]'yi [toShelf] rafının [toIndex] sırasına taşır (aynı rafta
/// sıra değiştirmek de olur). Yeni yerleşimi döndürür.
ShelfLayout moveBook(
  ShelfLayout layout,
  int bookId, {
  required int toShelf,
  required int toIndex,
}) {
  final next = [
    for (final s in layout) [...s],
  ];
  var index = toIndex;
  for (final s in next) {
    final at = s.indexOf(bookId);
    if (at < 0) continue;
    // Aynı rafta sağa taşırken kendi boşluğu kayar.
    if (identical(s, next[toShelf]) && at < index) index--;
    s.removeAt(at);
  }
  final target = next[toShelf];
  target.insert(index.clamp(0, target.length), bookId);
  return next;
}

/// [index] rafını çıkarır (yalnız boş raf çıkarılır; en az bir raf kalır).
ShelfLayout removeShelf(ShelfLayout layout, int index) {
  if (layout.length <= 1 || layout[index].isNotEmpty) return layout;
  return [...layout.take(index), ...layout.skip(index + 1)];
}

/// Geri almak için: [index] yerine boş raf ekler.
ShelfLayout insertShelf(ShelfLayout layout, int index) => [
  ...layout.take(index),
  <int>[],
  ...layout.skip(index),
];

enum ShelfSort { title, author, added }

/// Kitapları [sort] sırasıyla dizip rafları baştan doldurur; bir rafa
/// sığmayan kitap alt rafa geçer. En az [minShelves] raf olur.
ShelfLayout sortedLayout(
  List<Book> books,
  ShelfSort sort, {
  required double capacity,
  required double Function(Book) spineWidth,
  int minShelves = 1,
}) {
  int byTitle(Book a, Book b) =>
      a.title.toLowerCase().compareTo(b.title.toLowerCase());
  final sorted = [...books]
    ..sort(
      (a, b) => switch (sort) {
        ShelfSort.title => byTitle(a, b),
        ShelfSort.author => switch (a.author.toLowerCase().compareTo(
          b.author.toLowerCase(),
        )) {
          0 => byTitle(a, b),
          final c =>
            a.author.isEmpty != b.author.isEmpty
                ? (a.author.isEmpty ? 1 : -1)
                : c,
        },
        ShelfSort.added => a.id.compareTo(b.id),
      },
    );
  final shelves = <List<int>>[[]];
  var used = 0.0;
  for (final b in sorted) {
    final w = spineWidth(b);
    if (used + w > capacity && shelves.last.isNotEmpty) {
      shelves.add([]);
      used = 0;
    }
    shelves.last.add(b.id);
    used += w;
  }
  while (shelves.length < minShelves) {
    shelves.add([]);
  }
  return shelves;
}
