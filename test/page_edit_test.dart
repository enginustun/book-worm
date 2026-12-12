import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/features/reader/page_edit.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'silinen kelimenin fazla boşluğu da gider, satır sonları toparlanır',
    () {
      expect(PageEdit.typed('a bb c', 2, 4, '').apply('a bb c'), 'a c');
      expect(PageEdit.typed('bb c', 0, 2, ' ').apply('bb c'), 'c');
      expect(PageEdit.typed('a b', 2, 3, 'x\ny').apply('a b'), 'a x y');
      expect(PageEdit.typed('a b', 2, 3, 'x\n\ny').apply('a b'), 'a x\n\ny');
    },
  );

  test(
    'düzeltme vurguları ve kart cümlesini de günceller, geri alınır',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      const text = 'He saw tbe dog. Then tbe dog ran. The end.';
      final book = await db.addBook(BooksCompanion.insert(title: 'K'));
      final page = await db.addPage(book, 'p.jpg');
      await db.updatePage(page, const PagesCompanion(ocrText: Value(text)));
      Future<int> mark(String s, int from) => db.addHighlight(
        HighlightsCompanion.insert(
          bookId: book,
          pageId: page,
          content: s,
          start: Value(text.indexOf(s, from)),
        ),
      );
      final around = await mark('Then tbe dog', 0);
      final later = await mark('end', 0);
      final card = await db.addCard(
        CardsCompanion.insert(
          bookId: Value(book),
          pageId: Value(page),
          surfaceForm: 'dog',
          lemma: 'dog',
          meaning: 'köpek',
          contextSentence: const Value('Then tbe dog ran.'),
        ),
      );
      // İkinci "tbe" düzeltilir; ilki olduğu gibi kalır.
      final at = text.lastIndexOf('tbe');
      final edit = PageEdit.typed(text, at, at + 3, 'these');
      await applyPageEdit(
        db,
        bookId: book,
        pageId: page,
        text: text,
        edit: edit,
      );
      Future<(String?, Map<int, (String, int)>, String?)> state() async => (
        (await db.getPage(page))!.editedText,
        {
          for (final h in await db.watchHighlights(book).first)
            h.id: (h.content, h.start),
        },
        (await db.watchCards().first)
            .singleWhere((c) => c.id == card)
            .contextSentence,
      );
      final fixed = text.replaceRange(at, at + 3, 'these');
      var (t, h, c) = await state();
      expect(t, fixed);
      expect(h[around], ('Then these dog', 16));
      expect(h[later], ('end', fixed.indexOf('end')));
      expect(c, 'Then these dog ran.');

      await applyPageEdit(
        db,
        bookId: book,
        pageId: page,
        text: fixed,
        edit: edit.inverse(text),
      );
      (t, h, c) = await state();
      expect(t, text);
      expect(h[around], ('Then tbe dog', 16));
      expect(h[later], ('end', text.indexOf('end')));
      expect(c, 'Then tbe dog ran.');
    },
  );
}
