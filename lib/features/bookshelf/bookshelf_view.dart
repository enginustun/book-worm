import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../core/settings/app_settings.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/book_spine.dart' show spineWidthRatio;
import '../book3d/book3d.dart';
import 'shelf_book_preview.dart';
import 'shelf_depth.dart';
import 'shelf_drag.dart';
import 'shelf_layout.dart';
import 'shelf_physics.dart';
import 'shelf_search.dart';
import 'shelf_spine.dart';
import 'shelf_theme.dart';
import '../../widgets/swipe_to_delete.dart';

const _plank = 16.0;
const _topPadding = 8.0;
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

/// Kitabın bu kadarından fazlası raf tabanının altına inince kitap yatar.
const _sunkShare = 0.25;

/// Alttaki rafın en üstü de üstteki rafın tabanına yatırmaya yarar. Raf
/// yüksekliğine oranı.
const _layBelow = 0.15;

/// Kutunun ekrandaki gerçek ölçeği (raf küçültülmüşse ya da yakınlaştırılmışsa
/// 1'den farklı): iki noktanın ekrandaki uzaklığından bulunur, dönüşümün
/// bileşenlerine (z ekseni, kayma) bakılmaz.
double _screenScale(RenderBox box) {
  final a = box.localToGlobal(Offset.zero);
  final h = (box.localToGlobal(const Offset(0, 100)) - a).distance / 100;
  final w = (box.localToGlobal(const Offset(100, 0)) - a).distance / 100;
  return (h + w) / 2;
}

/// Sürüklenen kitap ve tutulduğu yer.
DragGrip? _grip;

/// Rafın ekrandaki ölçeği (odadaki raf küçültülmüştür); elde tutulan kitap
/// aynı ölçekte çizilir.
double _gripScale = 1;

/// Sürüklenen kitap bırakılınca yatacaksa elde de yatık görünür.
final _dragLying = ValueNotifier(false);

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

/// Rafın başka bir yerde (odadaki kitaplıkta) gömülü çizimi: ölçüler sabit,
/// raflar kaydırılmaz, ahşap çizilmez (kitaplığın kendisi dışarıda çizilir).
/// Raf, ekrana ölçeklenmiş bir dönüşümün içinde durur; sürükleme ölçeği
/// kendiliğinden hesaba katar.
class EmbeddedShelf {
  const EmbeddedShelf({
    required this.capacity,
    required this.shelfHeight,
    this.shelves = 1,
    this.decor = const {},
    this.onSaved,
    this.onEmptyTap,
    this.depthOf,
  });

  /// Dik duran kitabın kalınlık kabuğu (hafif perspektif; odada).
  /// Argümanlar: raf, kitabın raftaki sol kenarı, eni ve boyu (raf pikseli).
  final ShelfDepthOf? depthOf;

  /// Rafın kitapsız bir yerine dokununca (odada kitaplığa yakınlaşır).
  final VoidCallback? onEmptyTap;

  /// Sabit raf sayısı: odadaki kitaplıkta raf eklenmez ve silinmez.
  final int shelves;

  /// Rafta kitap gibi duran süsler (kitap kimliği negatif): eni, boyu ve
  /// çizimi. Süs devrilmez, üstüne kitap yatırılmaz, açılmaz; ötesi kitapla
  /// aynıdır (sürüklenir, sıraya girer, kaydedilir).
  final Map<int, ShelfDecorSpec> decor;

  /// Düzen kaydedilince çağrılır (süslerin yeri kitaplar gibi veritabanına
  /// yazılamaz, odanın kendi kaydına yazılır).
  final void Function(ShelfLayout layout, Map<int, double> positions)? onSaved;

  /// Kitapların durduğu en (yan tahtalar hariç) ve bir rafın yüksekliği
  /// (tahta dahil), raf pikseli olarak.
  final double capacity;
  final double shelfHeight;

  /// Yan tahtalarla birlikte raf alanının eni.
  double get width => capacity + 2 * shelfBoard;

  /// Kitapların en yüksek boyu.
  double get bookMax => shelfHeight - shelfPlank - 18;
}

/// Raftaki bir süs: raf pikseli olarak ölçüsü ve çizimi.
class ShelfDecorSpec {
  const ShelfDecorSpec({
    required this.width,
    required this.height,
    required this.builder,
  });

  final double width;
  final double height;

  /// [elevation]: elde tutulurken yükselir.
  final Widget Function(double elevation) builder;
}

/// Raf tahtasının ve yan tahtaların kalınlığı (piksel).
const shelfPlank = _plank;
const shelfBoard = _board;

/// Gerçek kitaplık görünümü: kitaplar sırtları dışarıda, ahşap raflarda.
/// Basılı tutup sürükleyerek başka rafa ya da sıraya taşınır.
class BookshelfView extends ConsumerStatefulWidget {
  const BookshelfView({super.key, required this.books, this.embedded});

  final List<Book> books;

  /// Odadaki gömülü raf; null: tam ekran raf.
  final EmbeddedShelf? embedded;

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

  ShelfDecorSpec? _decorOf(Book b) => widget.embedded?.decor[b.id];

  double _height(Book b) => _decorOf(b)?.height ?? shelfBookHeight(b, _bookMax);

  double get _top => widget.embedded != null ? 0 : _topPadding;

  /// Sırtın oranı korunur: en = boy × oran. Yatık kitapta bu kalınlıktır.
  double _spineWidth(Book b) =>
      _decorOf(b)?.width ?? _height(b) * spineAspect(ref, b);

  /// Yığının raftaki eni: en uzun kitabın boyu.
  double _slotWidth(List<Book> slot) => _lies(slot)
      ? slot.map(_height).reduce(math.max)
      : _spineWidth(slot.first);

  /// Yatık yığın mı (tek kitap da yatabilir).
  bool _lies(List<Book> slot) => _piles.containsKey(slot.first.id);

  double _pileHeight(List<Book> slot) =>
      slot.fold(0.0, (sum, b) => sum + _spineWidth(b));

  /// Son çizimin yerleşimi ve raf yüksekliği (aramada rafa kaydırmak için).
  ShelfLayout _lastLayout = const [];
  double _shelfHeight = 300;

  /// Aramada en son kaydırılan raf: aynı rafa yeniden kaydırılmaz.
  int? _searchShelf;

  /// Aramaya uyan ilk kitabın rafına kaydırır (yığındaki kitaplar dahil).
  void _scrollToMatch(String? query) {
    final scroll = _scroll;
    if (query == null || query.trim().isEmpty || scroll == null) {
      _searchShelf = null;
      return;
    }
    final byId = {for (final b in widget.books) b.id: b};
    bool hit(int id) {
      final b = byId[id];
      return b != null && shelfSearchMatches(b, query);
    }

    final shelf = _lastLayout.indexWhere(
      (s) => s.any((id) => hit(id) || (_piles[id] ?? const []).any(hit)),
    );
    if (shelf < 0 || shelf == _searchShelf) return;
    _searchShelf = shelf;
    scroll.animateTo(
      (shelf * _shelfHeight).clamp(0.0, scroll.maxScrollExtent),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  /// Raf kaldırılınca artar: kaydırılan rafın anahtarı başka rafa geçmesin.
  int _generation = 0;

  ShelfPiles _piles = const {};

  /// Çizilmiş rafların yerleri (alttaki raftan üsttekine yatırmak için).
  final _drawn = <int, (List<List<Book>>, _ShelfGeometry)>{};

  /// Rafların kaydırma konumu (parmağın hangi rafta olduğunu bulmak için).
  ScrollPosition? _scroll;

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

  Future<void> _persist(
    ShelfLayout layout,
    ShelfPiles piles,
    Map<int, double> positions,
  ) async {
    await ref.read(databaseProvider).saveShelfLayout(layout, piles, positions);
    widget.embedded?.onSaved?.call(layout, positions);
  }

  Future<void> _saveShelves(ShelfLayout layout) async {
    await _persist(layout, _piles, Map.of(_settled));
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
      onLanding: () {
        if (mounted) setState(() => _openId = null);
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
      shelfCount:
          widget.embedded?.shelves ??
          ref.watch(settingsProvider.select((s) => s.shelfCount)),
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
        ? stackBook(
            layout,
            _piles,
            bookId,
            baseId: at.stackOn!,
            level: at.level,
          )
        : (at.lay ? layBook : placeBook)(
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
    if (at.lying) {
      final pile = p.entries.firstWhere(
        (e) => e.key == bookId || e.value.contains(bookId),
      );
      positions[pile.key] = at.x;
      final order = [pile.key, ...pile.value];
      final level = order.indexOf(bookId);
      _Dropped.waiting[bookId] = _Dropped(
        global: global,
        shelf: at.shelf,
        x: level == 0 ? at.x : null,
        below: level > 0
            ? order[level - 1]
            : (pile.value.isEmpty ? bookId : null),
        // Elden bırakıldığı yükseklikten yerine düşer.
        bottom: at.band!.$1 + 14,
      );
    } else {
      positions[bookId] = at.x;
      _Dropped.waiting[bookId] = _Dropped(
        global: global,
        shelf: at.shelf,
        x: at.x,
      );
      _fresh[bookId] = (at.shelf, at.x);
    }
    try {
      await _persist(l, p, positions);
    } catch (_) {
      // Kaydedilemedi: kitap eski yerinde yine görünsün.
      _Dropped.waiting.remove(bookId);
      if (mounted) setState(() {});
      rethrow;
    }
  }

  ShelfItem _item(List<Book> slot) => _decorOf(slot.first) != null
      // Süs sert bir blok: devrilmez, komşular ona yaslanabilir.
      ? ShelfItem(
          id: slot.first.id,
          width: _spineWidth(slot.first),
          height: _height(slot.first),
          pile: true,
          x: slot.first.shelfX,
        )
      : !_lies(slot)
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
      if (items[i].pile || isFresh(i)) continue;
      final known = _sides[items[i].id] ?? slots[i].first.shelfLean;
      if (known != null) sides[items[i].id] = known;
    }
    // Önizlemeye alınan dik kitabın yeri boş sayılır: komşuları boşluğa
    // devrilir. Bu geçici duruş kaydedilmez; kitap dönünce eskisine kalkar.
    final gap = items.indexWhere((it) => !it.pile && it.id == _gapId);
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
      if (items[i].pile) continue;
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

  /// Sürüklenen kitabın bırakılacağı yer ([finger]: parmak, rafların
  /// içeriğinde):
  ///
  /// - Yatık bir kitabın ya da yığının üstündeyse yığına yatar; yüksekliğine
  ///   göre araya, alta ya da üste girer.
  /// - Dörtte birinden fazlası raf tabanının altına indiyse rafa yatar,
  ///   sığıyorsa.
  /// - Yoksa bırakıldığı yerde dikilir (yakındaki boşluğa). Sığacak yer yoksa
  ///   bırakılamaz.
  ///
  /// Kitap ucundan tutulunca yatarken ortası yer değiştirir. İki duruş
  /// arasında gidip gelmesin diye yatık kitap, dik hâli de yatmayı
  /// gerektirmiyorsa dikilir.
  _Hover? _hoverFor(double capacity, int count, int dragged, Offset finger) {
    final book = widget.books.where((b) => b.id == dragged).firstOrNull;
    final grip = _grip;
    if (book == null || grip == null || count == 0) return null;
    final standing = grip.standingCenter(finger);
    final lying = grip.lyingCenter(finger);
    _Hover? lay(double y) =>
        _lyingAt(capacity, count, book, y, finger.dx - _sidePadding, lying);
    // Süs yatmaz, yığına girmez.
    final flat = _decorOf(book) != null
        ? null
        : (_dragLying.value ? lay(lying.dy) : null) ?? lay(standing.dy);
    if (flat != null) return flat;

    final shelf = _shelfAt(standing.dy, count);
    final drawn = _drawn[shelf];
    if (drawn == null) return null;
    final (slots, geometry) = drawn;
    final x = standing.dx - _sidePadding;
    // Raftaki kendi yeri (tek başına duruyorsa boşalır).
    final own = slots.indexWhere((s) => s.length == 1 && s.first.id == dragged);
    final width = _spineWidth(book);
    final spot = freeSpot(
      geometry.items,
      geometry.poses,
      capacity,
      width,
      x - width / 2,
      skip: own >= 0 ? dragged : null,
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
    if (own >= 0 && geometry.poses[own].x < spot.$1) index++;
    return _Hover(shelf, index, x: spot.$1, ghost: Size(width, _height(book)));
  }

  int _shelfAt(double y, int count) =>
      (y / (_slotHeight + _plank)).floor().clamp(0, count - 1);

  /// Ortası [y]'de olan kitap yatacaksa yeri. [x]: parmağın raftaki yeri;
  /// [lying]: yatık kitabın ortası (yığındaki sıra ve taban yeri buna göre).
  _Hover? _lyingAt(
    double capacity,
    int count,
    Book book,
    double y,
    double x,
    Offset lying,
  ) {
    final pitch = _slotHeight + _plank;
    final shelf = _shelfAt(y, count);
    final drawn = _drawn[shelf];
    if (drawn == null) return null;
    double upOn(int s, double y) => s * pitch + _slotHeight - y;
    final up = upOn(shelf, y);
    final center = lying.dx - _sidePadding;
    final pile = _onPile(
      capacity,
      shelf,
      drawn.$1,
      drawn.$2,
      book,
      x,
      up,
      upOn(shelf, lying.dy),
    );
    if (pile != null) return pile;
    if (shelf > 0 && up > _slotHeight * (1 - _layBelow)) {
      // Üstteki rafın tabanının hemen altı: oraya yatar.
      final above = _drawn[shelf - 1];
      if (above == null) return null;
      final lay =
          _onPile(
            capacity,
            shelf - 1,
            above.$1,
            above.$2,
            book,
            x,
            0,
            upOn(shelf - 1, lying.dy),
          ) ??
          _layAt(capacity, shelf - 1, above.$1, above.$2, book, x, center);
      return lay == null || lay.blocked ? null : lay;
    }
    if (up < _height(book) * (0.5 - _sunkShare)) {
      return _layAt(capacity, shelf, drawn.$1, drawn.$2, book, x, center);
    }
    return null;
  }

  /// Yatık kitapların üstündeyse yığındaki yeri; değilse null. [up]: kitabın
  /// ortasının raf tabanından yüksekliği, [lyingUp]: yatık hâlininki.
  _Hover? _onPile(
    double capacity,
    int shelf,
    List<List<Book>> slots,
    _ShelfGeometry geometry,
    Book book,
    double x,
    double up,
    double lyingUp,
  ) {
    final items = geometry.items;
    final poses = geometry.poses;
    final thick = _spineWidth(book);
    for (var i = 0; i < slots.length; i++) {
      if (_decorOf(slots[i].first) != null) continue;
      // Yan devrilip yatmış kitap da yığın olabilir.
      if (!items[i].pile && !poses[i].flat) continue;
      final (a, b) = footprint(items[i], poses[i]);
      if (x < a - _gap || x > b + _gap) continue;
      final rest = [...slots[i].where((b) => b.id != book.id)];
      if (rest.isEmpty) return null; // Kendi boşalan yeri.
      final below = _pileHeight(rest);
      // Alttaki rafta, üst rafın tabanına yakınken yığın ancak oraya kadar
      // yükseliyorsa hedeftir.
      if (shelf > 0 &&
          up > _slotHeight * (1 - _layBelow) &&
          up > below + thick) {
        return null;
      }
      if (below + thick > _slotHeight - 10) return null;
      // Yığın en uzun kitap boyunca yer kaplar: sığdığı en yakın yere.
      final length = [...rest, book].map(_height).reduce(math.max);
      // Yığının ve kitabın kendi yeri boş sayılır.
      final others = [
        for (var k = 0; k < items.length; k++)
          if (k != i && !(slots[k].length == 1 && items[k].id == book.id))
            (items[k], poses[k]),
      ];
      final spot = freeSpot(
        [for (final o in others) o.$1],
        [for (final o in others) o.$2],
        capacity,
        length,
        a,
      );
      final level = pileLevel([
        for (final b in rest) _spineWidth(b),
      ], lyingUp - thick / 2);
      return _Hover(
        shelf,
        i,
        stackOn: slots[i].first.id,
        level: level,
        dragged: book.id,
        x: spot?.$1 ?? a,
        ghost: Size(length, below + thick),
        band: (_pileHeight(rest.sublist(0, level)), thick),
        blocked: spot == null,
      );
    }
    return null;
  }

  /// Rafın tabanına yatırma; kitabın boyu kadar yakında boşluk yoksa null.
  _Hover? _layAt(
    double capacity,
    int shelf,
    List<List<Book>> slots,
    _ShelfGeometry geometry,
    Book book,
    double x,
    double center,
  ) {
    final length = _height(book);
    final own = slots.indexWhere((s) => s.length == 1 && s.first.id == book.id);
    final want = center - length / 2;
    final spot = freeSpot(
      geometry.items,
      geometry.poses,
      capacity,
      length,
      want,
      skip: own >= 0 ? book.id : null,
    );
    // Parmaktan uzaktaki boşluğa atlamaz.
    if (spot == null || (spot.$1 + length / 2 - x).abs() > length * 0.75) {
      return null;
    }
    var index = spot.$2;
    if (own >= 0 && geometry.poses[own].x < spot.$1) index++;
    final thick = _spineWidth(book);
    return _Hover(
      shelf,
      index,
      lay: true,
      x: spot.$1,
      ghost: Size(length, thick),
      band: (0, thick),
    );
  }

  /// Parmağın rafların içeriğindeki yeri (kaydırma dahil).
  Offset _fingerAt(BuildContext context, Offset global) {
    final box = context.findRenderObject() as RenderBox?;
    final local = box?.globalToLocal(global) ?? Offset.zero;
    return local + Offset(0, (_scroll?.pixels ?? 0) - _top);
  }

  void _move(_Hover? h) {
    if (h != null) _dragLying.value = h.lying;
    if (_hover != h) setState(() => _hover = h);
  }

  @override
  Widget build(BuildContext context) {
    final byId = {for (final b in widget.books) b.id: b};
    _piles = pilesOf(widget.books);
    ref.listen(shelfQueryProvider, (_, q) => _scrollToMatch(q));
    return LayoutBuilder(
      builder: (context, box) {
        final embedded = widget.embedded;
        final capacity = embedded?.capacity ?? box.maxWidth - 2 * _sidePadding;
        final shelfHeight =
            embedded?.shelfHeight ??
            (box.maxHeight.isFinite ? box.maxHeight / _shelvesOnScreen : 300.0);
        _bookMax = shelfHeight - _plank - 18;
        _slotHeight = shelfHeight - _plank;
        lastShelfMetrics = (capacity: capacity, bookMax: _bookMax);
        final layout = _layout(capacity);
        _lastLayout = layout;
        _shelfHeight = shelfHeight;
        final style = shelfStyle(
          ref.watch(settingsProvider.select((s) => s.shelfTheme)),
        );
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: embedded != null
                ? null
                : LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: style.wall,
                  ),
          ),
          // Hedef bütün raflar: kitap kenarından tutulunca parmak başka,
          // kitabın ortası başka rafın üstünde olabilir.
          child: DragTarget<int>(
            onMove: (d) => _move(
              _hoverFor(
                capacity,
                layout.length,
                d.data,
                _fingerAt(context, d.offset),
              ),
            ),
            onLeave: (_) => _move(null),
            onAcceptWithDetails: (d) {
              final at = _hover;
              final grip = _grip;
              if (at == null || grip == null) return;
              _drop(layout, d.data, at, grip.standingCenter(d.offset));
            },
            builder: (_, _, _) => ListView.builder(
              key: const ValueKey('bookshelf'),
              physics: embedded != null
                  ? const NeverScrollableScrollPhysics()
                  : null,
              padding: embedded != null
                  ? EdgeInsets.zero
                  : EdgeInsets.only(
                      top: _top,
                      // Arama klavyesi açıkken son raf da üstüne kaydırılabilsin
                      // (alt menü klavyenin arkasında kalır, ikisi toplanmaz).
                      bottom:
                          24 +
                          math.max(
                            MediaQuery.paddingOf(context).bottom,
                            MediaQuery.viewInsetsOf(context).bottom,
                          ),
                    ),
              itemCount: layout.length,
              itemBuilder: (context, s) {
                _scroll = Scrollable.of(context).position;
                final slots = [
                  for (final id in layout[s])
                    if (byId[id] != null)
                      [
                        byId[id]!,
                        for (final up in _piles[id] ?? const <int>[]) ?byId[up],
                      ],
                ];
                final geometry = _geometry(s, slots, capacity);
                _drawn[s] = (slots, geometry);
                final removable =
                    slots.isEmpty && layout.length > 1 && embedded == null;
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
                  decorOf: _decorOf,
                  onEmptyTap: embedded?.onEmptyTap,
                  depthOf: embedded?.depthOf,
                  centerX: embedded == null ? null : capacity / 2,
                  hiddenId: _openId,
                  onOpen: _open,
                  hover: hover,
                  bare: embedded != null,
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
    this.level,
    this.lay = false,
    this.x = 0,
    this.ghost,
    this.band,
    this.blocked = false,
    this.dragged,
  });

  /// Sürüklenen kitap (yalnız yığına girerken).
  final int? dragged;

  final int shelf;

  /// Rafta kaçıncı yere girer (kaldırmadan önceki sıraya göre).
  final int index;

  /// Üstüne yatırılacak yığının en alttaki kitabı.
  final int? stackOn;

  /// Yığında alttan kaçıncı sıraya gireceği.
  final int? level;

  /// Rafın tabanına yatırılacak.
  final bool lay;

  bool get lying => lay || stackOn != null;

  /// Bırakılınca kitabın (yığının) raftaki yeri.
  final double x;

  /// Kaplayacağı yer: dik kitapta kitabın kendisi, yığında bütün yığın.
  final Size? ghost;

  /// Yatacak kitabın rafın üstündeki yeri: (altı, kalınlığı).
  final (double, double)? band;

  /// Sığmıyor: bırakılamaz.
  final bool blocked;

  @override
  bool operator ==(Object other) =>
      other is _Hover &&
      other.shelf == shelf &&
      other.index == index &&
      other.stackOn == stackOn &&
      other.level == level &&
      other.lay == lay &&
      other.x == x &&
      other.blocked == blocked;

  @override
  int get hashCode =>
      Object.hash(shelf, index, stackOn, level, lay, x, blocked);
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
    this.decorOf,
    this.onEmptyTap,
    this.depthOf,
    this.centerX,
    required this.hiddenId,
    required this.onOpen,
    required this.hover,
    this.bare = false,
  });

  final ShelfDecorSpec? Function(Book)? decorOf;
  final VoidCallback? onEmptyTap;
  final ShelfDepthOf? depthOf;

  /// Kamera hizası (raf pikseli): kalınlık yüzleri olan kitaplar ortadan
  /// dışa doğru değil, dıştan ortaya doğru çizilir (yan yüz komşunun önüne
  /// binmesin).
  final double? centerX;

  /// Odadaki gömülü raf: ahşap ve gölgeler çizilmez.
  final bool bare;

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

  /// Yerlerin çizim sırası: kalınlık yüzü varsa kameradan en uzak olan önce.
  List<int> _paintOrder() {
    final order = [for (var i = 0; i < slots.length; i++) i];
    final c = centerX;
    if (c == null || depthOf == null) return order;
    double dist(int i) =>
        (geometry.poses[i].x + geometry.items[i].width / 2 - c).abs();
    return order..sort((a, b) => dist(b).compareTo(dist(a)));
  }

  @override
  Widget build(BuildContext context) {
    // Sığmayan yer kırmızı gösterilir.
    final markColor = hover?.blocked ?? false
        ? Colors.red.shade300
        : Colors.amber.shade300;
    final slotHeight = height - _plank;
    final ghost = hover?.ghost;

    return SizedBox(
      height: height,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onEmptyTap,
        onLongPress: onRemove,
        child: Stack(
          children: [
            // Üstteki rafın arka duvara düşen gölgesi.
            if (!bare)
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
            if (!bare)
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
                  for (final i in _paintOrder())
                    Positioned(
                      key: ValueKey('slot_${slots[i].first.id}'),
                      left: _sidePadding + geometry.poses[i].x,
                      bottom: 0,
                      child:
                          !geometry.items[i].pile ||
                              decorOf?.call(slots[i].first) != null
                          ? _ShelfBook(
                              decor: decorOf?.call(slots[i].first),
                              book: slots[i].first,
                              width: spineWidth(slots[i].first),
                              height: bookHeight(slots[i].first),
                              slotHeight: slotHeight,
                              angle: geometry.poses[i].angle,
                              hidden: slots[i].first.id == hiddenId,
                              onOpen: onOpen,
                              // Çok yatık kitapta kabuk kapanır.
                              depth:
                                  decorOf?.call(slots[i].first) == null &&
                                      geometry.poses[i].angle.abs() < 0.6
                                  ? depthOf?.call(
                                      shelfIndex,
                                      geometry.poses[i].x,
                                      spineWidth(slots[i].first),
                                      bookHeight(slots[i].first),
                                    )
                                  : null,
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
                              depthOf: depthOf,
                              x: geometry.poses[i].x,
                              gap:
                                  hover?.stackOn == slots[i].first.id &&
                                      !hover!.blocked
                                  ? hover!.band
                                  : null,
                              draggedId: hover?.stackOn == slots[i].first.id
                                  ? hover!.dragged
                                  : null,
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
            // Yığında tam gireceği sıra.
            if (hover?.band case (final bottom, final thick)?
                when hover!.stackOn != null)
              Positioned(
                left: _sidePadding + hover!.x,
                bottom: _plank + bottom,
                width: ghost!.width,
                height: thick,
                child: IgnorePointer(
                  child: ColoredBox(
                    key: const ValueKey('pile_band'),
                    color: markColor.withValues(alpha: 0.45),
                  ),
                ),
              ),
            if (!bare)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: _plank,
                child: ShelfPlank(style: style),
              ),
            // Dolabın yan tahtaları ve ilk rafın üstündeki tavan.
            if (!bare)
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
            if (shelfIndex == 0 && !bare)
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
    this.depthOf,
    this.x = 0,
    this.gap,
    this.draggedId,
  });

  /// Odada: üstteki kitabın üst kapağı görünsün diye kalınlık hesabı.
  final ShelfDepthOf? depthOf;

  /// Yığının raftaki soldan yeri (raf pikseli).
  final double x;

  /// Araya girecek kitap için açılan boşluk: (altı, kalınlığı).
  final (double, double)? gap;

  /// Yığının kendi içinde taşınan kitap: yeri kapanmış sayılır.
  final int? draggedId;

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
    Book? topBook;
    var topLeft = 0.0, topLength = 0.0;
    final children = <Widget>[];
    for (final b in books) {
      final hidden = b.id == hiddenId || b.id == draggedId;
      final raised = gap != null && !hidden && bottom + 0.5 >= gap!.$1
          ? gap!.$2
          : 0.0;
      final length = bookHeight(b);
      final thick = spineWidth(b);
      final room = math.max(0.0, width - length);
      children.add(
        _Falling(
          key: ValueKey('pile_book_${b.id}'),
          book: b,
          shelf: shelfIndex,
          bottom: bottom + raised,
          left: pad + room * (((b.id * 13) % 5) / 4),
          // Görünmeyen kitap yerinde kalır, düşmez.
          still: hidden,
          child: Opacity(
            opacity: hidden ? 0 : 1,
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
      if (!hidden) {
        bottom += thick;
        topBook = b;
        topLeft = pad + room * (((b.id * 13) % 5) / 4);
        topLength = length;
      }
    }
    // En üstteki yatık kitabın üst kapağı hafifçe görünür.
    final top = topBook;
    if (top != null && depthOf != null && gap == null) {
      final d = depthOf!(
        shelfIndex,
        x + topLeft,
        topLength,
        bottom,
        depthPx: topLength * 0.3,
      );
      if (d != null && d.seesTop) {
        final up = -d.tl.dy;
        children.insert(
          0,
          Positioned(
            left: topLeft,
            bottom: bottom,
            width: topLength,
            height: up,
            child: IgnorePointer(
              child: LyingTop(book: top, depth: d),
            ),
          ),
        );
      }
    }
    return SizedBox(
      width: pad + width + _gap,
      height: slotHeight,
      child: Stack(clipBehavior: Clip.none, children: children),
    );
  }
}

/// Bırakılmış, yeni yerinde çizilmeyi bekleyen kitap. Kayıt bitene kadar
/// birkaç kare eski yerinde çizilir; düşüşü orada harcanmasın, yeni yerinde
/// başlasın diye kitabın kaydı bırakılan yerle karşılaştırılır.
class _Dropped {
  const _Dropped({
    required this.global,
    required this.shelf,
    this.x,
    this.below,
    this.bottom,
  });

  /// Bırakıldığı nokta (ekran): dik kitabın ortası.
  final Offset global;
  final int shelf;

  /// Raftaki yeri; yığında üstteyse null.
  final double? x;

  /// Kaydedilecek `stackedOn`.
  final int? below;

  /// Yatık kitabın düşeceği yükseklik.
  final double? bottom;

  static final waiting = <int, _Dropped>{};

  bool _arrived(Book b) =>
      b.shelf == shelf &&
      b.stackedOn == below &&
      (x == null || ((b.shelfX ?? double.infinity) - x!).abs() < 0.01);

  /// Kitap henüz eski yerinde: görünmez.
  static bool pendingElsewhere(Book b) {
    final d = waiting[b.id];
    return d != null && !d._arrived(b);
  }

  /// Kitap yeni yerine geldiyse bırakılışını alır (bir kez).
  static _Dropped? take(Book b) =>
      waiting[b.id]?._arrived(b) ?? false ? waiting.remove(b.id) : null;
}

/// Yer çekimi (px/sn²). Raftaki kitabın boyuna göre gerçeğinin biraz altında:
/// düşüş gözle izlenebilsin.
const _gravity = 7000.0;

/// [distance] kadar düşmenin süresi: yükseklikle değil karekökü ile artar.
Duration _fallTime(double distance) => Duration(
  milliseconds: (1000 * math.sqrt(2 * distance.abs() / _gravity)).round().clamp(
    60,
    600,
  ),
);

/// Durgun hâlden serbest düşüş: yol zamanın karesiyle artar.
double _fallen(double t) => t * t;

/// Dik duran kitabın devrilmesi: dengesi bozulunca ağırdan başlar, yattıkça
/// hızlanır, dayanağa değince olduğu yerde durur.
double _toppled(double t) {
  const k = 2.6;
  double sinh(double x) => (math.exp(x) - math.exp(-x)) / 2;
  return sinh(k * t) / sinh(k);
}

/// Yığındaki kitabın yeri. Altındaki kitap alınınca (kitap aşağı inince)
/// yerine yer çekimiyle düşer ve sekmeden oturur.
class _Falling extends StatefulWidget {
  const _Falling({
    super.key,
    required this.book,
    required this.shelf,
    required this.bottom,
    required this.left,
    this.still = false,
    required this.child,
  });

  final bool still;
  final Book book;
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
  late final _controller = AnimationController(vsync: this);
  double _from = 0;
  bool _started = false;

  // MediaQuery'ye bakıldığından initState'te değil.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final drop = _Dropped.take(widget.book)?.bottom;
    if (drop != null) return _fall(drop);
    final last = _Falling._last[widget.book.id];
    if (last != null && last.$1 == widget.shelf) _fall(last.$2);
  }

  @override
  void didUpdateWidget(_Falling old) {
    super.didUpdateWidget(old);
    final drop = _Dropped.take(widget.book)?.bottom;
    if (drop != null) return _fall(drop);
    if (old.bottom != widget.bottom) _fall(_current(old.bottom));
  }

  double _current(double oldBottom) => _controller.isAnimating
      ? _from + (oldBottom - _from) * _progress(oldBottom)
      : oldBottom;

  /// Düşerken yer çekimi; kalkarken (kitap geri gelince, araya yer açılınca)
  /// yumuşak.
  double _progress(double bottom) => _from > bottom
      ? _fallen(_controller.value)
      : Curves.easeOutCubic.transform(_controller.value);

  void _fall(double from) {
    if (widget.still || (from - widget.bottom).abs() < 0.5) return;
    _from = from;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    _controller.duration = from > widget.bottom
        ? _fallTime(from - widget.bottom)
        : const Duration(milliseconds: 260);
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _Falling._last[widget.book.id] = (widget.shelf, widget.bottom);
    // Positioned yığının doğrudan çocuğu olmalı: düşüş kaydırmayla.
    return Positioned(
      left: widget.left,
      bottom: widget.bottom,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = _controller.isAnimating ? _progress(widget.bottom) : 1.0;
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
    this.decor,
    this.depth,
  });

  final Book book;

  /// Hafif perspektif kabuğu (yalnız odadaki rafta, dik kitapta).
  final ShelfDepth? depth;

  /// Süs: sırt yerine bu çizilir, dokununca açılmaz.
  final ShelfDecorSpec? decor;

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

  /// Tutulan noktayı kitaba göre saklar; kitap elde oradan taşınır.
  void _hold(BuildContext context, Offset global) {
    final box = context.findRenderObject()! as RenderBox;
    final local = box.globalToLocal(global);
    final Offset point;
    if (lying) {
      point = rotated(local - box.size.center(Offset.zero), math.pi / 2);
    } else {
      point = local - Offset(width / 2, box.size.height - height / 2);
    }
    // Parmağın raf tabanından yüksekliği: kitap alt köşesi üstünde döner.
    final pivot = box.localToGlobal(
      Offset(angle >= 0 ? 0 : width, box.size.height),
    );
    _gripScale = _screenScale(box);
    _grip = DragGrip(
      point: point,
      size: Size(width, height),
      angle: lying ? -math.pi / 2 : -angle,
      fingerUp: (pivot.dy - global.dy) / _gripScale,
    );
    _dragLying.value = _grip!.startsLying;
  }

  @override
  Widget build(BuildContext context) {
    // Dik kitapta dokunma alanı üstündeki boşluğu da kapsar (ince sırtlara
    // kolay dokunulsun). Eğik kitapta alan kitapla birlikte döner; üstü de
    // dönerse komşularının üstüne taşar, uzun basış yanlış kitaba gider.
    // Bu yüzden eğik kitapta alan yalnız kitabın kendisi.
    final areaHeight = angle.abs() > 0.03
        ? math.min(slotHeight, height + 6)
        : slotHeight;
    Widget spine({double elevation = 2}) =>
        decor?.builder(elevation) ??
        ShelfSpine(
          book: book,
          width: width,
          height: height,
          elevation: elevation,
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
      dragAnchorStrategy: (_, context, global) {
        _hold(context, global);
        return Offset.zero;
      },
      feedback: Builder(
        builder: (context) {
          final dragged = DraggedBook(
            key: const ValueKey('drag_book'),
            grip: _grip!,
            lying: _dragLying,
            tilt: -_Posed.dragAngle,
            child: spine(elevation: 12),
          );
          // Küçültülmüş rafta (oda) elde tutulan kitap da o ölçekte.
          return _gripScale == 1
              ? dragged
              : Transform.scale(
                  scale: _gripScale,
                  alignment: Alignment.topLeft,
                  child: dragged,
                );
        },
      ),
      childWhenDragging: area(
        Opacity(opacity: 0.25, child: spine(elevation: 0)),
      ),
      // Kendi bağlamı: ölçülen yer kitabın dönüşünü de içerir.
      child: Builder(
        builder: (context) => GestureDetector(
          key: ValueKey('shelf_book_${book.id}'),
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (decor != null) return;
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
            final k = _screenScale(box);
            onOpen(
              book,
              Rect.fromCenter(
                center: center,
                width: width * k,
                height: height * k,
              ),
              -angle,
            );
          },
          child: area(
            decor != null
                ? spine()
                : _SearchDim(
                    book: book,
                    lying: lying,
                    child: depth == null || lying
                        ? spine()
                        : ShelfDepthSkin(
                            book: book,
                            depth: depth!,
                            width: width,
                            height: height,
                            child: spine(),
                          ),
                  ),
          ),
        ),
      ),
    );
    // Bırakıldı, kaydı bekleniyor: eski yerinde görünmez.
    final waiting = _Dropped.pendingElsewhere(book);
    // Aramada uymayan soluk kitap dokunuşu tutmaz: altındaki ya da yanındaki
    // bulunan kitap açılır.
    final guarded = decor != null
        ? draggable
        : _SearchGuard(book: book, child: draggable);
    if (lying) return Opacity(opacity: waiting ? 0 : 1, child: guarded);
    // Dönüş, Positioned'ın doğrudan çocuğu olmalı: araya giren kutu kendi
    // (dönmemiş) sınırı dışındaki dokunuşu kitaba ulaştırmaz.
    return _Posed(
      book: book,
      angle: angle,
      pivot: width,
      height: areaHeight,
      bookHeight: height,
      child: Opacity(opacity: hidden || waiting ? 0 : 1, child: guarded),
    );
  }
}

/// Dik kitabın duruşu. Duruşu değişince (yanındaki kitap alınınca ya da
/// eklenince) o yana devrilir: yer çekimiyle hızlanarak döner, dayanağa
/// değince sekmeden durur. Rafa bırakılan kitap önce bırakıldığı yerden
/// düşer, sonra devrilir.
class _Posed extends StatefulWidget {
  const _Posed({
    required this.book,
    required this.angle,
    required this.pivot,
    required this.height,
    required this.bookHeight,
    required this.child,
  });

  final Book book;
  final double angle;
  final double bookHeight;

  /// Sağa yatarken dönülen köşe: sırtın eni.
  final double pivot;
  final double height;
  final Widget child;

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
  double _fallShare = 0;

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
            : _toppleTime(travel),
      );
      _controller.forward(from: 0);
    }
  }

  /// Devrilmenin süresi (ms): uzağa yatan kitap daha uzun döner.
  static int _toppleTime(double travel) =>
      (200 + 380 * math.sqrt(travel)).round();

  /// Kitap doğruluyor mu: aynı yana daha az eğiliyor ya da dikleşiyor.
  static bool _straightening(double from, double to) =>
      to.abs() < from.abs() && (to == 0 || to.sign == from.sign);

  /// Bırakılan kitap: yeni yeri çizildikten sonra ölçülür (o tek karede
  /// görünmez), sonra düşer.
  bool _checkDrop() {
    final at = _Dropped.take(widget.book)?.global;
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
        // Raf küçültülmüşse (oda) ekran farkı raf birimine çevrilir.
        final k = _screenScale(box);
        final d = (at - bottom) / k;
        // Parmak kitabın ortasındaydı; hep yukarıdan düşer.
        final lift = -widget.bookHeight * 0.12;
        _fall = Offset(d.dx, math.min(d.dy + widget.bookHeight / 2, lift));
        _from = _Posed.dragAngle;
        _falling = true;
        // Önce düşer, rafa değince devrilir.
        final fall = _fallTime(_fall.dy);
        final total =
            fall + Duration(milliseconds: _toppleTime(widget.angle.abs()));
        _fallShare = fall.inMicroseconds / total.inMicroseconds;
        _controller.duration = total;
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
        // Yer çekimi dikeyde hızlandırır, yana kayma sabit hızda.
        offset = Offset(_fall.dx * (1 - u), _fall.dy * (1 - _fallen(u)));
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
    return (offset, from + travel * _toppled(v));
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

/// Rafta arama açıkken aramaya uymayan kitap soluklaşır, uyanın çevresinde
/// sarı çerçeve belirir (henüz bir şey yazılmadıysa çerçeve yok).
/// Aramada uymayan kitap dokunuşları kabul etmez.
class _SearchGuard extends ConsumerWidget {
  const _SearchGuard({required this.book, required this.child});

  final Book book;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(shelfQueryProvider);
    final dim = query != null && !shelfSearchMatches(book, query);
    return IgnorePointer(ignoring: dim, child: child);
  }
}

class _SearchDim extends ConsumerWidget {
  const _SearchDim({
    required this.book,
    required this.lying,
    required this.child,
  });

  final Book book;

  /// Yatık kitaplar birbirine değer: çerçeve dışa taşarsa üstteki örter,
  /// bu yüzden onlarda içeriden çizilir.
  final bool lying;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(shelfQueryProvider);
    final matches = query != null && shelfSearchMatches(book, query);
    final dim = query != null && !matches;
    final found = matches && query.trim().isNotEmpty;
    return AnimatedOpacity(
      opacity: dim ? 0.2 : 1,
      duration: const Duration(milliseconds: 200),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(2),
          border: Border.all(
            color: Colors.amber.withValues(alpha: found ? 1 : 0),
            width: 2,
            strokeAlign: lying
                ? BorderSide.strokeAlignInside
                : BorderSide.strokeAlignOutside,
          ),
        ),
        child: child,
      ),
    );
  }
}
