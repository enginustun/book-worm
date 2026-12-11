import 'dart:ui' show lerpDouble;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/book_meta.dart';
import '../book3d/book3d.dart';
import '../book3d/book_box.dart';

/// Raftaki kitabı öne getirir: kitap rafındaki yerinden ([from], ekran
/// koordinatı) ekranın üst yarısına uçar, sırttan kapağa döner; altında
/// listedeki ayrıntılar. Kapanınca sırtı dönük rafına geri uçar.
Future<void> showShelfBook(BuildContext context, Book book, Rect from) =>
    Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        opaque: false,
        transitionDuration: const Duration(milliseconds: 650),
        reverseTransitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, anim, _) =>
            ShelfBookPreview(book: book, from: from, animation: anim),
      ),
    );

class ShelfBookPreview extends StatefulWidget {
  const ShelfBookPreview({
    super.key,
    required this.book,
    required this.from,
    required this.animation,
  });

  final Book book;
  final Rect from;
  final Animation<double> animation;

  @override
  State<ShelfBookPreview> createState() => _ShelfBookPreviewState();
}

class _ShelfBookPreviewState extends State<ShelfBookPreview> {
  final _spin = SpinController();

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  void _close() {
    // Rafa sırtı dönük girsin.
    _spin.show(BookFace.spine);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    final screen = media.size;
    final top = media.padding.top + kToolbarHeight;
    // Kitabın alanı: üstte ekranın yaklaşık yarısı.
    final stageHeight = screen.height * 0.48;
    final bookHeight = stageHeight * 0.78;
    final target = Offset(screen.width / 2, top + stageHeight / 2);
    final fly = CurvedAnimation(
      parent: widget.animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final fade = CurvedAnimation(
      parent: widget.animation,
      curve: const Interval(0.35, 1, curve: Curves.easeOut),
      reverseCurve: const Interval(0, 0.5, curve: Curves.easeIn),
    );
    final book = SpinningBook(
      book: widget.book,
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
            child: SizedBox(
              width: screen.width,
              height: stageHeight,
              child: book,
            ),
            builder: (context, child) {
              final t = fly.value;
              final center = Offset.lerp(widget.from.center, target, t)!;
              final scale = lerpDouble(widget.from.height / bookHeight, 1, t)!;
              return Positioned(
                left: center.dx - screen.width / 2,
                top: center.dy - stageHeight / 2,
                child: Transform.scale(scale: scale, child: child),
              );
            },
          ),
          // Başlık ve ayrıntılar.
          Positioned(
            left: 0,
            right: 0,
            top: top + stageHeight,
            bottom: 0,
            child: FadeTransition(
              opacity: fade,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(0, 0.08),
                  end: Offset.zero,
                ).animate(fade),
                child: _Details(book: widget.book),
              ),
            ),
          ),
          Positioned(
            top: media.padding.top,
            right: 4,
            child: FadeTransition(
              opacity: fade,
              child: IconButton(
                key: const ValueKey('preview_close'),
                tooltip: l10n.close,
                color: Colors.white,
                icon: const Icon(Icons.close),
                onPressed: _close,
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

class _Details extends StatelessWidget {
  const _Details({required this.book});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 8, 28, 120),
            child: Column(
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
                const SizedBox(height: 20),
                BookMeta(book: book),
                // Raftan eklenen kitapların kapakları yoktur.
                if (book.coverPath == null || book.backCoverPath == null) ...[
                  const SizedBox(height: 16),
                  FilledButton.tonalIcon(
                    key: const ValueKey('preview_complete'),
                    onPressed: () =>
                        go('/add-book?book=${book.id}', push: true),
                    icon: const Icon(Icons.add_a_photo_outlined),
                    label: Text(
                      book.coverPath == null
                          ? l10n.completeBook
                          : l10n.addBackCoverLabel,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const ValueKey('preview_details'),
                        onPressed: () => go('/library/book/${book.id}'),
                        icon: const Icon(Icons.info_outline),
                        label: Text(l10n.bookDetails),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        key: const ValueKey('preview_read'),
                        onPressed: () => go('/read/${book.id}', push: true),
                        icon: const Icon(Icons.menu_book),
                        label: Text(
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
