import '../../core/db/database.dart';

/// Kitapların raflara dağılımı: her raf için soldan sağa kitap kimlikleri.
typedef ShelfLayout = List<List<int>>;

/// Rafları kurar. Yeri kayıtlı kitaplar kendi raf ve sırasında durur;
/// yeri olmayanlar (yeni eklenenler) sığdıkları ilk rafın sonuna, hiçbirine
/// sığmazlarsa yeni rafa eklenir. Bir raf yana taşmaz. [spineWidth] kitabın raftaki eni,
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
  // Raflar yana taşmaz: sığmayan kitaplar alt rafın başına geçer (gerekirse
  // raf eklenir). Tek başına sığmayan kitap rafında kalır.
  for (var s = 0; s < shelves.length; s++) {
    while (shelves[s].length > 1 && used(shelves[s]) > capacity + 0.5) {
      if (s + 1 == shelves.length) shelves.add([]);
      shelves[s + 1].insert(0, shelves[s].removeLast());
    }
  }
  final unplaced = books.where((b) => b.shelf == null).toList()
    ..sort((a, b) => a.id.compareTo(b.id));
  for (final b in unplaced) {
    final w = spineWidth(b);
    var target = shelves.where((s) => used(s) + w <= capacity).firstOrNull;
    if (target == null) {
      // Hiçbirine sığmıyorsa: son raf boşsa oraya, değilse yeni raf.
      target = shelves.last.isEmpty ? shelves.last : <Book>[];
      if (!identical(target, shelves.last)) shelves.add(target);
    }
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

/// Yatık yığınlar: en alttaki kitap → üstündekiler (alttan üste). Rafta
/// yığın, en alttaki kitabın yerinde durur; yerleşimde yalnız o vardır.
/// Boş liste: kitap rafta tek başına yatıyor.
typedef ShelfPiles = Map<int, List<int>>;

/// Kitapların `stackedOn` bağlarından yığınları kurar. Altındaki kitap
/// yoksa (silinmiş) ya da bağ döngüye girerse kitap dik durur. Kendine
/// bağlı kitap rafta tek başına yatar.
ShelfPiles pilesOf(List<Book> books) {
  final ids = {for (final b in books) b.id};
  final above = <int, List<int>>{};
  for (final b in books) {
    final on = b.stackedOn;
    if (on != null && on != b.id && ids.contains(on)) {
      (above[on] ??= []).add(b.id);
    }
  }
  for (final l in above.values) {
    l.sort();
  }
  final piles = <int, List<int>>{};
  for (final b in books) {
    final on = b.stackedOn;
    if (on != null && ids.contains(on) && on != b.id) continue;
    final chain = <int>[];
    final seen = {b.id};
    final queue = [...?above[b.id]];
    while (queue.isNotEmpty) {
      final id = queue.removeAt(0);
      if (!seen.add(id)) continue;
      chain.add(id);
      queue.insertAll(0, above[id] ?? const []);
    }
    if (chain.isNotEmpty || on == b.id) piles[b.id] = chain;
  }
  return piles;
}

/// Yığınlarda üstte duran kitaplar (rafta kendi yeri olmayanlar).
Set<int> stackedIds(ShelfPiles piles) => {for (final l in piles.values) ...l};

/// Kitabı bulunduğu yerden kaldırır. Yığının altından alınırsa üstündeki
/// onun yerine geçer; ortasından alınırsa üsttekiler boşluğa düşer. Geriye
/// tek kitap kalsa da yatık durur.
(ShelfLayout, ShelfPiles) liftBook(
  ShelfLayout layout,
  ShelfPiles piles,
  int bookId,
) {
  final nextLayout = [
    for (final s in layout) [...s],
  ];
  final nextPiles = {
    for (final e in piles.entries) e.key: [...e.value],
  };
  final above = nextPiles.remove(bookId);
  for (final s in nextLayout) {
    final at = s.indexOf(bookId);
    if (at < 0) continue;
    if (above != null && above.isNotEmpty) {
      s[at] = above.first;
      nextPiles[above.first] = above.sublist(1);
    } else {
      s.removeAt(at);
    }
  }
  for (final up in nextPiles.values) {
    up.remove(bookId);
  }
  return (nextLayout, nextPiles);
}

/// Kitabı dik olarak [toShelf] rafının [toIndex] sırasına koyar.
(ShelfLayout, ShelfPiles) placeBook(
  ShelfLayout layout,
  ShelfPiles piles,
  int bookId, {
  required int toShelf,
  required int toIndex,
}) {
  // Sıra kaldırmadan önceki yerleşime göre: kitabın kendi yeri
  // boşalacaksa (yığınsız dik kitap) sağındakiler kayar.
  var index = toIndex;
  final at = layout[toShelf].indexOf(bookId);
  final lifted = liftBook(layout, piles, bookId);
  if (at >= 0 &&
      at < index &&
      lifted.$1[toShelf].length < layout[toShelf].length) {
    index--;
  }
  final target = lifted.$1[toShelf];
  target.insert(index.clamp(0, target.length), bookId);
  return lifted;
}

/// Kitabı [toShelf] rafının [toIndex] sırasına, tabana yatırır.
(ShelfLayout, ShelfPiles) layBook(
  ShelfLayout layout,
  ShelfPiles piles,
  int bookId, {
  required int toShelf,
  required int toIndex,
}) {
  final (l, p) = placeBook(
    layout,
    piles,
    bookId,
    toShelf: toShelf,
    toIndex: toIndex,
  );
  p[bookId] = [];
  return (l, p);
}

/// Kitabı [baseId] yığınına yatırır ([baseId] rafta yeri olan kitap).
/// [level]: alttan kaçıncı sıraya gireceği, kitabın kendisi sayılmadan (0 en
/// alt); verilmezse en üste. Kitap zaten bu yığındaysa sırası değişir.
(ShelfLayout, ShelfPiles) stackBook(
  ShelfLayout layout,
  ShelfPiles piles,
  int bookId, {
  required int baseId,
  int? level,
}) {
  final order = [baseId, ...?piles[baseId]]..remove(bookId);
  if (order.isEmpty) return (layout, piles);
  final (l, p) = liftBook(layout, piles, bookId);
  final oldBase = order.first;
  order.insert((level ?? order.length).clamp(0, order.length), bookId);
  p.remove(oldBase);
  p[order.first] = order.sublist(1);
  for (final s in l) {
    final at = s.indexOf(oldBase);
    if (at >= 0) s[at] = order.first;
  }
  return (l, p);
}

/// Yığında kitabın gireceği sıra: [thicknesses] (alttan üste, sürüklenen
/// kitap olmadan) sınırlarından kitabın altına ([bottom]) en yakını.
int pileLevel(List<double> thicknesses, double bottom) {
  var best = 0;
  var edge = 0.0;
  var distance = bottom.abs();
  for (var i = 0; i < thicknesses.length; i++) {
    edge += thicknesses[i];
    final d = (bottom - edge).abs();
    if (d < distance) {
      distance = d;
      best = i + 1;
    }
  }
  return best;
}
