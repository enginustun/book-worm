import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';

/// Stand modunun nasıl kullanılacağını anlatan pencere: telefonun sabit
/// olması gerektiği uyarısı ve döngüyle oynayan kısa bir gösterim (sayfa
/// çevrilir, el çekilir, çekim yapılır). "Başla" true döner.
Future<bool> showStandIntro(BuildContext context) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const StandIntro(),
  );
  return ok ?? false;
}

class StandIntro extends StatelessWidget {
  const StandIntro({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final steps = [
      l10n.standIntroStep1,
      l10n.standIntroStep2,
      l10n.standIntroStep3,
      l10n.standIntroStep4,
    ];
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.standIntroTitle,
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: theme.colorScheme.onErrorContainer,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.standIntroWarning,
                      style: TextStyle(
                        color: theme.colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const AspectRatio(aspectRatio: 1.4, child: StandTutorial()),
            const SizedBox(height: 16),
            for (var i = 0; i < steps.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 12,
                      child: Text(
                        '${i + 1}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(steps[i])),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            FilledButton(
              key: const ValueKey('stand_intro_start'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.standIntroStart),
            ),
          ],
        ),
      ),
    );
  }
}

/// Döngüyle oynayan gösterim: üstte sabit telefon, altta açık kitap; sağ
/// sayfa elle çevrilir, el çerçeveden çıkar, kısa bekleme ve çekim
/// parlaması.
class StandTutorial extends StatefulWidget {
  const StandTutorial({super.key});

  @override
  State<StandTutorial> createState() => _StandTutorialState();
}

class _StandTutorialState extends State<StandTutorial>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  );

  @override
  void initState() {
    super.initState();
    // Azaltılmış hareket açıksa gösterim durur, tek kare çizilir.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.of(context).disableAnimations) {
        _controller.value = 0.55;
      } else {
        _controller.repeat();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: AppLocalizations.of(context).standIntroAnimation,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, _) => CustomPaint(
          painter: StandTutorialPainter(
            t: _controller.value,
            ink: scheme.onSurface,
            accent: const Color(0xFF5DCAA5),
          ),
        ),
      ),
    );
  }
}

/// [t] 0-1 döngü konumu:
/// 0,00-0,15 el gelir, 0,15-0,45 sayfayı çevirir, 0,45-0,60 el çıkar,
/// 0,60-0,85 sabit bekleme (halka dolar), 0,85-0,92 çekim parlaması.
class StandTutorialPainter extends CustomPainter {
  StandTutorialPainter({
    required this.t,
    required this.ink,
    required this.accent,
  });

  final double t;
  final Color ink;
  final Color accent;

  static double _seg(double t, double a, double b) =>
      ((t - a) / (b - a)).clamp(0.0, 1.0);

  static double _ease(double x) => x * x * (3 - 2 * x);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = ink.withValues(alpha: 0.8);
    final faint = Paint()
      ..strokeWidth = 2
      ..color = ink.withValues(alpha: 0.25);

    // Stand: dikey direk ve kol, ucunda telefon.
    final phone = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.11),
      width: w * 0.22,
      height: h * 0.1,
    );
    canvas.drawLine(Offset(w * 0.9, h * 0.95), Offset(w * 0.9, h * 0.08), line);
    canvas.drawLine(Offset(w * 0.9, h * 0.11), phone.centerRight, line);
    canvas.drawRRect(
      RRect.fromRectAndRadius(phone, const Radius.circular(6)),
      Paint()..color = ink.withValues(alpha: 0.85),
    );
    // Görüş alanı.
    final book = Rect.fromLTRB(w * 0.14, h * 0.42, w * 0.86, h * 0.9);
    final view = Path()
      ..moveTo(phone.left + 6, phone.bottom)
      ..lineTo(book.left - 8, book.top - 8)
      ..lineTo(book.right + 8, book.top - 8)
      ..lineTo(phone.right - 6, phone.bottom)
      ..close();
    canvas.drawPath(view, Paint()..color = accent.withValues(alpha: 0.12));

    // Kitap: iki sayfa ve satırlar.
    final gutter = book.center.dx;
    final pageFill = Paint()..color = ink.withValues(alpha: 0.06);
    canvas.drawRect(book, pageFill);
    canvas.drawRect(book, line);
    canvas.drawLine(
      Offset(gutter, book.top),
      Offset(gutter, book.bottom),
      line,
    );
    void lines(double left, double right, {double alpha = 1}) {
      final p = Paint()
        ..strokeWidth = 2
        ..color = ink.withValues(alpha: 0.25 * alpha);
      for (var y = book.top + 12; y < book.bottom - 8; y += 9) {
        canvas.drawLine(Offset(left + 8, y), Offset(right - 8, y), p);
      }
    }

    lines(book.left, gutter);
    lines(gutter, book.right);

    // Çevrilen sayfa: cilt çevresinde sağdan sola döner (yatay ölçek).
    final turn = _ease(_seg(t, 0.15, 0.45));
    final angle = turn * math.pi;
    final half = book.width / 2;
    final edgeX = gutter + math.cos(angle) * half;
    if (turn > 0 && turn < 1) {
      final rect = Rect.fromLTRB(
        math.min(gutter, edgeX),
        book.top - math.sin(angle) * 10,
        math.max(gutter, edgeX),
        book.bottom - math.sin(angle) * 4,
      );
      canvas.drawRect(
        rect,
        Paint()..color = Color.lerp(ink, Colors.white, 0.85)!,
      );
      canvas.drawRect(rect, line);
    }
    canvas.drawLine(
      Offset(gutter, book.top),
      Offset(gutter, book.bottom),
      faint,
    );

    // El: sağ alttan gelir, sayfa kenarını tutup sola götürür, aşağı çıkar.
    final rest = Offset(w * 1.1, h * 1.15);
    final grab = Offset(book.right - 10, book.center.dy + 30);
    Offset hand;
    if (t < 0.15) {
      hand = Offset.lerp(rest, grab, _ease(_seg(t, 0, 0.15)))!;
    } else if (t < 0.45) {
      hand = Offset(edgeX, book.center.dy + 30 - math.sin(angle) * 20);
    } else if (t < 0.6) {
      final from = Offset(book.left + 10, book.center.dy + 30);
      hand = Offset.lerp(
        from,
        Offset(-w * 0.1, h * 1.15),
        _ease(_seg(t, 0.45, 0.6)),
      )!;
    } else {
      hand = rest;
    }
    if (t < 0.6) _drawHand(canvas, hand, w * 0.09);

    // Sabit bekleme: telefonun yanında dolan halka; sonra parlama ve onay.
    final wait = _seg(t, 0.6, 0.85);
    final ring = Rect.fromCircle(
      center: Offset(phone.left - 18, phone.center.dy),
      radius: 10,
    );
    if (wait > 0 && t < 0.85) {
      canvas.drawArc(
        ring,
        -math.pi / 2,
        wait * 2 * math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = accent,
      );
    }
    final flash = _seg(t, 0.85, 0.92);
    if (flash > 0 && flash < 1) {
      canvas.drawRect(
        book.inflate(4),
        Paint()..color = Colors.white.withValues(alpha: 0.7 * (1 - flash)),
      );
    }
    if (t >= 0.85) {
      canvas.drawCircle(ring.center, 10, Paint()..color = accent);
      final check = Path()
        ..moveTo(ring.center.dx - 5, ring.center.dy)
        ..lineTo(ring.center.dx - 1, ring.center.dy + 4)
        ..lineTo(ring.center.dx + 5, ring.center.dy - 4);
      canvas.drawPath(
        check,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = Colors.white,
      );
    }
  }

  /// Basit el: avuç ve dört parmak, başparmak.
  void _drawHand(Canvas canvas, Offset at, double r) {
    final skin = Paint()..color = const Color(0xFFE0A878);
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = const Color(0xFF8A5A3A);
    final palm = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: at.translate(r * 0.4, r * 0.9),
        width: r * 1.6,
        height: r * 1.5,
      ),
      Radius.circular(r * 0.5),
    );
    for (var i = 0; i < 4; i++) {
      final finger = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          at.dx - r * 0.35 + i * r * 0.4,
          at.dy - r * 0.2 + (i == 0 || i == 3 ? r * 0.15 : 0),
          r * 0.34,
          r * 0.9,
        ),
        Radius.circular(r * 0.17),
      );
      canvas.drawRRect(finger, skin);
      canvas.drawRRect(finger, edge);
    }
    canvas.drawRRect(palm, skin);
    canvas.drawRRect(palm, edge);
  }

  @override
  bool shouldRepaint(StandTutorialPainter old) =>
      old.t != t || old.ink != ink || old.accent != accent;
}
