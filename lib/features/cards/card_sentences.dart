import '../../core/db/database.dart';
import '../../core/dictionary/lemmatizer.dart';
import '../../core/srs/card_type.dart';
import '../highlights/highlight_ranges.dart' show pageString;
import '../reader/reader_content.dart';

/// Cümlesi olmayan bir kart için kitapta bulunan cümle ve sayfası.
class FoundSentence {
  const FoundSentence(this.sentence, this.pageId);

  final String sentence;
  final int pageId;
}

/// Aranacak sayfa: okuma ekranındaki metni ve aramayı hızlandıran küçük
/// harfli kopyası.
class SentencePage {
  SentencePage(this.id, this.text) : lower = text.toLowerCase();

  final int id;
  final String text;
  final String lower;

  /// İçindekiler sayfaları alınmaz.
  static List<SentencePage> of(List<BookPage> pages) => [
    for (final p in buildReaderPages(pages))
      if (p.paragraphs.isNotEmpty)
        SentencePage(p.page.id, pageString(p.paragraphs)),
  ];
}

/// Kelimenin ([forms]: önce karttaki biçim, sonra kökü ve çekimleri) geçtiği
/// cümle. Önce kartın kaydedildiği sayfaya ([pageId]), sonra kitabın başından
/// sonuna bakılır. Başlık gibi kısa ve nokta konmadığı için uzayan parçalar
/// yerine düzgün bir cümle yeğlenir.
FoundSentence? findSentence(
  List<SentencePage> pages,
  List<String> forms, {
  int? pageId,
}) {
  final ordered = [
    ...pages.where((p) => p.id == pageId),
    ...pages.where((p) => p.id != pageId),
  ];
  for (final form in {for (final f in forms) f.trim().toLowerCase()}) {
    if (form.isEmpty) continue;
    FoundSentence? fallback;
    for (final p in ordered) {
      if (!p.lower.contains(form)) continue;
      for (final (start, _) in findWordsIn(p.text, form)) {
        final s = sentenceAt(p.text, start);
        if (_wellFormed(s)) return FoundSentence(s, p.id);
        fallback ??= s.length <= 400 ? FoundSentence(s, p.id) : null;
      }
      // Kaydedildiği sayfada geçiyorsa oradaki cümle asıl cümledir.
      if (p.id == pageId && fallback != null) return fallback;
    }
    if (fallback != null) return fallback;
  }
  return null;
}

bool _wellFormed(String s) {
  final words = wordPattern.allMatches(s).length;
  return words >= 4 && words <= 60 && RegExp(r'[.!?…]["”’)\]]*$').hasMatch(s);
}

const _checkedKey = 'card_sentences_checked';

/// Cümlesi olmayan eski kartlara, kelimenin kitapta geçtiği cümleyi yazar;
/// doldurulan kart sayısını döndürür. Kartın kendi kitabına bakılır; kitabı
/// olmayan karta aynı dildeki bütün kitaplara. Var olan cümleye dokunulmaz.
///
/// Bulunamayan kartlar her açılışta yeniden aranmasın diye son aramadaki
/// durum saklanır: kart ya da okunmuş sayfa eklenince yine bakılır.
Future<int> fillCardSentences(
  AppDatabase db, {
  required Future<List<String> Function(String lemma)> Function() formsOf,
}) async {
  bool missing(VocabCard c) => (c.contextSentence ?? '').trim().isEmpty;
  final cards = [
    for (final c in await db.watchCards().first)
      if (missing(c)) c,
  ];
  if (cards.isEmpty) return 0;
  final state =
      '${cards.map((c) => c.id).reduce((a, b) => a > b ? a : b)}:'
      '${cards.length}:${await db.readPageCount()}';
  if ((await db.readSettings())[_checkedKey] == state) return 0;

  final books = await db.getBooks();
  final forms = await formsOf();
  final loaded = <int, List<SentencePage>>{};
  Future<List<SentencePage>> pagesOf(int bookId) async =>
      loaded[bookId] ??= SentencePage.of(await db.getPages(bookId));

  var filled = 0;
  for (final c in cards) {
    final candidates = [c.surfaceForm, c.lemma, ...forms(c.lemma)];
    final searched = c.bookId != null
        ? [c.bookId!]
        : [
            for (final b in books)
              if (b.language == c.sourceLanguage) b.id,
          ];
    for (final bookId in searched) {
      final found = findSentence(
        await pagesOf(bookId),
        candidates,
        pageId: c.pageId,
      );
      if (found == null) continue;
      await db.setCardSentence(
        c.id,
        found.sentence,
        // Kart kendi kitabında sayfasını da öğrenir ("sayfaya git").
        pageId: c.bookId != null && c.pageId == null ? found.pageId : null,
      );
      filled++;
      break;
    }
    // Açılışta arayüz takılmasın.
    await Future<void>.delayed(Duration.zero);
  }
  if (filled == 0) await db.writeSetting(_checkedKey, state);
  return filled;
}
