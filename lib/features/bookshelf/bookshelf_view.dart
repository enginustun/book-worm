import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../core/settings/app_settings.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/book_spine.dart';
import '../book3d/book3d.dart';
import 'shelf_book_preview.dart';
import 'shelf_layout.dart';
import 'shelf_physics.dart';
import 'shelf_theme.dart';
import '../../widgets/swipe_to_delete.dart';

const _plank = 16.0;
const _gap = 3.0;

/// Rafın yan tahtalarının eni; kitaplar bunların arasında durur.
const _board = 14.0;
const _sidePadding = _board;

/// Ekranda aynı anda görünen raf sayısı (yarım raf aşağıda olduğunu belli
/// eder; alttaki menü son rafın bir kısmını örter).
const _shelvesOnScreen = 2.1;

/// Kitabın raftaki boyu: kitaplar birbirinden biraz farklı boyda durur.
double shelfBookHeight(Book b, double maxHeight) =>
    maxHeight * (0.86 + ((b.id * 37) % 10) / 100);

/// Sırtın en/boy oranı: sırt fotoğrafından, yoksa sayfa sayısından. 3B
/// kitapla aynı sınırlar.
double spineAspect(WidgetRef ref, Book b) =>
    (ref.watch(imageAspectProvider(b.spinePath)).value ??
            spineWidthRatio(b.totalPages))
        .clamp(0.03, 0.35);

/// Son çizimdeki raf ölçüleri (sıralama kitapları raflara bunlarla dağıtır).
({double capacity, double bookMax})? lastShelfMetrics;

/// Bütün kitapları [sort] sırasıyla raflara yeniden dizer: raflar sırayla
/// dolar, gerekirse raf eklenir. Önceki yerleşimi döndürür (geri almak için).
Future<(ShelfLayout, ShelfPiles, Map<int, double>, int)> sortBookshelf(
  WidgetRef ref,
  List<Book> books,
  ShelfSort sort,
) async {
  final metrics = lastShelfMetrics ?? (capacity: 360.0, bookMax: 200.0);
  final settings = ref.read(settingsProvider);
  double width(Book b) =>
      shelfBookHeight(b, metrics.bookMax) *
          (ref.read(imageAspectProvider(b.spinePath)).value ??
                  spineWidthRatio(b.totalPages))
              .clamp(0.03, 0.35) +
      _gap;
  // Sıralama yığınları dağıtır; geri alınınca yığınlar da geri gelir.
  final piles = pilesOf(books);
  final stacked = stackedIds(piles);
  final before = arrangeShelves(
    [
      for (final b in books)
        if (!stacked.contains(b.id)) b,
    ],
    shelfCount: settings.shelfCount,
    capacity: metrics.capacity,
    spineWidth: width,
  );
  final next = sortedLayout(
    books,
    sort,
    capacity: metrics.capacity,
    spineWidth: width,
    minShelves: settings.shelfCount,
  );
  await ref.read(databaseProvider).saveShelfLayout(next);
  await ref.read(settingsProvider.notifier).setShelfCount(next.length);
  final positions = {
    for (final b in books)
      if (b.shelfX != null) b.id: b.shelfX!,
  };
  return (before, piles, positions, settings.shelfCount);
}

/// Gerçek kitaplık görünümü: kitaplar sırtları dışarıda, ahşap raflarda.
/// Basılı tutup sürükleyerek başka rafa ya da sıraya taşınır.
class BookshelfView extends ConsumerStatefulWidget {
  const BookshelfView({super.key, required this.books});

  final List<Book> books;

  @override
  ConsumerState<BookshelfView> createState() => _BookshelfViewState();
}

class _BookshelfViewState extends ConsumerState<BookshelfView> {
  /// Sürüklenen kitabın düşeceği yer: raf, sıra ve yığına mı yatacağı.
  _Hover? _hover;

  /// Öne getirilmiş kitap: rafta yeri boş görünür.
  int? _openId;

  /// Önizlemedeki kitabın yeri boş sayılır (komşuları boşluğa devrilir);
  /// kitap geri uçmaya başlayınca null olur, komşular kalkar.
  int? _gapId;

  /// Kitapların en yüksek boyu; rafın yüksekliğinden çıkar.
  double _bookMax = 200;

  /// Kitapların durduğu yükseklik (raf tahtasının üstü).
  double _slotHeight = 280;

  double _height(Book b) => shelfBookHeight(b, _bookMax);

  /// Sırtın oranı korunur: en = boy × oran. Yatık kitapta bu kalınlıktır.
  double _spineWidth(Book b) => _height(b) * spineAspect(ref, b);

  /// Yığının raftaki eni: en uzun kitabın boyu.
  double _slotWidth(List<Book> slot) => slot.length == 1
      ? _spineWidth(slot.first)
      : slot.map(_height).reduce(math.max);

  double _pileHeight(List<Book> slot) =>
      slot.fold(0.0, (sum, b) => sum + _spineWidth(b));

  /// Raf kaldırılınca artar: kaydırılan rafın anahtarı başka rafa geçmesin.
  int _generation = 0;

  ShelfPiles _piles = const {};

  /// Son çizimde kesinleşen yerler (en alttaki kitap → raftaki x).
  final _settled = <int, double>{};

  /// Kitapların bilinen yatma yönleri (kayıtlıdan daha yeni olabilir).
  final _sides = <int, int>{};

  /// Kitapların son (kalıcı) duruş açıları.
  final _angles = <int, double>{};

  /// Yeni bırakılan kitaplar: yeni yerinde çizilince yönü baştan seçilir.
  /// Kitap → (raf, x).
  final _fresh = <int, (int, double)>{};

  /// Bırakılan kitabın düşeceği yan.
  final _random = math.Random();

  /// Kaydedilecek yön değişiklikleri (çizimden sonra yazılır).
  final _leanWrites = <int, int>{};

  Future<void> _saveShelves(ShelfLayout layout) async {
    await ref
        .read(databaseProvider)
        .saveShelfLayout(layout, _piles, Map.of(_settled));
    await ref.read(settingsProvider.notifier).setShelfCount(layout.length);
  }

  Future<void> _removeShelf(ShelfLayout layout, int index) async {
    setState(() => _generation++);
    final next = removeShelf(layout, index);
    await _saveShelves(next);
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.shelfRemoved),
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () => _saveShelves(insertShelf(next, index)),
          ),
        ),
      );
  }

  /// Boş rafa basılı tutunca: kaldırma seçeneği.
  Future<void> _confirmRemove(ShelfLayout layout, int index) async {
    final l10n = AppLocalizations.of(context);
    final remove = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) => SafeArea(
        child: ListTile(
          key: const ValueKey('remove_shelf'),
          leading: const Icon(Icons.delete_outline),
          title: Text(l10n.removeShelf),
          onTap: () => Navigator.pop(context, true),
        ),
      ),
    );
    if (remove == true && mounted) await _removeShelf(layout, index);
  }

  Future<void> _open(Book b, Rect from, double angle) async {
    setState(() {
      _openId = b.id;
      _gapId = b.id;
    });
    await showShelfBook(
      context,
      b,
      from,
      angle: angle,
      // Kitap geri dönmeye başlayınca komşular kalkıp yerini açar.
      onReturn: () {
        if (mounted) setState(() => _gapId = null);
      },
    );
    if (mounted) {
      setState(() {
        _openId = null;
        _gapId = null;
      });
    }
  }

  ShelfLayout _layout(double capacity) {
    final stacked = stackedIds(_piles);
    final byId = {for (final b in widget.books) b.id: b};
    return arrangeShelves(
      [
        for (final b in widget.books)
          if (!stacked.contains(b.id)) b,
      ],
      shelfCount: ref.watch(settingsProvider.select((s) => s.shelfCount)),
      capacity: capacity,
      spineWidth: (b) =>
          _slotWidth([
            b,
            for (final id in _piles[b.id] ?? const <int>[]) ?byId[id],
          ]) +
          _gap,
    );
  }

  Future<void> _drop(
    ShelfLayout layout,
    int bookId,
    _Hover at,
    Offset global,
  ) async {
    setState(() => _hover = null);
    // Sığmayan yere bırakılmaz.
    if (at.blocked) return;
    final (l, p) = at.stackOn != null
        ? stackBook(layout, _piles, bookId, baseId: at.stackOn!)
        : placeBook(
            layout,
            _piles,
            bookId,
            toShelf: at.shelf,
            toIndex: at.index,
          );
    // Yerler: herkes durduğu yerde kalır; bırakılan kitap (ya da yığın)
    // bırakıldığı yerde. Yığının altından alınan kitabın yerine üstündeki
    // geçer.
    final positions = Map.of(_settled);
    for (final e in _piles.entries) {
      final promoted = e.value.isEmpty ? null : e.value.first;
      if (promoted != null &&
          l.any((s) => s.contains(promoted)) &&
          !l.any((s) => s.contains(e.key))) {
        positions[promoted] = _settled[e.key] ?? 0;
      }
    }
    positions[at.stackOn ?? bookId] = at.x;
    if (at.stackOn == null) {
      _Posed.pending[bookId] = global;
      _fresh[bookId] = (at.shelf, at.x);
    }
    await ref.read(databaseProvider).saveShelfLayout(l, p, positions);
  }

  ShelfItem _item(List<Book> slot) => slot.length == 1
      ? ShelfItem(
          id: slot.first.id,
          width: _spineWidth(slot.first),
          height: _height(slot.first),
          x: slot.first.shelfX,
        )
      : ShelfItem(
          id: slot.first.id,
          width: _slotWidth(slot),
          height: _pileHeight(slot),
          pile: true,
          x: slot.first.shelfX,
        );

  /// Kitapların raftaki yeri ve duruşu: bırakıldıkları yerde dururlar,
  /// yanlarında boşluk varsa en yakın dayanağa yaslanırlar (shelf_physics).
  _ShelfGeometry _geometry(int shelf, List<List<Book>> slots, double capacity) {
    final items = [for (final s in slots) _item(s)];
    final xs = settlePositions(items, capacity);
    // Yeni bırakılan kitap yeni yerine gelince yönünü baştan seçer.
    bool isFresh(int i) {
      final f = _fresh[items[i].id];
      return f != null && f.$1 == shelf && (f.$2 - xs[i]).abs() < 1;
    }

    final sides = <int, int>{};
    for (var i = 0; i < items.length; i++) {
      if (slots[i].length != 1 || isFresh(i)) continue;
      final known = _sides[items[i].id] ?? slots[i].first.shelfLean;
      if (known != null) sides[items[i].id] = known;
    }
    // Önizlemeye alınan dik kitabın yeri boş sayılır: komşuları boşluğa
    // devrilir. Bu geçici duruş kaydedilmez; kitap dönünce eskisine kalkar.
    final gap = slots.indexWhere((s) => s.length == 1 && s.first.id == _gapId);
    if (gap >= 0) {
      final rest = [...items]..removeAt(gap);
      final restXs = [...xs]..removeAt(gap);
      final restPosesList = restPoses(rest, restXs, capacity, sides: sides);
      final id = items[gap].id;
      final poses = [...restPosesList]
        ..insert(gap, ItemPose(xs[gap], _angles[id] ?? 0, _sides[id] ?? 0));
      for (var i = 0; i < items.length; i++) {
        _settled[items[i].id] = xs[i];
      }
      return _ShelfGeometry(items, poses);
    }
    final poses = restPoses(items, xs, capacity, sides: sides, random: _random);
    for (var i = 0; i < items.length; i++) {
      _angles[items[i].id] = poses[i].angle;
      _settled[items[i].id] = xs[i];
      if (slots[i].length != 1) continue;
      final id = items[i].id;
      if (isFresh(i)) _fresh.remove(id);
      _sides[id] = poses[i].side;
      if (slots[i].first.shelfLean != poses[i].side) {
        _leanWrites[id] = poses[i].side;
      }
    }
    if (_leanWrites.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_leanWrites.isEmpty || !mounted) return;
        final writes = Map<int, int?>.of(_leanWrites);
        _leanWrites.clear();
        ref.read(databaseProvider).saveShelfLeans(writes);
      });
    }
    return _ShelfGeometry(items, poses);
  }

  /// Sürüklenen kitabın bırakılacağı yer. Rafın üst yarısında bir kitabın
  /// ya da yığının üstündeyken (yükseklik sığıyorsa) onun üstüne yatar; alt
  /// yarısında bırakıldığı yerde dikilir (yakındaki boşluğa). Sığacak yer
  /// yoksa bırakılamaz.
  _Hover _hoverAt(
    double capacity,
    int shelf,
    List<List<Book>> slots,
    _ShelfGeometry geometry,
    int dragged,
    Offset at,
  ) {
    Book? book;
    for (final b in widget.books) {
      if (b.id == dragged) book = b;
    }
    if (book == null) return _Hover(shelf, slots.length, blocked: true);
    final items = geometry.items;
    final poses = geometry.poses;
    // Raftaki kendi yeri (yalnız tek başına dik duruyorsa boşalır).
    final own = slots.indexWhere((s) => s.length == 1 && s.first.id == dragged);
    final skip = own >= 0 ? dragged : null;
    final x = at.dx - _sidePadding;

    if (at.dy < _slotHeight * 0.5) {
      for (var i = 0; i < slots.length; i++) {
        final (a, b) = footprint(items[i], poses[i]);
        if (x < a - _gap || x > b + _gap) continue;
        final slot = slots[i];
        if (slot.first.id == dragged) break;
        final rest = [...slot.where((b) => b.id != dragged)];
        final below = _pileHeight(rest);
        if (below + _spineWidth(book) > _slotHeight - 10) break;
        // Yığın en uzun kitap boyunca yer kaplar: sığdığı en yakın yere.
        final length = [...rest, book].map(_height).reduce(math.max);
        final others = [
          for (var k = 0; k < items.length; k++)
            if (k != i && items[k].id != skip) (items[k], poses[k]),
        ];
        final spot = freeSpot(
          [for (final o in others) o.$1],
          [for (final o in others) o.$2],
          capacity,
          length,
          poses[i].x,
        );
        return _Hover(
          shelf,
          i,
          stackOn: slot.first.id,
          x: spot?.$1 ?? poses[i].x,
          ghost: Size(length, below + _spineWidth(book)),
          blocked: spot == null,
        );
      }
    }
    final width = _spineWidth(book);
    final spot = freeSpot(
      items,
      poses,
      capacity,
      width,
      x - width / 2,
      skip: skip,
    );
    if (spot == null) {
      return _Hover(
        shelf,
        slots.length,
        x: (x - width / 2).clamp(0, capacity - width).toDouble(),
        ghost: Size(width, _height(book)),
        blocked: true,
      );
    }
    // Sıra: kendi yeri sayılmadan bulundu; placeBook kaldırmadan önceki
    // sırayı bekler.
    var index = spot.$2;
    if (own >= 0 && poses[own].x < spot.$1) index++;
    return _Hover(shelf, index, x: spot.$1, ghost: Size(width, _height(book)));
  }

  @override
  Widget build(BuildContext context) {
    final byId = {for (final b in widget.books) b.id: b};
    _piles = pilesOf(widget.books);
    return LayoutBuilder(
      builder: (context, box) {
        final capacity = box.maxWidth - 2 * _sidePadding;
        final shelfHeight = box.maxHeight.isFinite
            ? box.maxHeight / _shelvesOnScreen
            : 300.0;
        _bookMax = shelfHeight - _plank - 18;
        _slotHeight = shelfHeight - _plank;
        lastShelfMetrics = (capacity: capacity, bookMax: _bookMax);
        final layout = _layout(capacity);
        final style = shelfStyle(
          ref.watch(settingsProvider.select((s) => s.shelfTheme)),
        );
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: style.wall,
            ),
          ),
          child: ListView.builder(
            key: const ValueKey('bookshelf'),
            padding: EdgeInsets.only(
              top: 8,
              bottom: 24 + MediaQuery.paddingOf(context).bottom,
            ),
            itemCount: layout.length,
            itemBuilder: (context, s) {
              final slots = [
                for (final id in layout[s])
                  if (byId[id] != null)
                    [
                      byId[id]!,
                      for (final up in _piles[id] ?? const <int>[]) ?byId[up],
                    ],
              ];
              final geometry = _geometry(s, slots, capacity);
              final removable = slots.isEmpty && layout.length > 1;
              final hover = _hover?.shelf == s ? _hover : null;
              final view = _Shelf(
                key: ValueKey('shelf_$s'),
                shelfIndex: s,
                slots: slots,
                geometry: geometry,
                style: style,
                onRemove: removable ? () => _confirmRemove(layout, s) : null,
                height: shelfHeight,
                bookHeight: _height,
                spineWidth: _spineWidth,
                hiddenId: _openId,
                onOpen: _open,
                hover: hover,
                onHover: (id, at) {
                  final h = _hoverAt(capacity, s, slots, geometry, id, at);
                  if (_hover != h) setState(() => _hover = h);
                },
                onLeave: () {
                  if (_hover?.shelf == s) setState(() => _hover = null);
                },
                onDrop: (id, at, global) => _drop(
                  layout,
                  id,
                  _hoverAt(capacity, s, slots, geometry, id, at),
                  global,
                ),
              );
              if (!removable) return view;
              // Boş raf: sola kaydırınca sil düğmesi belirir.
              return SwipeToDelete(
                key: ValueKey('shelf_swipe_${s}_$_generation'),
                buttonKey: ValueKey('delete_shelf_$s'),
                onDelete: () => _removeShelf(layout, s),
                child: view,
              );
            },
          ),
        );
      },
    );
  }
}

/// Sürüklenen kitabın bırakılacağı yer.
class _Hover {
  const _Hover(
    this.shelf,
    this.index, {
    this.stackOn,
    this.x = 0,
    this.ghost,
    this.blocked = false,
  });

  final int shelf;

  /// Rafta kaçıncı yere girer (kaldırmadan önceki sıraya göre).
  final int index;

  /// Üstüne yatırılacak yığının (ya da dik kitabın) en alttaki kitabı.
  final int? stackOn;

  /// Bırakılınca kitabın (yığının) raftaki yeri.
  final double x;

  /// Kaplayacağı yer: dik kitapta kitabın kendisi, yığında bütün yığın.
  final Size? ghost;

  /// Sığmıyor: bırakılamaz.
  final bool blocked;

  @override
  bool operator ==(Object other) =>
      other is _Hover &&
      other.shelf == shelf &&
      other.index == index &&
      other.stackOn == stackOn &&
      other.x == x &&
      other.blocked == blocked;

  @override
  int get hashCode => Object.hash(shelf, index, stackOn, x, blocked);
}

/// Bir rafın yerleri ve duruşları.
class _ShelfGeometry {
  const _ShelfGeometry(this.items, this.poses);

  final List<ShelfItem> items;
  final List<ItemPose> poses;
}

class _Shelf extends StatelessWidget {
  const _Shelf({
    super.key,
    required this.shelfIndex,
    required this.slots,
    required this.geometry,
    required this.style,
    this.onRemove,
    required this.height,
    required this.bookHeight,
    required this.spineWidth,
    required this.hiddenId,
    required this.onOpen,
    required this.hover,
    required this.onHover,
    required this.onLeave,
    required this.onDrop,
  });

  final int shelfIndex;

  /// Raftaki yerler: tek kitap dik durur, birden çoksa yatık yığın (alttan
  /// üste).
  final List<List<Book>> slots;
  final _ShelfGeometry geometry;
  final ShelfStyle style;

  /// Boş ve kaldırılabilir rafta: basılı tutunca çağrılır.
  final VoidCallback? onRemove;
  final double height;
  final double Function(Book) bookHeight;
  final double Function(Book) spineWidth;
  final int? hiddenId;
  final void Function(Book, Rect, double) onOpen;
  final _Hover? hover;
  final void Function(int bookId, Offset at) onHover;
  final VoidCallback onLeave;
  final void Function(int bookId, Offset at, Offset global) onDrop;

  @override
  Widget build(BuildContext context) {
    // Sığmayan yer kırmızı gösterilir.
    final markColor = hover?.blocked ?? false
        ? Colors.red.shade300
        : Colors.amber.shade300;
    final slotHeight = height - _plank;
    Offset local(BuildContext context, Offset global) {
      final box = context.findRenderObject() as RenderBox?;
      return box?.globalToLocal(global) ?? Offset.zero;
    }

    final ghost = hover?.ghost;

    return SizedBox(
      height: height,
      child: DragTarget<int>(
        onMove: (d) => onHover(d.data, local(context, d.offset)),
        onLeave: (_) => onLeave(),
        onAcceptWithDetails: (d) =>
            onDrop(d.data, local(context, d.offset), d.offset),
        builder: (context, _, _) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onLongPress: onRemove,
          child: Stack(
            children: [
              // Üstteki rafın arka duvara düşen gölgesi.
              Positioned.fill(
                bottom: _plank,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.28 * style.shade),
                        Colors.transparent,
                      ],
                      stops: const [0, 0.25],
                    ),
                  ),
                ),
              ),
              // Kitapların dibinde, rafla birleştiği yerde koyuluk.
              Positioned(
                left: 0,
                right: 0,
                bottom: _plank,
                height: 18,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.3 * style.shade),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              // Kitaplar raftaki yerlerinde; raf yana kaymaz, kitaplar yan
              // tahtaların arasında durur.
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                bottom: _plank,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (var i = 0; i < slots.length; i++)
                      Positioned(
                        key: ValueKey('slot_${slots[i].first.id}'),
                        left: _sidePadding + geometry.poses[i].x,
                        bottom: 0,
                        child: slots[i].length == 1
                            ? _ShelfBook(
                                book: slots[i].first,
                                width: spineWidth(slots[i].first),
                                height: bookHeight(slots[i].first),
                                slotHeight: slotHeight,
                                angle: geometry.poses[i].angle,
                                hidden: slots[i].first.id == hiddenId,
                                onOpen: onOpen,
                              )
                            : _Pile(
                                shelfIndex: shelfIndex,
                                books: slots[i],
                                width: geometry.items[i].width,
                                pad: 0,
                                slotHeight: slotHeight,
                                bookHeight: bookHeight,
                                spineWidth: spineWidth,
                                hiddenId: hiddenId,
                                onOpen: onOpen,
                              ),
                      ),
                  ],
                ),
              ),
              // Yatırılacak kitapla yığının kaplayacağı yer.
              if (ghost != null)
                Positioned(
                  left: _sidePadding + hover!.x,
                  bottom: _plank,
                  width: ghost.width,
                  height: ghost.height,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: markColor.withValues(alpha: 0.25),
                        border: Border.all(color: markColor, width: 2),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: _plank,
                child: ShelfPlank(style: style),
              ),
              // Dolabın yan tahtaları ve ilk rafın üstündeki tavan.
              for (final left in [true, false])
                Positioned(
                  left: left ? 0 : null,
                  right: left ? null : 0,
                  top: 0,
                  bottom: 0,
                  width: _board,
                  child: RotatedBox(
                    quarterTurns: 1,
                    child: ShelfPlank(style: style),
                  ),
                ),
              if (shelfIndex == 0)
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: _plank,
                  child: ShelfPlank(style: style),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Yatık kitap yığını: kitaplar sırtları dışarıda üst üste durur, her
/// biri biraz farklı yerde. Aradan kitap alınınca üsttekiler yavaşça
/// boşluğa düşer ([_Falling]).
class _Pile extends StatelessWidget {
  const _Pile({
    required this.shelfIndex,
    required this.books,
    required this.width,
    required this.pad,
    required this.slotHeight,
    required this.bookHeight,
    required this.spineWidth,
    required this.hiddenId,
    required this.onOpen,
  });

  final int shelfIndex;
  final List<Book> books;
  final double width;
  final double pad;
  final double slotHeight;
  final double Function(Book) bookHeight;
  final double Function(Book) spineWidth;
  final int? hiddenId;
  final void Function(Book, Rect, double) onOpen;

  @override
  Widget build(BuildContext context) {
    // Önizleme için yığından çıkan kitap görünmez; üstündekiler onun
    // boşluğuna düşer, kitap geri gelince yine kalkar.
    var bottom = 0.0;
    final children = <Widget>[];
    for (final b in books) {
      final hidden = b.id == hiddenId;
      final length = bookHeight(b);
      final thick = spineWidth(b);
      final room = math.max(0.0, width - length);
      children.add(
        _Falling(
          key: ValueKey('pile_book_${b.id}'),
          bookId: b.id,
          shelf: shelfIndex,
          bottom: bottom,
          left: pad + room * (((b.id * 13) % 5) / 4),
          // Görünmeyen kitap yerinde kalır, düşmez.
          still: hidden,
          child: Opacity(
            opacity: b.id == hiddenId ? 0 : 1,
            child: _ShelfBook(
              book: b,
              width: thick,
              height: length,
              slotHeight: thick,
              angle: 0,
              lying: true,
              onOpen: onOpen,
            ),
          ),
        ),
      );
      if (!hidden) bottom += thick;
    }
    return SizedBox(
      width: pad + width + _gap,
      height: slotHeight,
      child: Stack(clipBehavior: Clip.none, children: children),
    );
  }
}

/// Yığındaki kitabın yeri. Altındaki kitap alınınca (kitap aşağı inince)
/// yerine yavaşça düşer ve hafifçe sekip oturur.
class _Falling extends StatefulWidget {
  const _Falling({
    super.key,
    required this.bookId,
    required this.shelf,
    required this.bottom,
    required this.left,
    this.still = false,
    required this.child,
  });

  final bool still;
  final int bookId;
  final int shelf;
  final double bottom;
  final double left;
  final Widget child;

  /// Kitabın son çizildiği raf ve yükseklik: yığının tabanı değişince
  /// widget yeniden kurulur, düşüş buradan başlar.
  static final _last = <int, (int, double)>{};

  @override
  State<_Falling> createState() => _FallingState();
}

class _FallingState extends State<_Falling>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
  );
  double _from = 0;

  @override
  void initState() {
    super.initState();
    final last = _Falling._last[widget.bookId];
    if (last != null && last.$1 == widget.shelf) _fall(last.$2);
  }

  @override
  void didUpdateWidget(_Falling old) {
    super.didUpdateWidget(old);
    if (old.bottom != widget.bottom) _fall(_current(old.bottom));
  }

  double _current(double oldBottom) => _controller.isAnimating
      ? _from + (oldBottom - _from) * _controller.value
      : oldBottom;

  void _fall(double from) {
    if (widget.still || (from - widget.bottom).abs() < 0.5) return;
    _from = from;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _Falling._last[widget.bookId] = (widget.shelf, widget.bottom);
    // Positioned yığının doğrudan çocuğu olmalı: düşüş kaydırmayla.
    return Positioned(
      left: widget.left,
      bottom: widget.bottom,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          // Düşerken sekerek oturur; kalkarken (kitap geri gelince) yumuşak.
          final curve = _from > widget.bottom
              ? Curves.bounceOut
              : Curves.easeOutCubic;
          final t = _controller.isAnimating
              ? curve.transform(_controller.value)
              : 1.0;
          final lift = (_from - widget.bottom) * (1 - t);
          return Transform.translate(offset: Offset(0, -lift), child: child);
        },
        child: widget.child,
      ),
    );
  }
}

class _ShelfBook extends StatelessWidget {
  const _ShelfBook({
    required this.book,
    required this.width,
    required this.height,
    required this.slotHeight,
    required this.angle,
    this.lying = false,
    this.hidden = false,
    required this.onOpen,
  });

  final Book book;

  /// Sırtın eni (yatık kitapta kalınlığı) ve boyu.
  final double width;
  final double height;

  /// Dokunma alanı: kitabın üstündeki boşluk ve sağdaki aralık da kitaba
  /// aittir, ince sırtlara da kolay dokunulsun.
  final double slotHeight;

  /// Yatıklık (artı sola, eksi sağa, ±π/2 yan yatmış); kitap o yandaki alt
  /// köşesi üstünde döner.
  final double angle;

  /// Yığında yan yatmış: sırt yazısı soldan sağa okunur.
  final bool lying;

  /// Önizlemede (raftan çıkmış): görünmez.
  final bool hidden;
  final void Function(Book, Rect, double) onOpen;

  @override
  Widget build(BuildContext context) {
    // Dik kitapta dokunma alanı üstündeki boşluğu da kapsar (ince sırtlara
    // kolay dokunulsun). Eğik kitapta alan kitapla birlikte döner; üstü de
    // dönerse komşularının üstüne taşar, uzun basış yanlış kitaba gider.
    // Bu yüzden eğik kitapta alan yalnız kitabın kendisi.
    final areaHeight = angle.abs() > 0.03
        ? math.min(slotHeight, height + 6)
        : slotHeight;
    Widget spine({double elevation = 2}) => SizedBox(
      width: width,
      height: height,
      child: Material(
        elevation: elevation,
        shadowColor: Colors.black,
        borderRadius: BorderRadius.circular(2),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            BookSpine(book: book),
            // Sırtın yuvarlaklığı: kenarlara doğru gölge, ortada parlama.
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0x55000000),
                      Color(0x00000000),
                      Color(0x14FFFFFF),
                      Color(0x00000000),
                      Color(0x66000000),
                    ],
                    stops: [0, 0.18, 0.45, 0.75, 1],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    // Dik kitabın dokunma alanı: üstündeki boşluk da.
    Widget area(Widget child) => lying
        ? RotatedBox(quarterTurns: 3, child: child)
        : SizedBox(
            width: width + _gap,
            height: areaHeight,
            child: Align(alignment: Alignment.bottomLeft, child: child),
          );
    final draggable = LongPressDraggable<int>(
      data: book.id,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: Transform.translate(
        offset: Offset(-width / 2, -height / 2),
        child: Transform.rotate(
          angle: -_Posed.dragAngle,
          child: spine(elevation: 12),
        ),
      ),
      childWhenDragging: area(
        Opacity(opacity: 0.25, child: spine(elevation: 0)),
      ),
      child: GestureDetector(
        key: ValueKey('shelf_book_${book.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: () {
          // Kitabın ekrandaki yeri: yığında yatan kitapta kapladığı alan;
          // raftakinde döndürülmemiş boyu, ortası ve ekrandaki açısı.
          final box = context.findRenderObject()! as RenderBox;
          if (lying) {
            onOpen(
              book,
              MatrixUtils.transformRect(
                box.getTransformTo(null),
                Offset.zero & box.size,
              ),
              -math.pi / 2,
            );
            return;
          }
          final center = box.localToGlobal(
            Offset(width / 2, box.size.height - height / 2),
          );
          onOpen(
            book,
            Rect.fromCenter(center: center, width: width, height: height),
            -angle,
          );
        },
        child: area(spine()),
      ),
    );
    if (lying) return draggable;
    // Dönüş, Positioned'ın doğrudan çocuğu olmalı: araya giren kutu kendi
    // (dönmemiş) sınırı dışındaki dokunuşu kitaba ulaştırmaz.
    return _Posed(
      bookId: book.id,
      angle: angle,
      pivot: width,
      height: areaHeight,
      bookHeight: height,
      child: Opacity(opacity: hidden ? 0 : 1, child: draggable),
    );
  }
}

/// Dik kitabın duruşu. Duruşu değişince (yanındaki kitap alınınca ya da
/// eklenince) o yana devrilir: yer çekimiyle hızlanarak döner, dayanağa
/// değince hafifçe geri seker. Rafa bırakılan kitap önce bırakıldığı yerden
/// düşer, sonra devrilir.
class _Posed extends StatefulWidget {
  const _Posed({
    required this.bookId,
    required this.angle,
    required this.pivot,
    required this.height,
    required this.bookHeight,
    required this.child,
  });

  final int bookId;
  final double angle;
  final double bookHeight;

  /// Sağa yatarken dönülen köşe: sırtın eni.
  final double pivot;
  final double height;
  final Widget child;

  /// Bırakılmış, düşüşü bekleyen kitaplar: kitap → bırakılan nokta (ekran).
  static final pending = <int, Offset>{};

  /// Sürüklerken kitabın eğimi.
  static const dragAngle = 0.06;

  @override
  State<_Posed> createState() => _PosedState();
}

class _PosedState extends State<_Posed> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this);
  double _from = 0;
  Offset _fall = Offset.zero;
  bool _falling = false;
  bool _measuring = false;

  /// Düşüşün toplam sürenin içindeki payı.
  static const _fallShare = 0.35;

  bool get _still => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _checkDrop();
  }

  @override
  void didUpdateWidget(_Posed old) {
    super.didUpdateWidget(old);
    if (_checkDrop()) return;
    if (old.angle != widget.angle && !_still) {
      _from = _current(old.angle);
      _falling = false;
      final travel = (widget.angle - _from).abs();
      // Doğrulurken (önizlemeden dönen kitaba yer açarken) kısa sürer:
      // kitap inmeden yer açılmış olsun.
      _controller.duration = Duration(
        milliseconds: _straightening(_from, widget.angle)
            ? 300
            : (260 + 420 * math.sqrt(travel)).round(),
      );
      _controller.forward(from: 0);
    }
  }

  /// Kitap doğruluyor mu: aynı yana daha az eğiliyor ya da dikleşiyor.
  static bool _straightening(double from, double to) =>
      to.abs() < from.abs() && (to == 0 || to.sign == from.sign);

  /// Bırakılan kitap: yeni yeri çizildikten sonra ölçülür (o tek karede
  /// görünmez), sonra düşer.
  bool _checkDrop() {
    final at = _Posed.pending.remove(widget.bookId);
    if (at == null || _still) return false;
    _measuring = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox?;
      setState(() {
        _measuring = false;
        if (box == null || !box.hasSize) return;
        // Kitabın ortası: alanın altında, kitap boyunun yarısı yukarıda.
        final bottom = box.localToGlobal(
          Offset(widget.pivot / 2, widget.height),
        );
        final d = at - bottom;
        // Parmak kitabın ortasındaydı; hep yukarıdan düşer.
        final lift = -widget.bookHeight * 0.12;
        _fall = Offset(d.dx, math.min(d.dy + widget.bookHeight / 2, lift));
        _from = _Posed.dragAngle;
        _falling = true;
        final travel = widget.angle.abs();
        _controller.duration = Duration(
          milliseconds: (420 + 420 * math.sqrt(travel)).round(),
        );
        _controller.forward(from: 0);
      });
    });
    return true;
  }

  /// O anki açı (yarıda kalan devrilmeden yenisi başlasın).
  double _current(double target) =>
      _controller.isAnimating ? _pose(_controller.value, target).$2 : target;

  (Offset, double) _pose(double t, double target) {
    var v = t;
    var offset = Offset.zero;
    var from = _from;
    if (_falling) {
      if (t < _fallShare) {
        final u = t / _fallShare;
        // Yer çekimi: dikeyde hızlanarak düşer.
        offset = Offset(
          _fall.dx * (1 - Curves.easeOutCubic.transform(u)),
          _fall.dy * (1 - Curves.easeIn.transform(u)),
        );
        return (offset, from * (1 - u));
      }
      v = (t - _fallShare) / (1 - _fallShare);
      from = 0;
    }
    final travel = target - from;
    if (_straightening(from, target)) {
      // Doğrulma yumuşak biter, sekmez.
      return (offset, from + travel * Curves.easeOutCubic.transform(v));
    }
    if (travel.abs() < 0.02) {
      return (offset, from + travel * Curves.easeOut.transform(v));
    }
    // Devrilme hızlanarak; dayanağa değince küçük bir geri sekme.
    const hit = 0.82;
    if (v < hit) {
      return (offset, from + travel * Curves.easeIn.transform(v / hit));
    }
    final w = (v - hit) / (1 - hit);
    return (offset, target - travel * 0.07 * math.sin(math.pi * w));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: Opacity(opacity: _measuring ? 0 : 1, child: widget.child),
    builder: (context, child) {
      final (offset, angle) = _controller.isAnimating
          ? _pose(_controller.value, widget.angle)
          : (Offset.zero, widget.angle);
      return Transform.translate(
        offset: offset,
        child: Transform(
          transform: Matrix4.rotationZ(-angle),
          origin: Offset(angle >= 0 ? 0 : widget.pivot, widget.height),
          child: child,
        ),
      );
    },
  );
}
