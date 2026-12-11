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
import '../../widgets/swipe_to_delete.dart';

const _plank = 16.0;
const _gap = 3.0;
const _sidePadding = 14.0;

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

/// Gerçek kitaplık görünümü: kitaplar sırtları dışarıda, ahşap raflarda.
/// Basılı tutup sürükleyerek başka rafa ya da sıraya taşınır.
class BookshelfView extends ConsumerStatefulWidget {
  const BookshelfView({super.key, required this.books});

  final List<Book> books;

  @override
  ConsumerState<BookshelfView> createState() => _BookshelfViewState();
}

class _BookshelfViewState extends ConsumerState<BookshelfView> {
  /// Sürüklenen kitabın düşeceği yer: (raf, sıra).
  (int, int)? _hover;

  /// Öne getirilmiş kitap: rafta yeri boş görünür.
  int? _openId;

  /// Kitapların en yüksek boyu; rafın yüksekliğinden çıkar.
  double _bookMax = 200;

  double _height(Book b) => shelfBookHeight(b, _bookMax);

  /// Sırtın oranı korunur: en = boy × oran.
  double _spineWidth(Book b) => _height(b) * spineAspect(ref, b);

  /// Raf kaldırılınca artar: kaydırılan rafın anahtarı başka rafa geçmesin.
  int _generation = 0;

  Future<void> _saveShelves(ShelfLayout layout) async {
    await ref.read(databaseProvider).saveShelfLayout(layout);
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

  ShelfLayout _layout(double capacity) => arrangeShelves(
    widget.books,
    shelfCount: ref.watch(settingsProvider.select((s) => s.shelfCount)),
    capacity: capacity,
    spineWidth: _spineWidth,
  );

  Future<void> _drop(ShelfLayout layout, int bookId, int shelf, int index) {
    setState(() => _hover = null);
    return ref
        .read(databaseProvider)
        .saveShelfLayout(
          moveBook(layout, bookId, toShelf: shelf, toIndex: index),
        );
  }

  /// Raftaki x konumuna göre sıra: kitapların ortası geçildikçe artar.
  int _indexAt(List<Book> shelf, double x) {
    var left = _sidePadding;
    for (var i = 0; i < shelf.length; i++) {
      final w = _spineWidth(shelf[i]);
      if (x < left + w / 2) return i;
      left += w + _gap;
    }
    return shelf.length;
  }

  @override
  Widget build(BuildContext context) {
    final byId = {for (final b in widget.books) b.id: b};
    return LayoutBuilder(
      builder: (context, box) {
        final capacity = box.maxWidth - 2 * _sidePadding;
        final shelfHeight = box.maxHeight.isFinite
            ? box.maxHeight / _shelvesOnScreen
            : 300.0;
        _bookMax = shelfHeight - _plank - 18;
        final layout = _layout(capacity);
        return DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF3B2A20), Color(0xFF2A1D16)],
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
              final shelf = [for (final id in layout[s]) ?byId[id]];
              final removable = shelf.isEmpty && layout.length > 1;
              final view = _Shelf(
                key: ValueKey('shelf_$s'),
                books: shelf,
                onRemove: removable ? () => _confirmRemove(layout, s) : null,
                height: shelfHeight,
                bookHeight: _height,
                hiddenId: _openId,
                onOpen: _open,
                hoverIndex: _hover?.$1 == s ? _hover!.$2 : null,
                spineWidth: _spineWidth,
                onHover: (x) {
                  final i = _indexAt(shelf, x);
                  if (_hover != (s, i)) setState(() => _hover = (s, i));
                },
                onLeave: () {
                  if (_hover?.$1 == s) setState(() => _hover = null);
                },
                onDrop: (id, x) => _drop(layout, id, s, _indexAt(shelf, x)),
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

class _Shelf extends StatelessWidget {
  const _Shelf({
    super.key,
    required this.books,
    this.onRemove,
    required this.height,
    required this.bookHeight,
    required this.hiddenId,
    required this.onOpen,
    required this.hoverIndex,
    required this.spineWidth,
    required this.onHover,
    required this.onLeave,
    required this.onDrop,
  });

  final List<Book> books;

  /// Boş ve kaldırılabilir rafta: basılı tutunca çağrılır.
  final VoidCallback? onRemove;
  final double height;
  final double Function(Book) bookHeight;
  final int? hiddenId;
  final void Function(Book, Rect) onOpen;
  final int? hoverIndex;
  final double Function(Book) spineWidth;
  final ValueChanged<double> onHover;
  final VoidCallback onLeave;
  final void Function(int bookId, double x) onDrop;

  @override
  Widget build(BuildContext context) {
    final marker = Container(
      width: 4,
      height: height * 0.6,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(
        color: Colors.amber.shade300,
        borderRadius: BorderRadius.circular(2),
      ),
    );
    return SizedBox(
      height: height,
      child: DragTarget<int>(
        onMove: (d) {
          final box = context.findRenderObject() as RenderBox?;
          if (box != null) onHover(box.globalToLocal(d.offset).dx);
        },
        onLeave: (_) => onLeave(),
        onAcceptWithDetails: (d) {
          final box = context.findRenderObject() as RenderBox?;
          onDrop(d.data, box?.globalToLocal(d.offset).dx ?? 0);
        },
        builder: (context, _, _) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onLongPress: onRemove,
          child: Stack(
            children: [
              // Rafın arka duvarında hafif gölge.
              Positioned.fill(
                bottom: _plank,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x33000000), Color(0x00000000)],
                      stops: [0, 0.25],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: _plank,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  // Boş raf kaydırılınca kaldırılsın; raf kendisi kaymasın.
                  physics: books.isEmpty
                      ? const NeverScrollableScrollPhysics()
                      : null,
                  padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < books.length; i++) ...[
                        if (hoverIndex == i) marker,
                        Opacity(
                          opacity: books[i].id == hiddenId ? 0 : 1,
                          child: _ShelfBook(
                            book: books[i],
                            width: spineWidth(books[i]),
                            height: bookHeight(books[i]),
                            slotHeight: height - _plank,
                            onOpen: onOpen,
                          ),
                        ),
                      ],
                      if (hoverIndex == books.length) marker,
                      // Boş rafa da bırakılabilsin.
                      SizedBox(height: height * 0.4),
                    ],
                  ),
                ),
              ),
              const Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: _plank,
                child: _Plank(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Plank extends StatelessWidget {
  const _Plank();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFA47551), Color(0xFF7A5234), Color(0xFF5A3A24)],
        stops: [0, 0.35, 1],
      ),
      boxShadow: [
        BoxShadow(
          color: Color(0x88000000),
          blurRadius: 8,
          offset: Offset(0, 5),
        ),
      ],
    ),
  );
}

class _ShelfBook extends StatelessWidget {
  const _ShelfBook({
    required this.book,
    required this.width,
    required this.height,
    required this.slotHeight,
    required this.onOpen,
  });

  final Book book;
  final double width;
  final double height;

  /// Dokunma alanı: kitabın üstündeki boşluk ve sağdaki aralık da kitaba
  /// aittir, ince sırtlara da kolay dokunulsun.
  final double slotHeight;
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
    Widget slot(Widget child) => SizedBox(
      width: width + _gap,
      height: slotHeight,
      child: Align(alignment: Alignment.bottomLeft, child: child),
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
          final origin = box.localToGlobal(Offset(0, slotHeight - height));
          onOpen(book, origin & Size(width, height));
        },
        child: slot(spine()),
      ),
    );
  }
}
