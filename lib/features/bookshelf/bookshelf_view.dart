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
import 'shelf_theme.dart';
import '../../widgets/swipe_to_delete.dart';

const _plank = 16.0;
const _gap = 3.0;

/// Rafın yan tahtalarının eni; kitaplar bunların arasında durur.
const _board = 14.0;
const _sidePadding = _board + 6;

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
Future<(ShelfLayout, ShelfPiles, int)> sortBookshelf(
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
  return (before, piles, settings.shelfCount);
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

  Future<void> _saveShelves(ShelfLayout layout) async {
    await ref.read(databaseProvider).saveShelfLayout(layout, _piles);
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

  Future<void> _open(Book b, Rect from) async {
    setState(() => _openId = b.id);
    await showShelfBook(context, b, from);
    if (mounted) setState(() => _openId = null);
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

  /// Raftaki kitapların kapladığı en (eğim boşlukları hariç).
  double _shelfWidth(List<int> ids, ShelfPiles piles) {
    final byId = {for (final b in widget.books) b.id: b};
    var sum = 0.0;
    for (final id in ids) {
      final b = byId[id];
      if (b == null) continue;
      sum +=
          _slotWidth([
            b,
            for (final up in piles[id] ?? const <int>[]) ?byId[up],
          ]) +
          _gap;
    }
    return sum;
  }

  Future<void> _drop(ShelfLayout layout, int bookId, _Hover at) async {
    setState(() => _hover = null);
    // Rafa sığmayan yere bırakılmaz.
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
    await ref.read(databaseProvider).saveShelfLayout(l, p);
  }

  /// Kitapların raftaki yeri ve eğimi. Kitaplar yaslandıkları kenara doğru
  /// (rafta boş yer varsa sola, raf doluysa yakın oldukları kenara) her
  /// kitapta biraz farklı açıyla yatıktır; yığınlar düz durur. Rafın
  /// sonunda yer varsa son kitap komşusuna iyice yaslanır.
  List<_SlotGeometry> _geometry(List<List<Book>> slots, double capacity) {
    final used = slots.fold<double>(0, (s, b) => s + _slotWidth(b) + _gap);
    final free = capacity - used;
    final out = <_SlotGeometry>[];
    var x = _sidePadding;
    var prevLean = 0.0;
    double? prevHeight;
    for (var i = 0; i < slots.length; i++) {
      final slot = slots[i];
      final width = _slotWidth(slot);
      final standing = slot.length == 1;
      final height = standing ? _height(slot.first) : _pileHeight(slot);
      var angle = 0.0;
      if (standing) {
        final b = slot.first;
        final last = i == slots.length - 1;
        if (last && slots.length > 1 && free > _height(b) * 0.14) {
          angle = _lastLean;
        } else {
          final tilt = const [0.008, 0.02, 0.03, 0.042][(b.id * 7 + 3) % 4];
          final center = x - _sidePadding + width / 2;
          final toLeft = free > 0 || center < capacity / 2;
          angle = toLeft ? tilt : -tilt;
        }
      }
      // Sola yatık kitabın üstü sola kayar: komşusuna değmesin diye
      // aradaki boşluk açılır (değecekleri yükseklikte).
      final lean = math.sin(angle);
      final contact = math.min(height, prevHeight ?? height);
      final pad = math.max(
        0.0,
        contact * (lean - prevLean) -
            (prevHeight == null ? _sidePadding - _board : _gap),
      );
      out.add(_SlotGeometry(x + pad, width, pad, angle));
      x += pad + width + _gap;
      prevLean = lean;
      prevHeight = height;
    }
    return out;
  }

  static const _lastLean = 0.1;

  /// Sürüklenen kitabın bırakılacağı yer. Rafın üst yarısında bir kitabın
  /// ya da yığının üstündeyken (yükseklik sığıyorsa) onun üstüne yatar; alt
  /// yarısında kitapların arasına dikilir. Sonuç rafa sığmıyorsa bırakılamaz.
  _Hover _hoverAt(
    ShelfLayout layout,
    double capacity,
    int shelf,
    List<List<Book>> slots,
    List<_SlotGeometry> geometry,
    int dragged,
    Offset at,
  ) {
    Book? book;
    for (final b in widget.books) {
      if (b.id == dragged) book = b;
    }
    if (book == null) return _Hover(shelf, slots.length, blocked: true);
    _Hover check(_Hover h) {
      final (l, p) = h.stackOn != null
          ? stackBook(layout, _piles, dragged, baseId: h.stackOn!)
          : placeBook(
              layout,
              _piles,
              dragged,
              toShelf: shelf,
              toIndex: h.index,
            );
      final fits = _shelfWidth(l[shelf], p) <= capacity + 0.5;
      return fits
          ? h
          : _Hover(
              h.shelf,
              h.index,
              stackOn: h.stackOn,
              ghost: h.ghost,
              ghostLeft: h.ghostLeft,
              ghostBottom: h.ghostBottom,
              blocked: true,
            );
    }

    final upper = at.dy < _slotHeight * 0.5;
    if (upper) {
      for (var i = 0; i < slots.length; i++) {
        final g = geometry[i];
        if (at.dx < g.left - _gap || at.dx > g.left + g.width + _gap) continue;
        final slot = slots[i];
        final rest = [...slot.where((b) => b.id != dragged)];
        if (rest.isEmpty || slot.first.id == dragged && slot.length == 1) break;
        if (slot.first.id == dragged) break;
        final below = _pileHeight(rest);
        if (below + _spineWidth(book) > _slotHeight - 10) break;
        return check(
          _Hover(
            shelf,
            i,
            stackOn: slot.first.id,
            // Yığının bırakınca kaplayacağı yer: en uzun kitap boyunca.
            ghost: Size(
              [...rest, book].map(_height).reduce(math.max),
              below + _spineWidth(book),
            ),
            ghostLeft: g.left,
            ghostBottom: below,
          ),
        );
      }
    }
    var index = slots.length;
    for (var i = 0; i < slots.length; i++) {
      final g = geometry[i];
      if (at.dx < g.left + g.width / 2) {
        index = i;
        break;
      }
    }
    return check(_Hover(shelf, index));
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
              final geometry = _geometry(slots, capacity);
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
                  final h = _hoverAt(
                    layout,
                    capacity,
                    s,
                    slots,
                    geometry,
                    id,
                    at,
                  );
                  if (_hover != h) setState(() => _hover = h);
                },
                onLeave: () {
                  if (_hover?.shelf == s) setState(() => _hover = null);
                },
                onDrop: (id, at) => _drop(
                  layout,
                  id,
                  _hoverAt(layout, capacity, s, slots, geometry, id, at),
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
    this.ghost,
    this.ghostLeft = 0,
    this.ghostBottom = 0,
    this.blocked = false,
  });

  final int shelf;
  final int index;

  /// Üstüne yatırılacak yığının (ya da dik kitabın) en alttaki kitabı.
  final int? stackOn;

  /// Yatırılacak kitabın kaplayacağı yer (raf tahtasına göre).
  final Size? ghost;
  final double ghostLeft;
  final double ghostBottom;

  /// Rafa sığmıyor: bırakılamaz.
  final bool blocked;

  @override
  bool operator ==(Object other) =>
      other is _Hover &&
      other.shelf == shelf &&
      other.index == index &&
      other.stackOn == stackOn &&
      other.blocked == blocked;

  @override
  int get hashCode => Object.hash(shelf, index, stackOn, blocked);
}

/// Raftaki bir yerin (dik kitap ya da yığın) konumu: [left] kitabın sol
/// alt köşesi, [pad] önündeki eğim boşluğu, [angle] sola yatıklık (eksi:
/// sağa).
class _SlotGeometry {
  const _SlotGeometry(this.left, this.width, this.pad, this.angle);

  final double left;
  final double width;
  final double pad;
  final double angle;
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
  final List<_SlotGeometry> geometry;
  final ShelfStyle style;

  /// Boş ve kaldırılabilir rafta: basılı tutunca çağrılır.
  final VoidCallback? onRemove;
  final double height;
  final double Function(Book) bookHeight;
  final double Function(Book) spineWidth;
  final int? hiddenId;
  final void Function(Book, Rect) onOpen;
  final _Hover? hover;
  final void Function(int bookId, Offset at) onHover;
  final VoidCallback onLeave;
  final void Function(int bookId, Offset at) onDrop;

  @override
  Widget build(BuildContext context) {
    // Sığmayan yer kırmızı gösterilir.
    final markColor = hover?.blocked ?? false
        ? Colors.red.shade300
        : Colors.amber.shade300;
    final marker = Container(
      width: 4,
      height: height * 0.6,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(
        color: markColor,
        borderRadius: BorderRadius.circular(2),
      ),
    );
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
        onAcceptWithDetails: (d) => onDrop(d.data, local(context, d.offset)),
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
              Positioned(
                left: 0,
                right: 0,
                bottom: _plank,
                // Raf yana kaymaz: kitaplar yan tahtaların arasında durur
                // (yerleşim taşanları alt rafa geçirir).
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < slots.length; i++) ...[
                        if (hover?.index == i && hover?.stackOn == null) marker,
                        (slots[i].length == 1
                            ? Opacity(
                                opacity: slots[i].first.id == hiddenId ? 0 : 1,
                                child: _ShelfBook(
                                  book: slots[i].first,
                                  width: spineWidth(slots[i].first),
                                  height: bookHeight(slots[i].first),
                                  slotHeight: slotHeight,
                                  pad: geometry[i].pad,
                                  angle: geometry[i].angle,
                                  onOpen: onOpen,
                                ),
                              )
                            : _Pile(
                                shelfIndex: shelfIndex,
                                books: slots[i],
                                width: geometry[i].width,
                                pad: geometry[i].pad,
                                slotHeight: slotHeight,
                                bookHeight: bookHeight,
                                spineWidth: spineWidth,
                                hiddenId: hiddenId,
                                onOpen: onOpen,
                              )),
                      ],
                      if (hover?.index == slots.length &&
                          hover?.stackOn == null)
                        marker,
                      // Boş rafa da bırakılabilsin.
                      SizedBox(height: height * 0.4),
                    ],
                  ),
                ),
              ),
              // Yatırılacak kitapla yığının kaplayacağı yer.
              if (ghost != null)
                Positioned(
                  left: hover!.ghostLeft,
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
  final void Function(Book, Rect) onOpen;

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
              pad: 0,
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
    required this.pad,
    required this.angle,
    this.lying = false,
    required this.onOpen,
  });

  final Book book;

  /// Sırtın eni (yatık kitapta kalınlığı) ve boyu.
  final double width;
  final double height;

  /// Dokunma alanı: kitabın üstündeki boşluk ve sağdaki aralık da kitaba
  /// aittir, ince sırtlara da kolay dokunulsun.
  final double slotHeight;

  /// Önündeki eğim boşluğu ve yatıklık (artı sola, eksi sağa; kitap o
  /// yandaki alt köşesi üstünde döner).
  final double pad;
  final double angle;

  /// Yığında yan yatmış: sırt yazısı soldan sağa okunur.
  final bool lying;
  final void Function(Book, Rect) onOpen;

  @override
  Widget build(BuildContext context) {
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
    Widget laid(Widget child) =>
        lying ? RotatedBox(quarterTurns: 3, child: child) : child;
    Widget slot(Widget child) => lying
        ? laid(child)
        : SizedBox(
            width: pad + width + _gap,
            height: slotHeight,
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Padding(
                padding: EdgeInsets.only(left: pad),
                child: Transform.rotate(
                  angle: -angle,
                  alignment: angle >= 0
                      ? Alignment.bottomLeft
                      : Alignment.bottomRight,
                  child: child,
                ),
              ),
            ),
          );
    return LongPressDraggable<int>(
      data: book.id,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: Transform.translate(
        offset: Offset(-width / 2, -height / 2),
        child: Transform.rotate(angle: -0.06, child: spine(elevation: 12)),
      ),
      childWhenDragging: slot(
        Opacity(opacity: 0.25, child: spine(elevation: 0)),
      ),
      child: GestureDetector(
        key: ValueKey('shelf_book_${book.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: () {
          final box = context.findRenderObject()! as RenderBox;
          final origin = lying
              ? box.localToGlobal(Offset.zero)
              : box.localToGlobal(Offset(pad, slotHeight - height));
          onOpen(
            book,
            origin & (lying ? Size(height, width) : Size(width, height)),
          );
        },
        child: slot(spine()),
      ),
    );
  }
}
