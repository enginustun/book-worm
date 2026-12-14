import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../srs/sm2.dart';

import '../dictionary/meanings.dart';

part 'database.g.dart';

/// Tarama durumu: henüz sayfa yok, taranıyor (sayfa var), tamamlandı.
enum ScanStatus { none, scanning, done }

/// Kitap. Dosya yolları uygulama belgeler klasörüne göredir (iOS'ta
/// uygulama klasörünün yolu güncellemelerde değişebildiği için).
class Books extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get author => text().withDefault(const Constant(''))();
  TextColumn get coverPath => text().nullable()();
  TextColumn get backCoverPath => text().nullable()();

  /// Sırt fotoğrafı (dik, perspektifi düzeltilmiş). 3B raf görünümü için.
  TextColumn get spinePath => text().nullable()();

  /// Raf görünümünde kitabın rafı ve raftaki sırası (null: henüz
  /// yerleştirilmedi, sona eklenir).
  IntColumn get shelf => integer().nullable()();
  IntColumn get shelfOrder => integer().nullable()();

  /// Rafta yatık yığında altındaki kitap (null: dik duruyor ya da yığının
  /// en altında). Yığın rafta en alttaki kitabın yerindedir.
  IntColumn get stackedOn => integer().nullable()();

  /// Raftaki yatay yeri (rafın iç sol kenarından, mantıksal piksel; yığında
  /// en alttaki kitapta). null: soldakinin yanına dizilir.
  RealColumn get shelfX => real().nullable()();

  /// Raftaki yatma yönü (-1 sol, 0 dik, 1 sağ; null: henüz bilinmiyor).
  /// Dayanağı alınan kitap bu yana devrilmeyi sürdürür.
  IntColumn get shelfLean => integer().nullable()();

  /// Düzenlenen sayfaların ortak tuvali: boy / en ve satır yüksekliğinin
  /// ene oranı (bkz. page_tidy.dart `BookCanvas`). null: henüz dolu sayfa yok.
  RealColumn get canvasAspect => real().nullable()();
  RealColumn get canvasLine => real().nullable()();

  /// Kitap dili, ISO 639-1 (en, tr, ...).
  TextColumn get language => text().withDefault(const Constant('en'))();
  IntColumn get totalPages => integer().nullable()();
  TextColumn get scanStatus =>
      textEnum<ScanStatus>().withDefault(Constant(ScanStatus.none.name))();
  IntColumn get lastReadPageId => integer().nullable()();
  IntColumn get lastReadOffset => integer().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get lastReadAt => dateTime().nullable()();
}

/// Sayfa düzenlemenin (kırpma, düzleştirme) durumu: kitabın tuvali belli
/// olunca yapılacak, yapıldı, uygun değil (az yazı, resim), kullanıcı geri
/// aldı (toplu düzenleme bu sayfaya dokunmaz).
enum TidyState { waiting, done, skipped, reverted }

/// Sayfanın metin tanıma durumu.
enum OcrStatus { pending, done, failed }

/// Taranan sayfa. [sortIndex] okuma sırasıdır (çekim sırasıyla başlar,
/// elle değiştirilebilir). Sınıf adı Flutter'ın Page'i ile çakışmasın diye
/// BookPage.
@DataClassName('BookPage')
class Pages extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bookId =>
      integer().references(Books, #id, onDelete: KeyAction.cascade)();
  IntColumn get sortIndex => integer()();

  /// Kitaptaki basılı sayfa numarası (OCR'dan; bulunamazsa boş).
  IntColumn get printedPageNo => integer().nullable()();

  /// Sayfa numarasını kullanıcı elle girdiyse true; yeniden okuma onu ezmez
  /// ve sonraki numarasız sayfalar ondan devam eder.
  /// İçindekiler sayfası olarak işaretlendi mi.
  BoolColumn get isToc => boolean().withDefault(const Constant(false))();

  BoolColumn get pageNoManual => boolean().withDefault(const Constant(false))();

  /// Belgeler klasörüne göre düzleştirilmiş sayfa görüntüsü.
  TextColumn get imagePath => text().nullable()();
  TextColumn get ocrText => text().withDefault(const Constant(''))();

  /// Fotoğraf düzenlendi mi; düzenleme öncesinden kalan sayfada null.
  TextColumn get tidy => textEnum<TidyState>().nullable()();

  /// Düzenlenmiş sayfanın, çekildiği fotoğraftaki satırları ([ocrLines]
  /// biçiminde); düzenleme geri alınınca yerine konur.
  TextColumn get untidiedLines => text().nullable()();

  /// Ham OCR satırları ve konumları (JSON). Paragraf ve bölüm başlığı
  /// tespitini yeniden yapabilmek için saklanır.
  TextColumn get ocrLines => text().nullable()();

  /// Kullanıcının düzelttiği metin; boşsa [ocrText] kullanılır.
  TextColumn get editedText => text().nullable()();
  TextColumn get ocrStatus =>
      textEnum<OcrStatus>().withDefault(Constant(OcrStatus.pending.name))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Anahtar-değer ayarlar.
/// Okurken eklenen yer imleri; sayfa düzeyinde, isteğe bağlı notla.
class Bookmarks extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bookId =>
      integer().references(Books, #id, onDelete: KeyAction.cascade)();
  IntColumn get pageId =>
      integer().references(Pages, #id, onDelete: KeyAction.cascade)();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Vurgu. Konum metinle tutulur: [content] sayfa metninde aranır,
/// [start] aynı metin birden çok geçerse en yakınını seçmek için ipucudur.
/// Böylece metin düzeltilse ya da sayfa yeniden okunsa da vurgu kaybolmaz.
class Highlights extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bookId =>
      integer().references(Books, #id, onDelete: KeyAction.cascade)();
  IntColumn get pageId =>
      integer().references(Pages, #id, onDelete: KeyAction.cascade)();
  TextColumn get content => text()();
  IntColumn get start => integer().withDefault(const Constant(0))();

  /// Renk sırası (bkz. highlightColors).
  IntColumn get color => integer().withDefault(const Constant(0))();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Öğrenme kartı: okurken sözlükten eklenen kelime. Ön yüzde kelime ve
/// kitaptaki cümle, arka yüzde anlam. Tekrar bilgisi Aşama 7'de eklenir.
/// (Material'daki Card ile karışmasın diye satır sınıfı VocabCard.)
@DataClassName('VocabCard')
class Cards extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bookId => integer().nullable().references(
    Books,
    #id,
    onDelete: KeyAction.setNull,
  )();
  IntColumn get pageId => integer().nullable().references(
    Pages,
    #id,
    onDelete: KeyAction.setNull,
  )();

  /// Kitapta geçtiği biçim (running).
  TextColumn get surfaceForm => text()();

  /// Sözlükteki kökü (run).
  TextColumn get lemma => text()();
  TextColumn get sourceLanguage => text().withDefault(const Constant('en'))();
  TextColumn get targetLanguage => text().withDefault(const Constant('tr'))();
  TextColumn get meaning => text()();
  TextColumn get contextSentence => text().nullable()();

  /// Anlam penceresinde seçilen örnek cümle ve çevirisi.
  TextColumn get exampleSource => text().nullable()();
  TextColumn get exampleTarget => text().nullable()();

  /// Kullanıcının kendi ipucu (çağrışım, benzetme).
  TextColumn get hint => text().nullable()();

  /// new, learning, known (eski alan; durum tekrar bilgisinden çıkarılır).
  TextColumn get status => text().withDefault(const Constant('new'))();

  // Tekrar (SM-2, lib/core/srs/sm2.dart).
  RealColumn get ease => real().withDefault(const Constant(2.5))();
  IntColumn get interval => integer().withDefault(const Constant(0))();
  IntColumn get repetitions => integer().withDefault(const Constant(0))();
  IntColumn get lapses => integer().withDefault(const Constant(0))();

  /// Bir sonraki tekrar günü; boşsa yeni kart, hemen sorulur.
  DateTimeColumn get dueAt => dateTime().nullable()();
  DateTimeColumn get lastReviewedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Kullanıcının sözlüğe kendi eklediği anlam (gömülü sözlükte olmayan ya
/// da eksik kalan kelimeler için). Sözlük aramasında en önde gösterilir.
/// Okuma ekranında sayfada geçen süre. Süre sayfanın kelime sayısına göre
/// gereken süreyi (`requiredReadSeconds`) doldurunca [readAt] yazılır ve
/// sayfa okunmuş sayılır; ilerleme ve "kitap bitti" rozeti bundan çıkar.
/// Sayfayı hızla geçmek ilerleme saymaz (şema v19).
@DataClassName('PageRead')
class PageReads extends Table {
  IntColumn get pageId =>
      integer().references(Pages, #id, onDelete: KeyAction.cascade)();
  IntColumn get bookId =>
      integer().references(Books, #id, onDelete: KeyAction.cascade)();
  IntColumn get seconds => integer().withDefault(const Constant(0))();
  DateTimeColumn get readAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {pageId};
}

/// Günlük etkinlik: seri ve haftalık özet için. [day] yerel tarih
/// (yyyy-MM-dd).
@DataClassName('ActivityDay')
class Activity extends Table {
  TextColumn get day => text()();
  IntColumn get readSeconds => integer().withDefault(const Constant(0))();
  IntColumn get cardsReviewed => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {day};
}

class UserWords extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Küçük harfli kök.
  TextColumn get word => text()();
  TextColumn get sourceLanguage => text().withDefault(const Constant('en'))();
  TextColumn get targetLanguage => text().withDefault(const Constant('tr'))();

  /// Anlamlar "; " ile ayrılır.
  TextColumn get meaning => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(
  tables: [
    Books,
    Pages,
    Bookmarks,
    Highlights,
    Cards,
    UserWords,
    Activity,
    Settings,
    PageReads,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'bookworm'));

  @override
  int get schemaVersion => 19;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.createTable(pages);
      if (from < 3) {
        await m.addColumn(pages, pages.ocrLines);
        // Paragraf birleştirme geldi: okunmuş sayfalar yeniden okunsun.
        await customStatement(
          "UPDATE pages SET ocr_status = 'pending' WHERE ocr_status = 'done'",
        );
      }
      if (from < 4) {
        await m.addColumn(pages, pages.pageNoManual);
        // Yazım düzeltmesi ve harfli sayfa numaraları için yeniden oku.
        await customStatement(
          "UPDATE pages SET ocr_status = 'pending' WHERE ocr_status = 'done'",
        );
      }
      if (from < 5) await m.addColumn(pages, pages.isToc);
      if (from < 6) await m.createTable(bookmarks);
      if (from < 7) await m.createTable(highlights);
      if (from < 8) await m.createTable(cards);
      if (from >= 8 && from < 9) {
        await m.addColumn(cards, cards.ease);
        await m.addColumn(cards, cards.interval);
        await m.addColumn(cards, cards.repetitions);
        await m.addColumn(cards, cards.lapses);
        await m.addColumn(cards, cards.dueAt);
        await m.addColumn(cards, cards.lastReviewedAt);
      }
      if (from < 10) await m.createTable(userWords);
      if (from < 11) await m.createTable(activity);
      if (from < 12) {
        await m.addColumn(books, books.spinePath);
        await m.addColumn(books, books.shelf);
        await m.addColumn(books, books.shelfOrder);
      }
      if (from < 13) await m.addColumn(books, books.stackedOn);
      if (from < 14) await m.addColumn(books, books.shelfX);
      if (from < 15) await m.addColumn(books, books.shelfLean);
      if (from >= 8 && from < 16) await m.addColumn(cards, cards.hint);
      if (from >= 10 && from < 16) await _lowercaseUserMeanings();
      if (from < 17) {
        await m.addColumn(books, books.canvasAspect);
        await m.addColumn(books, books.canvasLine);
        if (from >= 2) await m.addColumn(pages, pages.tidy);
      }
      if (from >= 2 && from < 18) {
        await m.addColumn(pages, pages.untidiedLines);
      }
      if (from < 19) {
        // İlerleme artık okunan sayfalardan: eski "kalınan sayfa"
        // yüzdeleri sıfırlanır, kalınan yer durur. Eskiden hızlı
        // kaydırmayla kazanılmış olabilecek "kitap bitti" rozeti silinir
        // ki gerçekten bitince yeniden kutlansın.
        await m.createTable(pageReads);
        await _forgetBadge('bookFinished');
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      // SQLite yabancı anahtarlara kendiliğinden dizin koymaz: kitap
      // açılırken sayfa / vurgu / kart sorguları ve kitap silerken zincirleme
      // silme bunlarla hızlanır. Var olanlar yeniden kurulmaz.
      for (final sql in const [
        'CREATE INDEX IF NOT EXISTS idx_pages_book ON pages (book_id, sort_index)',
        'CREATE INDEX IF NOT EXISTS idx_bookmarks_book ON bookmarks (book_id)',
        'CREATE INDEX IF NOT EXISTS idx_bookmarks_page ON bookmarks (page_id)',
        'CREATE INDEX IF NOT EXISTS idx_highlights_book ON highlights (book_id)',
        'CREATE INDEX IF NOT EXISTS idx_highlights_page ON highlights (page_id)',
        'CREATE INDEX IF NOT EXISTS idx_cards_book ON cards (book_id)',
        'CREATE INDEX IF NOT EXISTS idx_cards_page ON cards (page_id)',
        'CREATE INDEX IF NOT EXISTS idx_cards_due ON cards (due_at)',
        'CREATE INDEX IF NOT EXISTS idx_cards_lemma ON cards (lemma)',
      ]) {
        await customStatement(sql);
      }
    },
  );

  Future<void> _forgetBadge(String id) async {
    final row = await (select(
      settings,
    )..where((s) => s.key.equals('badges_earned'))).getSingleOrNull();
    if (row == null) return;
    final kept = row.value
        .split(',')
        .where((e) => e.isNotEmpty && e.split('@').first != id)
        .join(',');
    await (update(settings)..where((s) => s.key.equals('badges_earned'))).write(
      SettingsCompanion(value: Value(kept)),
    );
  }

  // --- Kitaplar ---

  /// Son okunan en üstte, hiç okunmamışlar eklenme tarihine göre.
  Stream<List<Book>> watchBooks() =>
      (select(books)..orderBy([
            (b) => OrderingTerm(
              expression: b.lastReadAt,
              mode: OrderingMode.desc,
              nulls: NullsOrder.last,
            ),
            (b) => OrderingTerm.desc(b.createdAt),
          ]))
          .watch();

  Stream<Book?> watchBook(int id) =>
      (select(books)..where((b) => b.id.equals(id))).watchSingleOrNull();

  Future<List<Book>> getBooks() => select(books).get();

  Future<Book?> getBook(int id) =>
      (select(books)..where((b) => b.id.equals(id))).getSingleOrNull();

  Future<int> addBook(BooksCompanion book) => into(books).insert(book);

  /// Raf görünümündeki yerleşimi yazar: her kitabın rafı ve sırası.
  /// Raf yerleşimini yazar. [piles]: yığının en altındaki kitap → üstündekiler
  /// (alttan üste); yığındakiler alttakinin rafını ve sırasını alır.
  /// Raftaki kitapların yatma yönlerini yazar (kitap → -1 / 0 / 1 / null).
  Future<void> saveShelfLeans(Map<int, int?> leans) => transaction(() async {
    for (final e in leans.entries) {
      await updateBook(e.key, BooksCompanion(shelfLean: Value(e.value)));
    }
  });

  /// [positions]: rafta en alttaki kitabın yatay yeri; verilmeyenlerin yeri
  /// silinir (soldakinin yanına dizilir).
  Future<void> saveShelfLayout(
    List<List<int>> layout, [
    Map<int, List<int>> piles = const {},
    Map<int, double> positions = const {},
  ]) => transaction(() async {
    for (var s = 0; s < layout.length; s++) {
      for (var i = 0; i < layout[s].length; i++) {
        final base = layout[s][i];
        await updateBook(
          base,
          BooksCompanion(
            shelf: Value(s),
            shelfOrder: Value(i),
            // Kendine bağlı: rafta tek başına yatıyor.
            stackedOn: Value(piles[base]?.isEmpty ?? false ? base : null),
            shelfX: Value(positions[base]),
          ),
        );
        var below = base;
        for (final id in piles[base] ?? const <int>[]) {
          await updateBook(
            id,
            BooksCompanion(
              shelf: Value(s),
              shelfOrder: Value(i),
              stackedOn: Value(below),
              shelfX: const Value(null),
            ),
          );
          below = id;
        }
      }
    }
  });

  Future<void> updateBook(int id, BooksCompanion changes) =>
      (update(books)..where((b) => b.id.equals(id))).write(changes);

  /// Okuma ekranı: kalınan sayfa ve son okuma zamanı.
  Future<void> saveReadingPosition(int bookId, int pageId) => updateBook(
    bookId,
    BooksCompanion(
      lastReadPageId: Value(pageId),
      lastReadAt: Value(DateTime.now()),
    ),
  );

  Stream<List<Bookmark>> watchBookmarks(int bookId) =>
      (select(bookmarks)
            ..where((b) => b.bookId.equals(bookId))
            ..orderBy([(b) => OrderingTerm.asc(b.createdAt)]))
          .watch();

  Future<int> addBookmark(int bookId, int pageId) =>
      into(bookmarks)
          .insert(BookmarksCompanion.insert(bookId: bookId, pageId: pageId));

  Future<void> deleteBookmark(int id) =>
      (delete(bookmarks)..where((b) => b.id.equals(id))).go();

  Future<void> setBookmarkNote(int id, String? note) =>
      (update(bookmarks)..where((b) => b.id.equals(id))).write(
        BookmarksCompanion(
          note: Value(note == null || note.trim().isEmpty ? null : note.trim()),
        ),
      );

  // --- Vurgular ---

  Stream<List<Highlight>> watchHighlights(int bookId) =>
      (select(highlights)
            ..where((h) => h.bookId.equals(bookId))
            ..orderBy([(h) => OrderingTerm.asc(h.createdAt)]))
          .watch();

  Stream<Highlight?> watchHighlight(int id) =>
      (select(highlights)..where((h) => h.id.equals(id))).watchSingleOrNull();

  Future<int> addHighlight(HighlightsCompanion entry) =>
      into(highlights).insert(entry);

  Future<void> updateHighlight(int id, HighlightsCompanion changes) =>
      (update(highlights)..where((h) => h.id.equals(id))).write(changes);

  Future<void> deleteHighlight(int id) =>
      (delete(highlights)..where((h) => h.id.equals(id))).go();

  // --- Kullanıcı sözlüğü ---

  Stream<List<UserWord>> watchUserWords() => select(userWords).watch();

  /// Aynı kelime ve dil çifti varsa günceller, yoksa ekler.
  Future<void> saveUserWord(
    String word,
    String meaning, {
    String source = 'en',
    String target = 'tr',
  }) async {
    final w = word.trim().toLowerCase();
    final existing =
        await (select(userWords)..where(
              (u) =>
                  u.word.equals(w) &
                  u.sourceLanguage.equals(source) &
                  u.targetLanguage.equals(target),
            ))
            .getSingleOrNull();
    if (existing == null) {
      await into(userWords).insert(
        UserWordsCompanion.insert(
          word: w,
          meaning: meaning.trim(),
          sourceLanguage: Value(source),
          targetLanguage: Value(target),
        ),
      );
    } else {
      await (update(userWords)..where((u) => u.id.equals(existing.id))).write(
        UserWordsCompanion(meaning: Value(meaning.trim())),
      );
    }
  }

  /// Kelimenin eklenen anlamlarını verilen listeyle değiştirir; liste boşsa
  /// kelime kullanıcı sözlüğünden kalkar.
  Future<void> setUserMeanings(
    String word,
    List<String> meanings, {
    String source = 'en',
    String target = 'tr',
  }) async {
    if (meanings.isNotEmpty) {
      return saveUserWord(
        word,
        meanings.join('; '),
        source: source,
        target: target,
      );
    }
    await (delete(userWords)..where(
          (u) =>
              u.word.equals(word.trim().toLowerCase()) &
              u.sourceLanguage.equals(source) &
              u.targetLanguage.equals(target),
        ))
        .go();
  }

  /// Var olanları koruyarak yeni anlamlar ekler (aynısı varsa atlar).
  Future<void> addUserMeanings(
    String word,
    List<String> meanings, {
    String source = 'en',
    String target = 'tr',
  }) => transaction(() async {
    final row =
        await (select(userWords)..where(
              (u) =>
                  u.word.equals(word.trim().toLowerCase()) &
                  u.sourceLanguage.equals(source) &
                  u.targetLanguage.equals(target),
            ))
            .getSingleOrNull();
    await setUserMeanings(
      word,
      mergeMeanings(splitMeanings(row?.meaning ?? ''), meanings),
      source: source,
      target: target,
    );
  });

  /// Şema 16: çeviriden gelen anlamlar eskiden büyük harfle başlıyordu;
  /// sözlüktekiler gibi küçük harfe çevrilir, kartlardaki aynı anlamlar da.
  Future<void> _lowercaseUserMeanings() async {
    final rows = await customSelect(
      'SELECT id, word, source_language AS s, target_language AS t, meaning '
      'FROM user_words',
    ).get();
    for (final r in rows) {
      final target = r.read<String>('t');
      final old = splitMeanings(r.read<String>('meaning'));
      String lower(String m) => lowercaseFirst(m, language: target);
      await customStatement('UPDATE user_words SET meaning = ? WHERE id = ?', [
        old.map(lower).join('; '),
        r.read<int>('id'),
      ]);
      final saved = await customSelect(
        'SELECT id, meaning FROM cards WHERE lower(lemma) = ? '
        'AND source_language = ? AND target_language = ?',
        variables: [
          Variable.withString(r.read<String>('word')),
          Variable.withString(r.read<String>('s')),
          Variable.withString(target),
        ],
      ).get();
      for (final c in saved) {
        await customStatement('UPDATE cards SET meaning = ? WHERE id = ?', [
          splitMeanings(c.read<String>('meaning'))
              .map((m) => old.contains(m) ? lower(m) : m)
              .join('; '),
          c.read<int>('id'),
        ]);
      }
    }
  }

  Future<void> deleteUserWord(int id) =>
      (delete(userWords)..where((u) => u.id.equals(id))).go();

  // --- Kartlar ---

  Stream<List<VocabCard>> watchCards() =>
      (select(cards)..orderBy([(c) => OrderingTerm.desc(c.createdAt)])).watch();

  /// Aynı kökle ve dil çiftiyle kayıtlı kart (varsa).
  Stream<VocabCard?> watchCardFor(String lemma, String source, String target) =>
      (select(cards)
            ..where(
              (c) =>
                  c.lemma.equals(lemma) &
                  c.sourceLanguage.equals(source) &
                  c.targetLanguage.equals(target),
            )
            ..limit(1))
          .watchSingleOrNull();

  Future<int> addCard(CardsCompanion card) => into(cards).insert(card);

  /// Bugün (gün sonuna kadar) tekrarı gelen kartlar; [bookId] verilirse
  /// yalnızca o kitabınkiler. Yeni kartlar sona.
  Future<List<VocabCard>> dueCards({int? bookId, DateTime? now}) {
    final t = now ?? DateTime.now();
    final endOfDay = DateTime(t.year, t.month, t.day + 1);
    final q = select(cards)
      ..where(
        (c) =>
            (c.dueAt.isNull() | c.dueAt.isSmallerThanValue(endOfDay)) &
            (bookId == null ? const Constant(true) : c.bookId.equals(bookId)),
      )
      ..orderBy([
        (c) => OrderingTerm.asc(c.lastReviewedAt.isNull()),
        (c) => OrderingTerm.asc(c.dueAt),
        (c) => OrderingTerm.asc(c.createdAt),
      ]);
    return q.get();
  }

  /// Bugün tekrarı gelen kart sayısı (alt menü rozeti).
  Stream<int> watchDueCount() {
    final t = DateTime.now();
    final endOfDay = DateTime(t.year, t.month, t.day + 1);
    final count = cards.id.count();
    return (selectOnly(cards)
          ..addColumns([count])
          ..where(
            cards.dueAt.isNull() | cards.dueAt.isSmallerThanValue(endOfDay),
          ))
        .map((r) => r.read(count) ?? 0)
        .watchSingle();
  }

  /// Tekrar cevabını kaydeder.
  Future<void> reviewCard(
    VocabCard card,
    ReviewGrade grade, {
    DateTime? now,
  }) async {
    final t = now ?? DateTime.now();
    await addActivity(t, cards: 1);
    final next = review(
      SrsState(
        ease: card.ease,
        interval: card.interval,
        repetitions: card.repetitions,
        lapses: card.lapses,
      ),
      grade,
    );
    await updateCard(
      card.id,
      CardsCompanion(
        ease: Value(next.ease),
        interval: Value(next.interval),
        repetitions: Value(next.repetitions),
        lapses: Value(next.lapses),
        dueAt: Value(dueDate(t, next.interval)),
        lastReviewedAt: Value(t),
        status: Value(
          statusOf(
            repetitions: next.repetitions,
            interval: next.interval,
            lastReviewedAt: t,
          ).name,
        ),
      ),
    );
  }

  // --- Etkinlik ---

  static String dayKey(DateTime t) =>
      '${t.year.toString().padLeft(4, '0')}-'
      '${t.month.toString().padLeft(2, '0')}-'
      '${t.day.toString().padLeft(2, '0')}';

  /// O günün okuma süresine ve çalışılan kart sayısına ekler.
  Future<void> addActivity(DateTime t, {int seconds = 0, int cards = 0}) =>
      customStatement(
        'INSERT INTO activity (day, read_seconds, cards_reviewed) '
        'VALUES (?, ?, ?) ON CONFLICT(day) DO UPDATE SET '
        'read_seconds = read_seconds + excluded.read_seconds, '
        'cards_reviewed = cards_reviewed + excluded.cards_reviewed',
        [dayKey(t), seconds, cards],
      ).then((_) => notifyUpdates({TableUpdate.onTable(activity)}));

  /// Son [days] günün etkinliği (gün anahtarına göre).
  Stream<Map<String, ActivityDay>> watchActivity({int days = 400}) {
    final now = DateTime.now();
    final from = dayKey(DateTime(now.year, now.month, now.day - days));
    return (select(activity)..where((a) => a.day.isBiggerOrEqualValue(from)))
        .watch()
        .map((rows) => {for (final r in rows) r.day: r});
  }

  /// Okuma ekranında [pageId] sayfasında geçen [seconds] saniyeyi ekler.
  /// Toplam [needed] saniyeye ulaşınca ve sayfanın bütün metni ekranda
  /// görüldüyse ([seenAll]) sayfa okunmuş sayılır (bir kez).
  Future<void> addPageReadTime(
    int bookId,
    int pageId,
    int seconds, {
    required int needed,
    required bool seenAll,
  }) => customStatement(
    'INSERT INTO page_reads (page_id, book_id, seconds, read_at) '
    'VALUES (?1, ?2, ?3, CASE WHEN ?6 AND ?3 >= ?4 THEN ?5 END) '
    'ON CONFLICT(page_id) DO UPDATE SET '
    'seconds = seconds + excluded.seconds, '
    'read_at = COALESCE(read_at, '
    'CASE WHEN ?6 AND seconds + excluded.seconds >= ?4 THEN ?5 END)',
    [
      pageId,
      bookId,
      seconds,
      needed,
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      seenAll ? 1 : 0,
    ],
  ).then((_) => notifyUpdates({TableUpdate.onTable(pageReads)}));

  /// Kitabın okunmuş sayılan sayfaları.
  Future<Set<int>> readPageIds(int bookId) => watchReadPageIds(bookId).first;

  Stream<Set<int>> watchReadPageIds(int bookId) =>
      (select(pageReads)
            ..where((r) => r.bookId.equals(bookId) & r.readAt.isNotNull()))
          .watch()
          .map((rows) => {for (final r in rows) r.pageId});

  /// Sayfayı okunmadı yapar: biriken süresi de silinir, yeniden okununca
  /// sayılır.
  Future<void> markPageUnread(int pageId) =>
      (delete(pageReads)..where((r) => r.pageId.equals(pageId))).go();

  /// Kitap başına okuma ilerlemesi (0-1): gerçekten okunan (yeterince
  /// üzerinde durulan) sayfalar / taranan sayfa sayısı (basılı toplam daha
  /// büyükse o). Kalınan sayfa ilerleme saymaz: sona kaydırmak kitabı
  /// bitirmez.
  Stream<Map<int, double>> watchReadingProgress() =>
      customSelect(
        'SELECT b.id AS id, b.total_pages AS total_pages, '
        '(SELECT COUNT(*) FROM page_reads r WHERE r.book_id = b.id '
        'AND r.read_at IS NOT NULL) AS done, '
        '(SELECT COUNT(*) FROM pages p WHERE p.book_id = b.id) AS scanned '
        'FROM books b WHERE b.last_read_page_id IS NOT NULL '
        'OR EXISTS (SELECT 1 FROM page_reads r WHERE r.book_id = b.id)',
        readsFrom: {books, pages, pageReads},
      ).watch().map(
        (rows) => {
          for (final r in rows)
            r.read<int>('id'): () {
              final scanned = r.read<int>('scanned');
              final total = r.readNullable<int>('total_pages') ?? 0;
              final all = total > scanned ? total : scanned;
              return all == 0
                  ? 0.0
                  : (r.read<int>('done') / all).clamp(0.0, 1.0);
            }(),
        },
      );

  /// Cümlesi boş olan karta cümlesini yazar (dolu olana dokunmaz).
  Future<void> setCardSentence(int id, String sentence, {int? pageId}) =>
      (update(cards)..where(
            (c) =>
                c.id.equals(id) &
                (c.contextSentence.isNull() |
                    c.contextSentence.trim().equals('')),
          ))
          .write(
            CardsCompanion(
              contextSentence: Value(sentence),
              pageId: pageId == null ? const Value.absent() : Value(pageId),
            ),
          );

  /// Metni okunmuş sayfa sayısı (bütün kitaplarda).
  Future<int> readPageCount() async {
    final count = pages.id.count();
    final row =
        await (selectOnly(pages)
              ..addColumns([count])
              ..where(pages.ocrStatus.equalsValue(OcrStatus.done)))
            .getSingle();
    return row.read(count) ?? 0;
  }

  Future<void> updateCard(int id, CardsCompanion changes) =>
      (update(cards)..where((c) => c.id.equals(id))).write(changes);

  Future<void> deleteCard(int id) =>
      (delete(cards)..where((c) => c.id.equals(id))).go();

  Future<void> deleteBook(int id) =>
      (delete(books)..where((b) => b.id.equals(id))).go();

  // --- Sayfalar ---

  /// Kitabın sayfaları, ekranlar için. [Pages.untidiedLines] yalnız OCR
  /// sırasının işidir ve ham satırlar kadar yer tutar; burada okunmaz (null
  /// gelir, gerekirse [getPage]). Drift sayfalar tablosundaki her yazımda
  /// (başka kitabınki de) sorguyu yeniden çalıştırır; liste aynıysa yeniden
  /// yayılmaz, böylece okuma ekranı ve galeri boşuna yeniden kurulmaz.
  Stream<List<BookPage>> watchPages(int bookId) {
    final columns = [
      for (final c in pages.$columns)
        if (c.name != pages.untidiedLines.name)
          c.escapedNameFor(SqlDialect.sqlite),
    ].join(', ');
    return customSelect(
          'SELECT $columns FROM pages WHERE book_id = ? ORDER BY sort_index',
          variables: [Variable.withInt(bookId)],
          readsFrom: {pages},
        )
        .watch()
        .map((rows) => [for (final r in rows) pages.map(r.data)])
        .distinct(_samePages);
  }

  Future<List<BookPage>> getPages(int bookId) =>
      (select(pages)
            ..where((p) => p.bookId.equals(bookId))
            ..orderBy([(p) => OrderingTerm.asc(p.sortIndex)]))
          .get();

  Future<BookPage?> getPage(int id) =>
      (select(pages)..where((p) => p.id.equals(id))).getSingleOrNull();

  Stream<BookPage?> watchPage(int id) =>
      (select(pages)..where((p) => p.id.equals(id))).watchSingleOrNull();

  /// Sayfayı, fotoğrafı hâlâ [imagePath] ise günceller; bu arada yeniden
  /// çekildiyse ya da silindiyse dokunmaz ve false döner.
  Future<bool> updatePageIfImage(
    int id,
    String imagePath,
    PagesCompanion changes,
  ) async =>
      await (update(pages)
            ..where((p) => p.id.equals(id) & p.imagePath.equals(imagePath)))
          .write(changes) >
      0;

  /// Tuval beklemiş sayfaları yeniden sıraya koyar.
  Future<void> requeueWaitingTidy(int bookId) =>
      (update(pages)..where(
            (p) =>
                p.bookId.equals(bookId) & p.tidy.equalsValue(TidyState.waiting),
          ))
          .write(const PagesCompanion(ocrStatus: Value(OcrStatus.pending)));

  /// Kitabın sonuna yeni sayfa ekler; kitap "taranıyor" durumuna geçer.
  Future<int> addPage(int bookId, String imagePath) => transaction(() async {
    final max = pages.sortIndex.max();
    final last =
        await (selectOnly(pages)
              ..addColumns([max])
              ..where(pages.bookId.equals(bookId)))
            .map((r) => r.read(max))
            .getSingle();
    final id = await into(pages).insert(
      PagesCompanion.insert(
        bookId: bookId,
        sortIndex: (last ?? -1) + 1,
        imagePath: Value(imagePath),
      ),
    );
    await (update(books)..where(
          (b) =>
              b.id.equals(bookId) & b.scanStatus.equalsValue(ScanStatus.none),
        ))
        .write(const BooksCompanion(scanStatus: Value(ScanStatus.scanning)));
    return id;
  });

  Future<void> updatePage(int id, PagesCompanion changes) =>
      (update(pages)..where((p) => p.id.equals(id))).write(changes);

  Future<void> deletePage(int id) =>
      (delete(pages)..where((p) => p.id.equals(id))).go();

  /// Sayfaları verilen sırayla yeniden numaralar.
  Future<void> reorderPages(List<int> orderedIds) => transaction(() async {
    for (var i = 0; i < orderedIds.length; i++) {
      await updatePage(orderedIds[i], PagesCompanion(sortIndex: Value(i)));
    }
  });

  Future<List<BookPage>> pendingOcrPages() =>
      (select(pages)
            ..where((p) => p.ocrStatus.equalsValue(OcrStatus.pending))
            ..orderBy([(p) => OrderingTerm.asc(p.id)]))
          .get();

  /// Kitap başına sayfa sayısı (kitaplık kartları için).
  Stream<Map<int, int>> watchPageCounts() {
    final count = pages.id.count();
    final query = selectOnly(pages)
      ..addColumns([pages.bookId, count])
      ..groupBy([pages.bookId]);
    return query.watch().map(
      (rows) => {
        for (final r in rows) r.read(pages.bookId)!: r.read(count) ?? 0,
      },
    );
  }

  /// Kitap başına kaydedilen kelime sayısı.
  Stream<Map<int, int>> watchCardCounts() {
    final count = cards.id.count();
    final query = selectOnly(cards)
      ..addColumns([cards.bookId, count])
      ..where(cards.bookId.isNotNull())
      ..groupBy([cards.bookId]);
    return query.watch().map(
      (rows) => {
        for (final r in rows) r.read(cards.bookId)!: r.read(count) ?? 0,
      },
    );
  }

  /// Kitap başına vurgu sayısı.
  Stream<Map<int, int>> watchHighlightCounts() {
    final count = highlights.id.count();
    final query = selectOnly(highlights)
      ..addColumns([highlights.bookId, count])
      ..groupBy([highlights.bookId]);
    return query.watch().map(
      (rows) => {
        for (final r in rows) r.read(highlights.bookId)!: r.read(count) ?? 0,
      },
    );
  }

  // --- Ayarlar ---

  Future<Map<String, String>> readSettings() async {
    final rows = await select(settings).get();
    return {for (final r in rows) r.key: r.value};
  }

  Future<void> writeSetting(String key, String value) => into(settings)
      .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));
}

bool _samePages(List<BookPage> a, List<BookPage> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
