import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/core/dictionary/dictionary.dart';
import 'package:bookworm/core/providers.dart';
import 'package:bookworm/features/cards/card_answer.dart';
import 'package:bookworm/features/dictionary/meaning_sheet.dart';
import 'package:bookworm/l10n/app_localizations.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqlite3/sqlite3.dart' hide Row;

void main() {
  late AppDatabase db;

  setUp(
    () => db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    ),
  );
  tearDown(() => db.close());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(WidgetTester tester, String word) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          dictionaryProvider.overrideWith(
            (ref) async => Dictionary.file('assets/dict/en_tr.sqlite'),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: MeaningSheet(
              word: word,
              contextSentence: 'The zorblat was here.',
              sourceLanguage: 'en',
              targetLanguage: 'tr',
            ),
          ),
        ),
      ),
    );
    await settle(tester);
  }

  testWidgets('sözlükte olmayan kelimeye kendi anlamını ekleyip kaydedersin', (
    tester,
  ) async {
    await open(tester, 'zorblat');
    expect(find.text('Bu kelime sözlükte bulunamadı.'), findsOneWidget);
    await tester.tap(find.text('Anlamı kendin ekle'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'uydurma, deneme');
    await tester.tap(find.text('Sözlüğe ekle'));
    await settle(tester);
    // Artık anlam penceresinde "senin eklediğin" olarak görünür.
    expect(find.text('senin eklediğin'), findsOneWidget);
    expect(find.text('uydurma'), findsOneWidget);
    expect(find.text('deneme'), findsOneWidget);
    // Yeni eklenenler seçili gelir; istenmeyen çıkarılır.
    await tester.tap(find.text('deneme'));
    await tester.pump();
    await tester.tap(find.text('Kartlara ekle'));
    await settle(tester);
    final cards = await tester.runAsync(() => db.watchCards().first);
    expect(cards!.single.lemma, 'zorblat');
    expect(cards.single.meaning, 'uydurma');
    expect(cards.single.contextSentence, 'The zorblat was here.');
  });

  testWidgets('sözlükteki kelimeye eklenen anlam en önde görünür', (
    tester,
  ) async {
    await tester.runAsync(() => db.saveUserWord('run', 'koşturmaca'));
    await open(tester, 'running');
    expect(find.text('senin eklediğin'), findsOneWidget);
    expect(find.text('koşturmaca'), findsOneWidget);
    // Ekleme seçenekleri anlam eklendikten sonra da açık.
    for (final label in [
      'Anlamı kendin ekle',
      'Cihazda çevir',
      'İnternetten çevir',
    ]) {
      await tester.scrollUntilVisible(
        find.text(label),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(label), findsOneWidget);
    }
  });

  Future<List<String>> own(WidgetTester tester) async {
    final words = await tester.runAsync(() => db.watchUserWords().first);
    return words!.isEmpty ? [] : words.single.meaning.split('; ');
  }

  Future<void> type(WidgetTester tester, String text, String button) async {
    await settle(tester);
    await tester.enterText(find.byType(TextField), text);
    await tester.tap(find.text(button));
    await settle(tester);
    await settle(tester);
  }

  testWidgets('anlamlar birikir, tek tek düzenlenir, silinir, geri alınır', (
    tester,
  ) async {
    await tester.runAsync(() => db.saveUserWord('zorblat', 'bir; iki'));
    await open(tester, 'zorblat');
    await tester.ensureVisible(find.text('Anlamı kendin ekle'));
    await tester.pump();
    await tester.tap(find.text('Anlamı kendin ekle'));
    // "iki" zaten var: ikinci kez eklenmez.
    await type(tester, 'üç, İki', 'Sözlüğe ekle');
    expect(await own(tester), ['bir', 'iki', 'üç']);

    await tester.tap(find.byKey(const ValueKey('edit_own_bir')));
    await type(tester, 'birinci', 'Kaydet');
    expect(await own(tester), ['birinci', 'iki', 'üç']);

    await tester.tap(find.byKey(const ValueKey('remove_own_iki')));
    await settle(tester);
    expect(await own(tester), ['birinci', 'üç']);
    await tester.tap(find.byKey(const ValueKey('undo_remove_meaning')));
    await settle(tester);
    expect(await own(tester), ['birinci', 'iki', 'üç']);

    for (final m in ['birinci', 'iki', 'üç']) {
      await tester.tap(find.byKey(ValueKey('remove_own_$m')));
      await settle(tester);
    }
    expect(await own(tester), isEmpty);
    expect(find.text('Bu kelime sözlükte bulunamadı.'), findsOneWidget);
  });

  testWidgets('kartta önce kendi anlamı, sonra seçilenler, ipucuyla', (
    tester,
  ) async {
    await tester.runAsync(() => db.saveUserWord('run', 'koşturmaca'));
    await open(tester, 'running');
    // Önce sözlükten, sonra kendi anlamı seçilse de kendi anlamı başta.
    await tester.tap(find.text('koşmak').first);
    await tester.pump();
    await tester.tap(find.text('koşturmaca'));
    await tester.pump();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('hint_row')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byKey(const ValueKey('hint_row')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('hint_row')));
    await type(tester, 'ter içinde kalmak', 'Kaydet');
    await tester.tap(find.text('Kartlara ekle'));
    await settle(tester);
    final card = (await tester.runAsync(() => db.watchCards().first))!.single;
    expect(card.meaning, 'koşturmaca; koşmak');
    expect(card.hint, 'ter içinde kalmak');
    expect(card.contextSentence, 'The zorblat was here.');
  });

  testWidgets('cümlesi olmayan eski karta bu sayfadaki cümle eklenebilir', (
    tester,
  ) async {
    await tester.runAsync(
      () => db.addCard(
        CardsCompanion.insert(
          surfaceForm: 'run',
          lemma: 'run',
          meaning: 'koşmak',
        ),
      ),
    );
    await open(tester, 'running');
    await tester.tap(find.text('Kaydı güncelle'));
    await settle(tester);
    final card = (await tester.runAsync(() => db.watchCards().first))!.single;
    expect(card.contextSentence, 'The zorblat was here.');
    expect(card.surfaceForm, 'running');
    expect(card.meaning, 'koşmak');
  });

  testWidgets('kart cevabı: anlam, cümle, diğer anlamlar, ipucu sırasıyla', (
    tester,
  ) async {
    final card = VocabCard(
      id: 1,
      surfaceForm: 'running',
      lemma: 'run',
      sourceLanguage: 'en',
      targetLanguage: 'tr',
      meaning: 'koşturmaca; koşmak; işletmek',
      contextSentence: 'He was running home.',
      hint: 'ter içinde',
      status: 'new',
      createdAt: DateTime(2026),
      ease: 2.5,
      interval: 0,
      repetitions: 0,
      lapses: 0,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CardAnswer(card: card)),
      ),
    );
    final tops = [
      find.text('koşturmaca'),
      find.byKey(const ValueKey('answer_sentence')),
      find.text('koşmak'),
      find.text('işletmek'),
      find.text('ter içinde'),
    ].map((f) => tester.getTopLeft(f).dy).toList();
    expect(tops, [...tops]..sort());
    expect(tops.toSet().length, tops.length);
  });

  test('şema 16: eski büyük harfli anlamlar küçülür', () async {
    final raw = sqlite3.openInMemory();
    final first = AppDatabase(
      DatabaseConnection(
        NativeDatabase.opened(raw, closeUnderlyingOnClose: false),
      ),
    );
    await first.saveUserWord('cold', 'Soğuk; Isırıcı');
    await first.addCard(
      CardsCompanion.insert(
        surfaceForm: 'cold',
        lemma: 'cold',
        meaning: 'Soğuk; Ahmet',
      ),
    );
    await first.close();
    raw
      ..execute('ALTER TABLE cards DROP COLUMN hint')
      ..execute('ALTER TABLE books DROP COLUMN canvas_aspect')
      ..execute('ALTER TABLE books DROP COLUMN canvas_line')
      ..execute('ALTER TABLE pages DROP COLUMN tidy')
      ..execute('ALTER TABLE pages DROP COLUMN untidied_lines')
      ..execute('PRAGMA user_version = 15');
    final second = AppDatabase(DatabaseConnection(NativeDatabase.opened(raw)));
    expect(
      (await second.watchUserWords().first).single.meaning,
      'soğuk; ısırıcı',
    );
    final card = (await second.watchCards().first).single;
    expect(card.meaning, 'soğuk; Ahmet');
    expect(card.hint, isNull);
    await second.close();
  });
}
