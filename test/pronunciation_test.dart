import 'package:bookworm/core/pronunciation/pronunciation.dart';
import 'package:bookworm/features/pronunciation/pronunciation_sheet.dart';
import 'package:bookworm/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('söylenen kelimeler sırayla eşleşir', () {
    final r = compareSpeech(
      'The robot didn’t move, Powell said.',
      'the robot did not move Powell said',
    );
    expect(r.map((w) => w.text), [
      'The',
      'robot',
      'didn’t',
      'move',
      'Powell',
      'said',
    ]);
    expect(r.map((w) => w.matched), [true, true, false, true, true, true]);
    expect(speechScore(r), closeTo(5 / 6, 1e-9));
  });

  test('kesme işareti ve büyük harf önemsiz', () {
    final r = compareSpeech("It's Mike's", 'its mikes');
    expect(r.every((w) => w.matched), isTrue);
  });

  test('boş söyleyiş hiçbirini eşleştirmez', () {
    final r = compareSpeech('Hello world', '');
    expect(r.any((w) => w.matched), isFalse);
    expect(speechScore(r), 0);
  });

  test('fazladan ve atlanan kelimeler', () {
    final r = compareSpeech('one two three four', 'one uh three five four');
    expect(r.map((w) => w.matched), [true, false, true, true]);
  });

  testWidgets('alıştırma: söylenen yeşil, eksik kırmızı, puan', (tester) async {
    const channel = MethodChannel('bookworm/pronounce');
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      calls.add(call.method);
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    Future<void> native(String method, String text) =>
        tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          'bookworm/pronounce',
          const StandardMethodCodec().encodeMethodCall(
            MethodCall(method, {'text': text}),
          ),
          (_) {},
        );
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: PronunciationSheet(text: 'The quick brown fox', language: 'en'),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('practice_mic')));
    await tester.pump();
    expect(calls, ['start']);
    expect(find.text('Dinliyorum…'), findsOneWidget);
    await native('onPartial', 'the quick');
    await tester.pump();
    await native('onFinal', 'the quick fox');
    await tester.pump();
    expect(find.text('%75 doğru'), findsOneWidget);
    expect(find.text('Duyulan: the quick fox'), findsOneWidget);
    final rich = tester.widget<RichText>(
      find.descendant(
        of: find.byKey(const ValueKey('practice_text')),
        matching: find.byType(RichText),
      ),
    );
    final red = <String>[];
    rich.text.visitChildren((s) {
      if (s is TextSpan && s.style?.decoration == TextDecoration.underline) {
        red.add(s.text!);
      }
      return true;
    });
    expect(red, ['brown']);
    await tester.pump(const Duration(seconds: 7));
  });
}
