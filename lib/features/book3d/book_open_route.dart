import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../widgets/book_cover.dart';
import 'book3d.dart';
import 'book_box.dart';

/// Okumaya geçerken kitabın açılışı: kitap ekrandaki yerinden ekranı
/// kaplayacak kadar yaklaşır, ön kapağı sırtının üstünde açılır ve altından
/// okuma ekranı görünür. Geri dönünce tersine: kapak kapanır, kitap yerine
/// küçülür.
class BookOpening {
  const BookOpening({required this.book, required this.from});

  final Book book;

  /// Kitabın ön yüzünün ekrandaki yeri (başlangıç).
  final Rect from;
}

/// Dönen kitaptan okumaya geçiş: kitap önce ön yüzüne döner, sonra
/// ön kapağın ekrandaki yerinden açılarak okuma ekranı gelir. [bookKey]
/// kitabın alanını taşıyan kutu (kitap ortasında, [height] boyunda).
Future<void> openBookForReading(
  BuildContext context,
  WidgetRef ref, {
  required Book book,
  required SpinController spin,
  required GlobalKey bookKey,
  required double height,
}) async {
  spin.show(BookFace.front);
  await Future<void>.delayed(const Duration(milliseconds: 380));
  if (!context.mounted) return;
  BookOpening? opening;
  final box = bookKey.currentContext?.findRenderObject() as RenderBox?;
  if (box != null && box.attached) {
    final size = bookSizeOf(ref, book, height: height);
    opening = BookOpening(
      book: book,
      from: Rect.fromCenter(
        center: box.localToGlobal(box.size.center(Offset.zero)),
        width: size.width,
        height: size.height,
      ),
    );
  }
  await GoRouter.of(context).push('/read/${book.id}', extra: opening);
}

/// `/read` rotasının sayfası: [extra] bir [BookOpening] ise kitap açılır,
/// değilse olağan geçiş.
Page<void> readerPage(GoRouterState state, Widget child) {
  final opening = state.extra;
  if (opening is! BookOpening) {
    return MaterialPage<void>(key: state.pageKey, child: child);
  }
  return BookOpenPage(key: state.pageKey, opening: opening, child: child);
}

class BookOpenPage extends Page<void> {
  const BookOpenPage({super.key, required this.opening, required this.child});

  final BookOpening opening;
  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) => _BookOpenRoute(this);
}

/// Kitap açılan rota. iOS'taki gibi soldan kaydırınca geri gidilir: parmak
/// ilerledikçe kapak kapanır, bırakınca yarıyı geçtiyse kitap yerine döner.
class _BookOpenRoute extends PageRoute<void> {
  _BookOpenRoute(BookOpenPage page) : super(settings: page);

  BookOpenPage get _page => settings as BookOpenPage;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 1100);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 750);

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> a,
    Animation<double> b,
  ) => _page.child;

  bool _dragging = false;

  void _dragStart() {
    _dragging = true;
    navigator?.didStartUserGesture();
  }

  void _dragUpdate(DragUpdateDetails d, double width) {
    if (_dragging) controller!.value -= d.primaryDelta! / width;
  }

  void _dragEnd(double velocity) {
    if (!_dragging) return;
    _dragging = false;
    final c = controller!;
    final back = velocity > 600 || (velocity > -600 && c.value < 0.6);
    if (back) {
      navigator?.pop();
    } else {
      c.forward();
    }
    // Animasyon bitince kullanıcı hareketi biter (geçiş sırasında rota
    // dokunmaları yok sayar).
    if (c.isAnimating) {
      late AnimationStatusListener l;
      l = (status) {
        if (status == AnimationStatus.completed ||
            status == AnimationStatus.dismissed) {
          navigator?.didStopUserGesture();
          c.removeStatusListener(l);
        }
      };
      c.addStatusListener(l);
    } else {
      navigator?.didStopUserGesture();
    }
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final width = MediaQuery.sizeOf(context).width;
    return Stack(
      fit: StackFit.expand,
      children: [
        BookOpenTransition(
          animation: animation,
          opening: _page.opening,
          child: child,
        ),
        // Soldan geri kaydırma alanı.
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: 20 + MediaQuery.paddingOf(context).left,
          child: GestureDetector(
            key: const ValueKey('book_close_edge'),
            behavior: HitTestBehavior.translucent,
            onHorizontalDragStart: isCurrent ? (_) => _dragStart() : null,
            onHorizontalDragUpdate: (d) => _dragUpdate(d, width),
            onHorizontalDragEnd: (d) => _dragEnd(d.velocity.pixelsPerSecond.dx),
            onHorizontalDragCancel: () => _dragEnd(0),
          ),
        ),
      ],
    );
  }
}

class BookOpenTransition extends StatelessWidget {
  const BookOpenTransition({
    super.key,
    required this.animation,
    required this.opening,
    required this.child,
  });

  final Animation<double> animation;
  final BookOpening opening;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final t = animation.value;
        // Yaklaşma, sonra kapağın açılması (biraz üst üste).
        final approach = Curves.easeInOutCubic.transform(
          (t / 0.5).clamp(0.0, 1.0),
        );
        final open = Curves.easeInOutSine.transform(
          ((t - 0.42) / 0.58).clamp(0.0, 1.0),
        );
        final full = Offset.zero & box.biggest;
        final rect = Rect.lerp(opening.from, full, approach)!;
        // Kapağın açısı: 0 kapalı, π/2'yi geçince kapak görünmez olur.
        final angle = open * math.pi * 0.62;
        return Stack(
          fit: StackFit.expand,
          children: [
            // Okuma ekranı kitabın içi: kitap ekranı kaplayınca görünür.
            Opacity(
              opacity: ((approach - 0.85) / 0.15).clamp(0.0, 1.0),
              child: child,
            ),
            // Kapak açılırken sayfaya düşen gölge.
            if (open > 0 && open < 1)
              IgnorePointer(
                child: ColoredBox(
                  color: Colors.black.withValues(
                    alpha: 0.35 * math.sin(open * math.pi),
                  ),
                ),
              ),
            if (open < 1)
              Positioned.fromRect(
                rect: rect,
                child: IgnorePointer(
                  child: Transform(
                    alignment: Alignment.centerLeft,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0009)
                      ..rotateY(angle),
                    // Doksan dereceyi geçince kapağın içi (düz karton) görünür.
                    child: angle > math.pi / 2
                        ? const ColoredBox(color: Color(0xFFE9E2D0))
                        : Stack(
                            fit: StackFit.expand,
                            children: [
                              BookCover(
                                path: opening.book.coverPath,
                                title: opening.book.title,
                                borderRadius: 6 * (1 - approach),
                              ),
                              // Açıldıkça kapak ışıktan uzaklaşır.
                              ColoredBox(
                                color: Colors.black.withValues(
                                  alpha: 0.45 * open,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}
