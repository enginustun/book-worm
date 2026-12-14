import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/settings/app_settings.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/book_meta.dart';
import '../book3d/book3d.dart';
import '../book3d/book_box.dart';
import '../book3d/book_open_route.dart';
import '../book_detail/book_detail_screen.dart';
import '../book_detail/book_photos.dart';
import 'shelf_spine.dart';

/// Geri uçuşun süresi. Kitap bunun ilk yarısında sırtına döner, kalanında
/// raftaki görünüşüne karışarak yerine iner.
const _returnTime = Duration(milliseconds: 480);

/// Uçuşun rafa bitişik bu kadarında (konumun payı) raftaki sırt görünür.
const _blend = 0.12;

/// Geri uçuşun son bölümü: kitap artık yerinde sayılır. Raftaki kitap görünür,
/// uçan kitap onun üstünde söner; böylece arada boş kare kalmaz, alt menünün
/// arkasına giren kısmı da birden kesilmez.
const _landing = 0.2;

/// Raftaki kitabı öne getirir: kitap rafındaki yerinden ([from], ekran
/// koordinatı) ekranın üst yarısına uçar, sırttan kapağa döner; altında
/// listedeki ayrıntılar. Kapanınca sırtı dönük rafına geri uçar.
///
/// [from] kitabın döndürülmemiş dikdörtgeni (ortası kitabın ortası), [angle]
/// raftaki ekran açısı: kitap o açıdan kalkar, geri dönerken o açıya iner.
/// [onReturn] geri uçuş başlarken, [onLanding] kitap yerine inerken (raftaki
/// kitap görünsün diye) çağrılır; dönen gelecek uçuş bitince
/// tamamlanır.
Future<void> showShelfBook(
  BuildContext context,
  Book book,
  Rect from, {
  double angle = 0,
  VoidCallback? onReturn,
  VoidCallback? onLanding,
}) async {
  final route = PageRouteBuilder<void>(
    opaque: false,
    transitionDuration: const Duration(milliseconds: 650),
    reverseTransitionDuration: _returnTime,
    pageBuilder: (_, anim, _) =>
        ShelfBookPreview(book: book, from: from, angle: angle, animation: anim),
  );
  void watch(AnimationStatus s) {
    if (s == AnimationStatus.reverse) onReturn?.call();
  }

  final nav = Navigator.of(context, rootNavigator: true);
  final popped = nav.push(route);
  final animation = route.animation!..addStatusListener(watch);
  var landed = false;
  animation.addListener(() {
    if (landed ||
        animation.status == AnimationStatus.forward ||
        animation.value > _landing) {
      return;
    }
    landed = true;
    onLanding?.call();
  });
  await popped;
  await route.completed;
}

class ShelfBookPreview extends ConsumerStatefulWidget {
  const ShelfBookPreview({
    super.key,
    required this.book,
    required this.from,
    this.angle = 0,
    required this.animation,
  });

  final Book book;
  final Rect from;

  /// Kitabın raftaki ekran açısı (yan yatmışta ±π/2).
  final double angle;
  final Animation<double> animation;

  @override
  ConsumerState<ShelfBookPreview> createState() => _ShelfBookPreviewState();
}

class _ShelfBookPreviewState extends ConsumerState<ShelfBookPreview> {
  final _spin = SpinController();
  final _bookKey = GlobalKey();
  final _detailsKey = GlobalKey();

  /// İnternetten kapak takılınca önizleme yeni kapakla yenilenir.
  late Book _book = widget.book;

  /// Kapak internette aranıyor mu.
  bool _fetchingCover = false;

  /// Kapak bulunamadıysa ya da indirilemediyse düğmenin altındaki not.
  String? _coverNote;

  /// Ada ve yazara göre internette kapak arar, bulunan kapakları listeler;
  /// seçilen kapak takılır.
  Future<void> _fetchCover() async {
    if (_fetchingCover) return;
    setState(() {
      _fetchingCover = true;
      _coverNote = null;
    });
    final result = await fetchCoverOnline(context, ref, _book);
    if (!mounted) return;
    setState(() {
      _fetchingCover = false;
      _coverNote = result.note;
      if (result.book case final book?) _book = book;
    });
    if (result.book != null) _spin.show(BookFace.front);
  }

  /// Fotoğrafları yeniden çekme ya da kapağı internetten getirme.
  Future<void> _photos() async {
    final action = await showBookPhotosSheet(context, _book);
    if (!mounted) return;
    switch (action) {
      case null:
        return;
      case FetchCoverOnline():
        await _fetchCover();
      case RetakePhoto(:final photo):
        await _retake(photo);
    }
  }

  /// Fotoğrafı kamerayla yeniden çeker; önizleme o yüzüne döner.
  Future<void> _retake(BookPhoto photo) async {
    final book = await retakeBookPhoto(context, ref, _book, photo);
    if (book == null || !mounted) return;
    setState(() {
      _book = book;
      _coverNote = null;
    });
    _spin.show(switch (photo) {
      BookPhoto.front => BookFace.front,
      BookPhoto.back => BookFace.back,
      BookPhoto.spine => BookFace.spine,
    });
  }

  /// Alttaki ayrıntıların boyu: kitap üstte kalan bütün alanı kullanır.
  /// İlk karede tahmin, sonra ölçülür.
  double _detailsHeight = 300;

  void _measure() {
    final box = _detailsKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    if ((box.size.height - _detailsHeight).abs() > 1) {
      setState(() => _detailsHeight = box.size.height);
    }
  }

  late double _bookHeight;

  /// Okumaya geçiş detaydaki gibi: kitap ön yüzüne döner, oradan açılır.
  /// Önizleme altta kalır; okumadan dönünce kitap yine burada kapanır.
  void _read() {
    if (_book.scanStatus == ScanStatus.none) return;
    openBookForReading(
      context,
      ref,
      book: _book,
      spin: _spin,
      bookKey: _bookKey,
      height: _bookHeight,
    );
  }

  /// Kitap detayına geçerken kitap rafa değil detaydaki kitabın üstüne
  /// iner ve orada kaybolur.
  bool _toDetail = false;

  // Bir kez kurulur: yarıda kapatılınca uçuş bulunduğu yerden döner.
  late final _fly = CurvedAnimation(
    parent: widget.animation,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  late final _fade = CurvedAnimation(
    parent: widget.animation,
    curve: const Interval(0.35, 1, curve: Curves.easeOut),
    reverseCurve: const Interval(0, 0.5, curve: Curves.easeIn),
  );

  @override
  void dispose() {
    _fly.dispose();
    _fade.dispose();
    _spin.dispose();
    super.dispose();
  }

  void _close() {
    // Rafa sırtı dönük girsin.
    _spin.show(BookFace.spine, over: _returnTime ~/ 2);
    Navigator.of(context).pop();
  }

  void _openDetails() {
    setState(() => _toDetail = true);
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.go('/library/book/${_book.id}', extra: const FromShelfPreview());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    final screen = media.size;
    final top = media.padding.top + kToolbarHeight;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _measure();
    });
    // Kitabın alanı: üst çubuktan alttaki ayrıntılara kadar.
    final stageHeight = (screen.height - top - _detailsHeight).clamp(
      200.0,
      screen.height,
    );
    final bookHeight = _bookHeight = stageHeight * 0.86;
    final target = Offset(screen.width / 2, top + stageHeight / 2);
    final fly = _fly;
    final fade = _fade;
    // Yığında yatan kitabın yeri enine verilir.
    final lying = widget.from.width > widget.from.height;
    final shelfSize = lying ? widget.from.size.flipped : widget.from.size;
    // Perspektif sırtı büyütür: rafta tam yerine otursun diye geri alınır.
    final zoom = spineZoom(bookSizeOf(ref, _book, height: bookHeight));
    final book = SpinningBook(
      book: _book,
      height: bookHeight,
      controller: _spin,
      from: BookFace.spine,
    );
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          // Arka plan: dokununca kapanır.
          Positioned.fill(
            child: GestureDetector(
              key: const ValueKey('preview_barrier'),
              onTap: _close,
              child: FadeTransition(
                opacity: widget.animation,
                child: const ColoredBox(color: Color(0xF0000000)),
              ),
            ),
          ),
          // Uçan kitap.
          AnimatedBuilder(
            animation: fly,
            child: GestureDetector(
              // Kitaba dokununca okuma açılır.
              onTap: _read,
              child: SizedBox(
                key: _bookKey,
                width: screen.width,
                height: stageHeight,
                child: book,
              ),
            ),
            builder: (context, child) {
              final t = fly.value;
              // Kitap raftaki açısıyla çıkar, aynı açıyla döner.
              final (start, startScale) = _toDetail
                  ? (detailBookCenter(context), detailBookHeight / bookHeight)
                  : (widget.from.center, shelfSize.height / bookHeight / zoom);
              final center = Offset.lerp(start, target, t)!;
              // Büyüme üstel ve geç gider: raf küçükken (oda) kitap yolun başında
              // kocaman görünmesin; dönerken de önce küçülür, sonra rafına gider.
              final scale = startScale <= 0
                  ? 1.0
                  : startScale * math.pow(1 / startScale, t * t).toDouble();
              final turn = _toDetail ? 0.0 : widget.angle * (1 - t);
              return Positioned(
                left: center.dx - screen.width / 2,
                top: center.dy - stageHeight / 2,
                child: Opacity(
                  // Detaydaki ya da raftaki kitabın üstüne gelince söner.
                  opacity: _toDetail
                      ? (t / 0.2).clamp(0.0, 1.0)
                      : widget.animation.status == AnimationStatus.forward
                      ? 1
                      : (widget.animation.value / _landing).clamp(0.0, 1.0),
                  child: Transform.rotate(
                    angle: turn,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Transform.scale(scale: scale, child: child),
                        if (!_toDetail && t < _blend)
                          IgnorePointer(
                            child: Opacity(
                              opacity: 1 - t / _blend,
                              child: Transform.scale(
                                scale:
                                    scale *
                                    zoom *
                                    bookHeight /
                                    shelfSize.height,
                                child: ShelfSpine(
                                  key: const ValueKey('landing_spine'),
                                  book: _book,
                                  width: shelfSize.width,
                                  height: shelfSize.height,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          // Başlık ve ayrıntılar.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: FadeTransition(
              opacity: fade,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(0, 0.08),
                  end: Offset.zero,
                ).animate(fade),
                child: _Details(
                  key: _detailsKey,
                  book: _book,
                  onDetails: _openDetails,
                  onRead: _read,
                  onFetchCover: _fetchCover,
                  onRetakeCover: () => _retake(BookPhoto.front),
                  fetchingCover: _fetchingCover,
                  coverNote: _coverNote,
                ),
              ),
            ),
          ),
          Positioned(
            top: media.padding.top,
            right: 4,
            child: FadeTransition(
              opacity: fade,
              child: Row(
                children: [
                  IconButton(
                    key: const ValueKey('preview_photos'),
                    tooltip: l10n.bookPhotos,
                    color: Colors.white,
                    icon: const Icon(Icons.add_a_photo_outlined),
                    onPressed: _fetchingCover ? null : _photos,
                  ),
                  IconButton(
                    key: const ValueKey('preview_close'),
                    tooltip: l10n.close,
                    color: Colors.white,
                    icon: const Icon(Icons.close),
                    onPressed: _close,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: media.padding.top,
            left: 4,
            child: FadeTransition(
              opacity: fade,
              child: Theme(
                data: theme,
                child: Row(
                  children: [
                    for (final (face, label) in [
                      (BookFace.front, l10n.faceFront),
                      (BookFace.spine, l10n.stepSpine),
                      (BookFace.back, l10n.faceBack),
                    ])
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white70,
                        ),
                        onPressed: () => _spin.show(face),
                        child: Text(label),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Details extends ConsumerWidget {
  const _Details({
    super.key,
    required this.book,
    required this.onDetails,
    required this.onRead,
    required this.onFetchCover,
    required this.onRetakeCover,
    this.fetchingCover = false,
    this.coverNote,
  });

  final Book book;
  final VoidCallback onDetails;
  final VoidCallback onRead;

  /// Kapağı internetten getirir (yalnız kapak yoksa ve internet
  /// özellikleri açıksa görünür).
  final VoidCallback onFetchCover;

  /// Ön kapağı kamerayla yeniden çeker (bütün fotoğraflar varken görünür).
  final VoidCallback onRetakeCover;
  final bool fetchingCover;
  final String? coverNote;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final online = ref.watch(
      settingsProvider.select((s) => s.internetFeatures),
    );
    final dark = ThemeData(
      brightness: Brightness.dark,
      colorSchemeSeed: Theme.of(context).colorScheme.primary,
    );
    void go(String path, {bool push = false}) {
      final router = GoRouter.of(context);
      Navigator.of(context).pop();
      push ? router.push(path) : router.go(path);
    }

    return Theme(
      data: dark,
      child: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          return Padding(
            // Düğmeler ekranın altına yakın.
            padding: EdgeInsets.fromLTRB(
              28,
              8,
              28,
              MediaQuery.paddingOf(context).bottom + 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  book.title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (book.author.isNotEmpty)
                  Text(
                    book.author,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: Colors.white70,
                    ),
                    textAlign: TextAlign.center,
                  ),
                const SizedBox(height: 14),
                BookMeta(book: book),
                // Raftan eklenen kitapların kapakları yoktur.
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      // Eksik fotoğraf varsa tamamlama sihirbazı, yoksa
                      // kapağı yeniden çekme.
                      child:
                          book.coverPath == null || book.backCoverPath == null
                          ? FilledButton.tonalIcon(
                              key: const ValueKey('preview_complete'),
                              onPressed: () =>
                                  go('/add-book?book=${book.id}', push: true),
                              style: _compactButton,
                              icon: const Icon(Icons.add_a_photo_outlined),
                              label: _OneLine(
                                book.coverPath == null
                                    ? l10n.completeBook
                                    : l10n.addBackCoverLabel,
                              ),
                            )
                          : FilledButton.tonalIcon(
                              key: const ValueKey('preview_retake_cover'),
                              onPressed: fetchingCover ? null : onRetakeCover,
                              style: _compactButton,
                              icon: const Icon(Icons.photo_camera_outlined),
                              label: _OneLine(l10n.retakeCover),
                            ),
                    ),
                    // Ada ve yazara göre internetten (kapak varsa da
                    // yeniden getirilebilir).
                    if (online) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          key: const ValueKey('preview_fetch_cover'),
                          onPressed: fetchingCover ? null : onFetchCover,
                          style: _compactButton,
                          icon: fetchingCover
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.cloud_download_outlined),
                          label: _OneLine(l10n.fetchCover),
                        ),
                      ),
                    ],
                  ],
                ),
                if (coverNote case final note?) ...[
                  const SizedBox(height: 8),
                  Text(
                    note,
                    key: const ValueKey('preview_cover_note'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white70,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const ValueKey('preview_details'),
                        onPressed: onDetails,
                        icon: const Icon(Icons.info_outline),
                        style: _compactButton,
                        label: _OneLine(l10n.bookDetails),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        key: const ValueKey('preview_read'),
                        onPressed: book.scanStatus == ScanStatus.none
                            ? null
                            : onRead,
                        style: _compactButton,
                        icon: const Icon(Icons.menu_book),
                        label: _OneLine(
                          book.lastReadAt == null
                              ? l10n.startReading
                              : l10n.continueReading,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Yan yana iki düğme dar ekranda da tek satırda kalsın: iç boşluk az.
const _compactButton = ButtonStyle(
  padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12)),
);

/// Düğme yazısı alt satıra kaymaz; sığmazsa biraz küçülür.
class _OneLine extends StatelessWidget {
  const _OneLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(text, maxLines: 1, softWrap: false),
  );
}
