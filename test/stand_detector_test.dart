import 'package:bookworm/features/scanner/stand_detector.dart';
import 'package:bookworm/features/scanner/stand_intro.dart';
import 'package:bookworm/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Düz bir kaba özet (her blok aynı parlaklık).
List<double> flat(double v) => List.filled(24 * 32, v);

/// Satır satır yazılı sayfa gibi ince özet; [shift] satırları kaydırır.
List<double> page(int shift) => normalizeSignature([
  for (var y = 0; y < 64; y++)
    for (var x = 0; x < 48; x++) ((y + shift) % 4 == 0 ? 40.0 : 200.0),
]);

void main() {
  StandDetector detector() => StandDetector(stillDiff: 7, stableFrames: 3);

  /// [n] sabit kare verir, çekim kararlarını sayar.
  int still(
    StandDetector d,
    List<double> coarse,
    List<double> fine,
    int n, {
    List<Rect> hands = const [],
  }) {
    var shots = 0;
    for (var i = 0; i < n; i++) {
      if (d.update(StandFrame(coarse: coarse, fine: fine, hands: hands))) {
        shots++;
        d.captured();
      }
    }
    return shots;
  }

  test('ilk sayfa sabitlenince bir kez çekilir', () {
    final d = detector();
    expect(still(d, flat(100), page(0), 10), 1);
    expect(d.phase, StandPhase.waiting);
  });

  test('sayfa çevrilip oturunca yeni sayfa çekilir', () {
    final d = detector();
    still(d, flat(100), page(0), 6);
    d.update(StandFrame(coarse: flat(160), fine: page(1)));
    expect(d.phase, StandPhase.moving);
    expect(still(d, flat(110), page(2), 6), 1);
  });

  test('el girip çıkınca aynı sayfa yeniden çekilmez', () {
    final d = detector();
    still(d, flat(100), page(0), 6);
    const hand = Rect.fromLTRB(0.3, 0.3, 0.6, 0.7);
    d.update(StandFrame(coarse: flat(150), fine: page(0), hands: [hand]));
    expect(still(d, flat(150), page(0), 4, hands: [hand]), 0);
    expect(d.phase, StandPhase.handInFrame);
    d.update(StandFrame(coarse: flat(100), fine: page(0)));
    expect(still(d, flat(100), page(0), 8), 0);
    expect(d.phase, StandPhase.samePage);
  });

  test('el sayfadayken sabit de olsa çekilmez', () {
    final d = detector();
    const hand = Rect.fromLTRB(0.4, 0.4, 0.7, 0.8);
    expect(still(d, flat(100), page(0), 10, hands: [hand]), 0);
  });

  test('kenarda kitabı tutan başparmak çekimi durdurmaz', () {
    expect(
      StandDetector.handCoversPage(const Rect.fromLTRB(0.45, 0.9, 0.6, 1)),
      isFalse,
    );
    expect(
      StandDetector.handCoversPage(const Rect.fromLTRB(0.3, 0.3, 0.6, 0.6)),
      isTrue,
    );
  });

  test('bulanık çekim yeniden istenince aynı sayfa yine çekilir', () {
    final d = detector();
    var shot = false;
    for (var i = 0; i < 6 && !shot; i++) {
      shot = d.update(StandFrame(coarse: flat(100), fine: page(0)));
    }
    expect(shot, isTrue);
    d.retake();
    expect(still(d, flat(100), page(0), 6), 1);
  });

  test('karede sayfa yoksa çekilmez, sonra yeniden bakılır', () {
    final d = detector();
    var shot = false;
    for (var i = 0; i < 6 && !shot; i++) {
      shot = d.update(StandFrame(coarse: flat(100), fine: page(0)));
    }
    expect(shot, isTrue);
    expect(StandDetector.looksLikePage(0), isFalse);
    d.noPage();
    expect(d.phase, StandPhase.noPage);
    // Kitap yerleşip sabitlenince çekim yine istenir.
    var again = false;
    for (var i = 0; i < 6 && !again; i++) {
      again = d.update(StandFrame(coarse: flat(100), fine: page(0)));
    }
    expect(again, isTrue);
    expect(StandDetector.looksLikePage(2), isTrue);
  });

  test('bulanıklık oturumun ortancasına göre', () {
    expect(StandDetector.isBlurry(10, []), isFalse);
    expect(StandDetector.isBlurry(10, [100, 110, 90]), isTrue);
    expect(StandDetector.isBlurry(80, [100, 110, 90]), isFalse);
  });

  test('normalleştirilmiş özet ışıktan etkilenmez', () {
    final a = normalizeSignature([10, 20, 30, 40]);
    final b = normalizeSignature([60, 80, 100, 120]);
    expect(StandDetector.meanAbsDiff(a, b), closeTo(0, 1e-9));
  });

  testWidgets('tanıtım uyarıyı gösterir, Başla true döner', (tester) async {
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await showStandIntro(context),
            child: const Text('aç'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('aç'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('sabit'), findsWidgets);
    expect(find.byType(StandTutorial), findsOneWidget);
    // Gösterim döngüde; birkaç kare oynat.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 420));
    }
    await tester.ensureVisible(find.byKey(const ValueKey('stand_intro_start')));
    await tester.tap(find.byKey(const ValueKey('stand_intro_start')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(result, isTrue);
  });
}
