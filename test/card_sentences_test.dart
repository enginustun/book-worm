import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/features/cards/card_sentences.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cümle: kartın sayfası önce, düzgün cümle başlıktan önce', () {
    final pages = [
      SentencePage(1, 'Running\n\nHe kept running home. Then he slept.'),
      SentencePage(2, 'She was running late again. The end.'),
    ];
    expect(findSentence(pages, ['running'])!.sentence, 'He kept running home.');
    final own = findSentence(pages, ['running'], pageId: 2)!;
    expect(own.sentence, 'She was running late again.');
    expect(own.pageId, 2);
    // Karttaki biçim yoksa kökün çekimleri.
    expect(findSentence(pages, ['run', 'sleep', 'slept'])!.pageId, 1);
    // Kelimenin içinde geçmesi yetmez.
    expect(findSentence(pages, ['lat']), isNull);
  });

  test('cümlesi olmayan eski kartlar kitaptan doldurulur', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    Future<int> book(String title, String text) async {
      final id = await db.addBook(BooksCompanion.insert(title: title));
      final page = await db.addPage(id, 'p.jpg');
      await db.updatePage(
        page,
        PagesCompanion(
          ocrText: Value(text),
          ocrStatus: const Value(OcrStatus.done),
        ),
      );
      return id;
    }

    final one = await book('Bir', 'The robot glanced at her quickly.');
    final two = await book('İki', 'A zebra walked across the road.');
    Future<int> card(String word, {int? bookId, String? sentence}) =>
        db.addCard(
          CardsCompanion.insert(
            surfaceForm: word,
            lemma: word,
            meaning: 'x',
            bookId: Value(bookId),
            contextSentence: Value(sentence),
          ),
        );
    final glance = await card('glance', bookId: one);
    final zebra = await card('zebra'); // Kitabı yok: bütün kitaplara bakılır.
    final elsewhere = await card('zebra', bookId: one, sentence: ' ');
    final kept = await card('robot', bookId: one, sentence: 'Benim cümlem.');

    var asked = 0;
    Future<int> fill() => fillCardSentences(
      db,
      formsOf: () async {
        asked++;
        return (String lemma) =>
            lemma == 'glance' ? ['glances', 'glanced'] : <String>[];
      },
    );
    expect(await fill(), 2);
    final cards = {for (final c in await db.watchCards().first) c.id: c};
    expect(cards[glance]!.contextSentence, 'The robot glanced at her quickly.');
    expect(cards[glance]!.surfaceForm, 'glance');
    expect(cards[glance]!.pageId, isNotNull);
    expect(cards[zebra]!.contextSentence, 'A zebra walked across the road.');
    expect(cards[zebra]!.pageId, isNull);
    // Kendi kitabında geçmiyor: başka kitabın cümlesi yazılmaz.
    expect(cards[elsewhere]!.contextSentence, ' ');
    expect(cards[kept]!.contextSentence, 'Benim cümlem.');

    // Bulunamayan kart yeni sayfa okunana kadar yeniden aranmaz.
    expect(await fill(), 0);
    expect(asked, 2);
    expect(await fill(), 0);
    expect(asked, 2);
    final page = await db.addPage(one, 'q.jpg');
    await db.updatePage(
      page,
      const PagesCompanion(
        ocrText: Value('The zebra looked at him.'),
        ocrStatus: Value(OcrStatus.done),
      ),
    );
    expect(await fill(), 1);
    expect(two, isNot(one));
  });
}
