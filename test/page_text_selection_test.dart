import 'package:bookworm/features/dictionary/sentence_sheet.dart';
import 'package:bookworm/features/reader/page_text_view.dart';
import 'package:bookworm/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const lines = [
    'alpha beta gamma delta',
    'epsilon zeta eta theta',
    'iota kappa lambda mu',
  ];

  Future<String?> selectAndCopy(
    WidgetTester tester,
    Offset Function(Rect text) from,
    Offset Function(Rect text) to, {
    bool outsideTap = false,
    bool closeButton = false,
  }) async {
    String? copied;
    String? highlighted;
    final clear = ValueNotifier(0);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 80),
            child: SizedBox(
              width: 260,
              child: PageTextView(
                // Her satır ayrı paragraf: satır başları belli olsun.
                paragraphs: lines,
                style: const TextStyle(fontSize: 10, height: 1.2),
                paragraphGap: 0.01,
                ranges: const [],
                colorOf: (_) => 0,
                dark: false,
                onHighlight: (r) => highlighted = r.content,
                onTapHighlight: (_, _, _) {},
                onTapWord: (_, _, _) {},
                onTapBlank: (_) {},
                clearSelection: clear,
              ),
            ),
          ),
        ),
      ),
    );
    final text = tester.getRect(find.byType(RichText).first);
    final gesture = await tester.startGesture(from(text));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 600));
    final start = from(text), end = to(text);
    for (var k = 1; k <= 10; k++) {
      await gesture.moveTo(Offset.lerp(start, end, k / 10)!);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    if (outsideTap) {
      // Okuma ekranı boş yere dokununca bu sinyali verir; menüde de x var.
      if (closeButton) {
        await tester.tap(find.byKey(const ValueKey('selection_close')));
      } else {
        clear.value++;
      }
      await tester.pumpAndSettle();
      return find.byKey(const ValueKey('hl_add')).evaluate().isEmpty
          ? 'closed'
          : 'open';
    }
    await tester.tap(find.byKey(const ValueKey('hl_add')));
    await tester.pump();
    return highlighted ?? copied;
  }

  testWidgets('seçim satır başına sürüklenir', (tester) async {
    final r = await selectAndCopy(
      tester,
      (r) => Offset(r.left + 125, r.bottom - 6),
      (r) => Offset(r.left + 3, r.bottom - 6),
    );
    expect(r, 'iota kappa lambda');
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('seçim metnin soluna taşınınca satır başında kalır', (
    tester,
  ) async {
    // Üçüncü satırdaki "lambda"dan sola, metin kutusunun dışına sürükle.
    final third = await selectAndCopy(
      tester,
      (r) => Offset(r.left + 125, r.bottom - 6),
      (r) => Offset(r.left - 20, r.bottom - 6),
    );
    expect(third, isNotNull);
    expect(third, startsWith('iota'));
    expect(third, isNot(contains('alpha')));
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('boş yere dokunma sinyaliyle menü ve seçim kapanır', (
    tester,
  ) async {
    final r = await selectAndCopy(
      tester,
      (r) => Offset(r.left + 125, r.bottom - 6),
      (r) => Offset(r.left + 125, r.bottom - 6),
      outsideTap: true,
    );
    expect(r, 'closed');
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('menüdeki x seçimi kapatır', (tester) async {
    final r = await selectAndCopy(
      tester,
      (r) => Offset(r.left + 125, r.bottom - 6),
      (r) => Offset(r.left + 125, r.bottom - 6),
      outsideTap: true,
      closeButton: true,
    );
    expect(r, 'closed');
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  test('cümle mi deyim mi', () {
    expect(looksLikeSentence('give up'), isFalse);
    expect(looksLikeSentence('look forward to'), isFalse);
    expect(looksLikeSentence('He gave up the fight at last'), isTrue);
    expect(looksLikeSentence('Stop. Go'), isTrue);
  });
}
