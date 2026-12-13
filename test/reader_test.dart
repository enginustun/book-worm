import 'dart:math' as math;

import 'package:bookworm/app/router.dart';
import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/core/dictionary/dictionary.dart';
import 'package:bookworm/core/files/app_files.dart';
import 'package:bookworm/core/providers.dart';
import 'package:bookworm/core/settings/app_settings.dart';
import 'package:bookworm/app/app.dart';
import 'package:bookworm/core/levels/cefr.dart';
import 'package:bookworm/features/reader/page_text_view.dart';
import 'package:bookworm/features/reader/page_turn.dart';
import 'package:bookworm/features/reader/book_search.dart';
import 'package:bookworm/features/reader/reader_content.dart';
import 'package:bookworm/features/reader/reading_mark.dart';
import 'package:drift/drift.dart' show DatabaseConnection, Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

BookPage page(int id, String text, {OcrStatus status = OcrStatus.done}) =>
    BookPage(
      id: id,
      bookId: 1,
      sortIndex: id,
      ocrText: text,
      ocrStatus: status,
      createdAt: DateTime(2026),
      isToc: false,
      pageNoManual: false,
    );

void main() {
  test('paragraflar ayrılır, cümle ortasında biten sayfa devam eder', () {
    final r = buildReaderPages([
      page(1, 'First para.\n\nSecond para goes on and'),
      page(2, 'ends here.\n\nThird.'),
      page(3, 'New start.'),
    ]);
    expect(r[0].paragraphs, ['First para.', 'Second para goes on and']);
    expect(r[1].continues, isTrue);
    expect(r[2].continues, isFalse);
  });

  test('içindekiler sayfası bölüm listesi olarak gösterilir', () {
    final toc = BookPage(
      id: 1,
      bookId: 1,
      sortIndex: 0,
      ocrText: 'Contents Introduction 1 Robbie',
      ocrLines:
          '[["Contents",0.39,0.16,0.58,0.19],["1 Robbie",0.25,0.38,0.39,0.40],'
          '["5",0.73,0.377,0.74,0.39]]',
      ocrStatus: OcrStatus.done,
      createdAt: DateTime(2026),
      isToc: true,
      pageNoManual: false,
    );
    final r = buildReaderPages([toc, page(2, 'Text.')]);
    expect(r[0].toc.single.title, '1 Robbie');
    expect(r[0].paragraphs, isEmpty);
    expect(r[1].continues, isFalse);
  });

  test('bölüm başlığı ayrı paragraflardan ya da metnin başından ayrılır', () {
    expect(
      splitChapterHeading(['1', 'Robbie', 'Ninety-eight.'], '1 Robbie').$2,
      2,
    );
    final (p, n) = splitChapterHeading([
      'Robbie "Ninety-eight, ninety-nine."',
    ], 'Robbie');
    expect(n, 1);
    expect(p, ['Robbie', '"Ninety-eight, ninety-nine."']);
    expect(splitChapterHeading(['Some text.'], 'Robbie').$2, 0);
  });

  test('kalınan yer: metin düzelince kelimenin en yakın geçtiği yer', () {
    final mark = ReadingMark.parse('7:8:dog')!;
    expect(mark.encode(), '7:8:dog');
    expect(mark.rangeIn('The old dog ran.'), (8, 11));
    expect(mark.rangeIn('The very old dog ran. Another dog.'), (13, 16));
    expect(mark.rangeIn('The old cat ran.'), (8, 11));
    expect(mark.rangeIn(''), isNull);
    expect(ReadingMark.parse(''), isNull);
    expect(ReadingMark.parse('x:1:a'), isNull);
  });

  test('kitapta arama: büyük/küçük harf ayırmaz, çevresini verir', () {
    final pages = buildReaderPages([
      page(1, 'The robot said hello.\n\nNothing else.'),
      page(2, 'Robots everywhere. A ROBOT ran.'),
    ]);
    final hits = searchPages(pages, 'robot');
    expect(hits.map((h) => h.pageIndex), [0, 1, 1]);
    expect(hits.first.snippet, 'The robot said hello. Nothing else.');
    expect(
      hits.first.snippet.substring(
        hits.first.matchStart,
        hits.first.matchStart + 5,
      ),
      'robot',
    );
    expect(searchPages(pages, 'r'), isEmpty);
  });

  group('okuma ekranı', () {
    late AppDatabase db;
    late int bookId;

    setUp(() async {
      db = AppDatabase(
        DatabaseConnection(
          NativeDatabase.memory(),
          closeStreamsSynchronously: true,
        ),
      );
    });

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> open(
      WidgetTester tester,
      ReaderMode mode, {
      String Function(int page)? textOf,
    }) async {
      tester.view.physicalSize = const Size(1179, 2556);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.runAsync(() async {
        bookId = await db.addBook(BooksCompanion.insert(title: 'I, Robot'));
        for (var i = 1; i <= 3; i++) {
          final id = await db.addPage(bookId, 'p$i.jpg');
          await db.updatePage(
            id,
            PagesCompanion(
              ocrText: Value(textOf?.call(i) ?? 'Paragraph of page $i.'),
              ocrStatus: const Value(OcrStatus.done),
              printedPageNo: Value(i + 1),
            ),
          );
        }
      });
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          dictionaryProvider.overrideWith(
            (ref) async => Dictionary.file('assets/dict/en_tr.sqlite'),
          ),
          appFilesProvider.overrideWithValue(AppFiles.at('/tmp')),
          initialSettingsProvider.overrideWithValue(
            AppSettings(
              uiLanguage: 'tr',
              readerMode: mode,
              readerTheme: ReaderTheme.light,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const BookWormApp(),
        ),
      );
      await settle(tester);
      container.read(routerProvider).push('/read/$bookId');
      await settle(tester);
    }

    testWidgets('kaydırmalı modda bütün sayfalar tek akışta', (tester) async {
      await open(tester, ReaderMode.scroll);
      expect(find.text('Paragraph of page 1.'), findsOneWidget);
      expect(find.text('Paragraph of page 3.'), findsOneWidget);
      // Ortaya dokununca çubuklar açılır; yer imi eklenir.
      await tester.tapAt(const Offset(200, 400));
      await settle(tester);
      await tester.tap(find.byIcon(Icons.bookmark_border));
      await settle(tester);
      expect(find.byIcon(Icons.bookmark), findsOneWidget);
      final marks = await tester.runAsync(
        () => db.watchBookmarks(bookId).first,
      );
      expect(marks!.length, 1);
    });

    testWidgets('yeterince durulan sayfa okundu sayılır, okunmadı yapılır', (
      tester,
    ) async {
      await open(tester, ReaderMode.paged);
      expect(find.byIcon(Icons.done_all), findsNothing);
      final before = tester.getTopLeft(find.text('Paragraph of page 1.')).dy;
      // Kısa sayfa 2 sn ister; süre 5 sn'de bir kaydedilir.
      await tester.pump(const Duration(seconds: 6));
      await settle(tester);
      // İşaret gelince metin kaymaz.
      expect(tester.getTopLeft(find.text('Paragraph of page 1.')).dy, before);
      final ids = await tester.runAsync(() => db.readPageIds(bookId));
      final pages = await tester.runAsync(() => db.getPages(bookId));
      expect(ids, {pages![0].id});
      expect(find.byIcon(Icons.done_all), findsOneWidget);
      await tester.tap(find.byIcon(Icons.done_all));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('mark_page_unread')));
      await settle(tester);
      expect(await tester.runAsync(() => db.readPageIds(bookId)), isEmpty);
      expect(find.byIcon(Icons.done_all), findsNothing);
      // Sayfada kalmaya devam edince yeniden okundu sayılır.
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await settle(tester);
      expect(await tester.runAsync(() => db.readPageIds(bookId)), {
        pages[0].id,
      });
      expect(find.byIcon(Icons.done_all), findsOneWidget);
    });

    for (final mode in ReaderMode.values) {
      testWidgets('$mode: uzun sayfa sonu görülmeden okundu sayılmaz', (
        tester,
      ) async {
        // ~120 kelime: 36 sn ister ve ekrana sığmaz.
        final long = List.generate(
          12,
          (p) => List.filled(10, 'lorem$p').join(' '),
        ).join('\n\n');
        await open(tester, mode, textOf: (i) => '$long end$i.');
        final pages = await tester.runAsync(() => db.getPages(bookId));
        Future<Set<int>?> ids() =>
            tester.runAsync(() => db.readPageIds(bookId));
        for (var i = 0; i < 40; i++) {
          await tester.pump(const Duration(seconds: 1));
        }
        await settle(tester);
        expect(await ids(), isEmpty);
        // Sayfanın sonuna kaydırılınca süre dolmuş olduğundan hemen sayılır.
        for (var i = 0; i < 3; i++) {
          await tester.dragFrom(const Offset(200, 700), const Offset(0, -600));
          await tester.pump(const Duration(milliseconds: 500));
        }
        await settle(tester);
        await tester.pump(const Duration(seconds: 1));
        await settle(tester);
        expect(await ids(), contains(pages![0].id));
      });
    }

    testWidgets('kelime seviyesi seçilince o ve üstündekiler renklenir', (
      tester,
    ) async {
      await open(tester, ReaderMode.scroll);
      RichText rich() => tester.widget<RichText>(
        find.byWidgetPredicate(
          (w) =>
              w is RichText && w.text.toPlainText() == 'Paragraph of page 1.',
        ),
      );
      Map<String, Color?> colored() {
        final out = <String, Color?>{};
        rich().text.visitChildren((s) {
          if (s is TextSpan &&
              s.text != null &&
              s.style?.backgroundColor != null) {
            out[s.text!.trim()] = s.style!.backgroundColor;
          }
          return true;
        });
        return out;
      }

      expect(colored(), isEmpty);
      await tester.tapAt(const Offset(200, 400));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('reader_level')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('reader_level_1')));
      await settle(tester);
      // A1 seçili: hepsi A1, hepsi A1 rengiyle.
      final a1 = colored();
      expect(a1.keys, containsAll(['Paragraph', 'of', 'page']));
      expect(a1['Paragraph'], cefrColor(1, dark: false));
      await tester.tap(find.byKey(const ValueKey('reader_level')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('reader_level_2')));
      await settle(tester);
      // A2 ve üstü: A1 kelimeler renksiz.
      expect(colored(), isEmpty);
    });

    testWidgets('üst çubuktaki düğmeyle okuma biçimi değişir', (tester) async {
      await open(tester, ReaderMode.scroll);
      expect(find.byType(PageView), findsNothing);
      await tester.tapAt(const Offset(200, 400));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('reader_mode_toggle')));
      await settle(tester);
      expect(find.byType(PageView), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('reader_mode_toggle')));
      await settle(tester);
      expect(find.byType(PageView), findsNothing);
    });

    testWidgets('bölüm çekmecesinden bölüme gidilir, geri dönülür', (
      tester,
    ) async {
      await open(tester, ReaderMode.paged);
      // 3. sayfayı bölüm açılışı yap: ortada başlık, metin aşağıda.
      await tester.runAsync(() async {
        final pages = await db.getPages(bookId);
        await db.updatePage(
          pages[2].id,
          const PagesCompanion(
            ocrLines: Value(
              '[["Chapter Two",0.4,0.2,0.6,0.22],'
              '["Body text line that is wide enough here",0.08,0.4,0.92,0.42],'
              '["and another body line to make it a page",0.08,0.43,0.92,0.45]]',
            ),
          ),
        );
      });
      await settle(tester);
      expect(find.text('Paragraph of page 1.'), findsOneWidget);
      // Ortaya dokunup alttaki İçindekiler düğmesiyle çekmeceyi aç.
      await tester.tapAt(const Offset(200, 400));
      await settle(tester);
      await tester.tap(find.byIcon(Icons.list_alt));
      await settle(tester);
      await tester.tap(find.text('Chapter Two'));
      await settle(tester);
      expect(find.text('Paragraph of page 3.'), findsOneWidget);
      await tester.tap(find.text('Önceki konuma dön'));
      await settle(tester);
      expect(find.text('Paragraph of page 1.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 7));
    });

    testWidgets('sayfa sayfa modunda kaydırınca sayfa çevrilir', (
      tester,
    ) async {
      await open(tester, ReaderMode.paged);
      expect(find.text('Paragraph of page 1.'), findsOneWidget);
      // Kenara dokunmak sayfa çevirmez (yalnız çubukları açar).
      await tester.tapAt(const Offset(380, 400));
      await settle(tester);
      expect(find.text('Paragraph of page 2.'), findsNothing);
      await tester.tapAt(const Offset(200, 400));
      await settle(tester);
      // Sayfa çevrilirken yarıda: çevrilen sayfa döner, alttaki görünür.
      final g = await tester.startGesture(const Offset(300, 400));
      for (var i = 0; i < 6; i++) {
        await g.moveBy(const Offset(-20, 0));
        await tester.pump();
      }
      expect(find.byType(PageTurn), findsNWidgets(2));
      await g.moveBy(const Offset(-120, 0));
      await g.up();
      await settle(tester);
      expect(find.text('Paragraph of page 2.'), findsOneWidget);
      // Çevrilen sayfanın kenarı parmakla gider.
      final a = turnAngle(0.5, 400);
      final edge = 400 * math.cos(a) / (1 - 0.0009 * 400 * math.sin(a));
      expect(edge, closeTo(200, 1));
      // Açı sıfırdan bire kesintisiz artar: geri çevirirken sonda zıplamaz.
      var last = 0.0;
      for (var i = 1; i <= 200; i++) {
        final v = turnAngle(i / 200, 390);
        expect(v, greaterThanOrEqualTo(last));
        expect(v - last, lessThan(0.06));
        last = v;
      }
      expect(turnedEdge(0.01, 390), 390);
      // Kalınan yer kaydedilir.
      // Kaydetme zamanlayıcısı sahte saatte çalışır.
      await tester.pump(const Duration(seconds: 2));
      await settle(tester);
      final book = await tester.runAsync(() => db.getBook(bookId));
      final pages = await tester.runAsync(() => db.getPages(bookId));
      expect(book!.lastReadPageId, pages![1].id);
    });

    testWidgets('kayıtlı vurgu metinde görünür, listeden sayfasına gidilir', (
      tester,
    ) async {
      await open(tester, ReaderMode.paged);
      final pages = await tester.runAsync(() => db.getPages(bookId));
      await tester.runAsync(
        () => db.addHighlight(
          HighlightsCompanion.insert(
            bookId: bookId,
            pageId: pages![2].id,
            content: 'of page 3',
          ),
        ),
      );
      await settle(tester);
      // Alttaki menüden Vurgular listesi.
      await tester.tapAt(const Offset(200, 400));
      await settle(tester);
      await tester.tap(find.byIcon(Icons.border_color_outlined));
      await settle(tester);
      expect(find.text('of page 3'), findsOneWidget);
      await tester.tap(find.text('of page 3'));
      await settle(tester);
      expect(find.text('Paragraph of page 3.'), findsOneWidget);
      // Vurgulu parça arka plan rengiyle çizilir.
      final rich = tester.widget<RichText>(
        find.descendant(
          of: find.byType(PageView),
          matching: find.byWidgetPredicate(
            (w) =>
                w is RichText &&
                w.text.toPlainText().contains('Paragraph of page 3.'),
          ),
        ),
      );
      final spans = <TextSpan>[];
      rich.text.visitChildren((s) {
        if (s is TextSpan && s.style?.backgroundColor != null) spans.add(s);
        return true;
      });
      expect(spans.map((s) => s.text).join(), 'of page 3');
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('kelimeye uzun basıp Vurgula deyince yeşil vurgu kaydedilir', (
      tester,
    ) async {
      await open(tester, ReaderMode.paged);
      final word = find.descendant(
        of: find.byType(PageView),
        matching: find.byWidgetPredicate(
          (w) =>
              w is RichText &&
              w.text.toPlainText().contains('Paragraph of page 1.'),
        ),
      );
      await tester.longPressAt(tester.getTopLeft(word) + const Offset(20, 10));
      await settle(tester);
      expect(find.byKey(const ValueKey('hl_add')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('hl_add')));
      await settle(tester);
      final saved = await tester.runAsync(
        () => db.watchHighlights(bookId).first,
      );
      expect(saved!.single.content, 'Paragraph');
      expect(saved.single.color, 0);
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('sayfa görüntüsü açılır, oradan yeniden çekilebilir', (
      tester,
    ) async {
      await open(tester, ReaderMode.paged);
      await tester.tapAt(const Offset(200, 400));
      await settle(tester);
      await tester.tap(find.byTooltip('Sayfanın görüntüsü'));
      await settle(tester);
      expect(find.text('Yeniden çek'), findsOneWidget);
      // Test görüntüsü diskte yok.
      expect(find.text('Bu sayfanın görüntüsü yok.'), findsOneWidget);
      await tester.tap(find.byTooltip('Kapat'));
      await settle(tester);
      expect(find.text('Yeniden çek'), findsNothing);
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('kitapta aranır, sonuca gidilip bulunan yer işaretlenir', (
      tester,
    ) async {
      await open(tester, ReaderMode.paged);
      await tester.tapAt(const Offset(200, 400));
      await settle(tester);
      await tester.tap(find.byTooltip('Kitapta ara'));
      await settle(tester);
      await tester.enterText(find.byType(TextField), 'of page 3');
      await tester.pump();
      expect(find.text('1 sonuç'), findsOneWidget);
      await tester.tap(find.byType(ListTile).first);
      await settle(tester);
      final rich = tester.widget<RichText>(
        find.byWidgetPredicate(
          (w) =>
              w is RichText && w.text.toPlainText() == 'Paragraph of page 3.',
        ),
      );
      final marked = <String>[];
      rich.text.visitChildren((s) {
        if (s is TextSpan && s.style?.backgroundColor != null) {
          marked.add(s.text ?? '');
        }
        return true;
      });
      expect(marked.join(), 'of page 3');
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets(
      'sesli okuma: okunan kelime işaretlenir, sayfa bitince sonrakine geçer',
      (tester) async {
        const channel = MethodChannel('bookworm/speech');
        final calls = <MethodCall>[];
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          (call) async {
            calls.add(call);
            return null;
          },
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            channel,
            null,
          ),
        );
        Future<void> native(String method, Map<String, Object> args) =>
            tester.binding.defaultBinaryMessenger.handlePlatformMessage(
              'bookworm/speech',
              const StandardMethodCodec().encodeMethodCall(
                MethodCall(method, args),
              ),
              (_) {},
            );

        await open(tester, ReaderMode.paged);
        await tester.tapAt(const Offset(200, 400));
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey('read_aloud')));
        await settle(tester);
        final first = calls.lastWhere((c) => c.method == 'readAloud');
        expect(first.arguments['text'], 'Paragraph of page 1.');
        final id = first.arguments['id'] as int;
        await native('onReadRange', {'id': id, 'start': 0, 'end': 9});
        await tester.pump();
        final rich = tester.widget<RichText>(
          find.byWidgetPredicate(
            (w) =>
                w is RichText && w.text.toPlainText() == 'Paragraph of page 1.',
          ),
        );
        final marked = <String>[];
        rich.text.visitChildren((s) {
          if (s is TextSpan && s.style?.backgroundColor != null) {
            marked.add(s.text ?? '');
          }
          return true;
        });
        expect(marked.join(), 'Paragraph');
        await native('onReadDone', {'id': id});
        await settle(tester);
        final second = calls.lastWhere((c) => c.method == 'readAloud');
        expect(second.arguments['text'], 'Paragraph of page 2.');
        expect(find.text('Paragraph of page 2.'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('read_stop')));
        await settle(tester);
        expect(calls.last.method, 'stopReading');
        expect(find.byKey(const ValueKey('read_stop')), findsNothing);
        // Kalınan yer tutulur: aynı sayfada oynatınca o kelimeden sürer.
        await tester.tapAt(const Offset(200, 400));
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey('read_aloud')));
        await settle(tester);
        final third = calls.lastWhere((c) => c.method == 'readAloud');
        expect(third.arguments['text'], 'Paragraph of page 2.');
        await native('onReadRange', {
          'id': third.arguments['id'] as int,
          'start': 13,
          'end': 17,
        });
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('read_stop')));
        await settle(tester);
        await tester.tapAt(const Offset(200, 400));
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey('read_aloud')));
        await settle(tester);
        expect(
          calls.lastWhere((c) => c.method == 'readAloud').arguments['text'],
          'page 2.',
        );
        await tester.tap(find.byKey(const ValueKey('read_stop')));
        await settle(tester);
        await tester.pump(const Duration(seconds: 2));
      },
    );

    testWidgets('seçilen kelime sayfanın içinde düzeltilir, geri alınır', (
      tester,
    ) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await open(tester, ReaderMode.paged);
      final text = find.descendant(
        of: find.byType(PageView),
        matching: find.byWidgetPredicate(
          (w) =>
              w is RichText &&
              w.text.toPlainText().contains('Paragraph of page 1.'),
        ),
      );
      Future<String?> edited() async =>
          (await tester.runAsync(() => db.getPages(bookId)))!.first.editedText;

      // Uzun basıp kalem düğmesi.
      await tester.longPressAt(tester.getTopLeft(text) + const Offset(20, 10));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('correct_selection')));
      await settle(tester);
      final field = find.byKey(const ValueKey('inline_edit_field'));
      expect(tester.widget<TextField>(field).controller!.text, 'Paragraph');
      await tester.enterText(field, 'Pages');
      await tester.tap(find.byKey(const ValueKey('edit_save')));
      await settle(tester);
      expect(await edited(), 'Pages of page 1.');
      expect(field, findsNothing);
      await tester.tap(find.text('Geri al'));
      await settle(tester);
      expect(await edited(), 'Paragraph of page 1.');

      // Dokununca açılan anlam penceresinden; vazgeçince değişmez.
      await tester.tapAt(tester.getTopLeft(text) + const Offset(30, 10));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('correct_word')));
      await settle(tester);
      await tester.enterText(field, 'x');
      await tester.tap(find.byKey(const ValueKey('edit_cancel')));
      await settle(tester);
      expect(await edited(), 'Paragraph of page 1.');
      expect(text, findsOneWidget);

      // Seçim menüsünden açılan Sözlük penceresinden de düzeltilir.
      await tester.longPressAt(tester.getTopLeft(text) + const Offset(20, 10));
      await settle(tester);
      await tester.tap(find.text('Sözlük'));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('correct_word')));
      await settle(tester);
      expect(field, findsOneWidget);
      expect(find.byKey(const ValueKey('hl_add')), findsNothing);
      await tester.pump(const Duration(seconds: 9));
    });

    for (final mode in ReaderMode.values) {
      testWidgets('Burada kaldım: işaretlenir, kitap oradan açılır ($mode)', (
        tester,
      ) async {
        final filler = List.filled(90, 'Some plain words go here.').join(' ');
        await open(
          tester,
          mode,
          textOf: (i) => 'Opening words $i. $filler Then zorblat$i came.',
        );
        Finder textOf(int i) => find.byWidgetPredicate(
          (w) =>
              w is RichText &&
              w.text.toPlainText().contains('Opening words $i'),
        );
        // Kelimenin ekrandaki yeri.
        Rect wordRect(int i, String word) {
          final p = tester.renderObject<RenderParagraph>(textOf(i));
          final at = p.text.toPlainText().indexOf(word);
          final box = p
              .getBoxesForSelection(
                TextSelection(baseOffset: at, extentOffset: at + word.length),
              )
              .first
              .toRect();
          return MatrixUtils.transformRect(p.getTransformTo(null), box);
        }

        Future<String?> saved() async =>
            (await tester.runAsync(db.readSettings))!['read_mark_$bookId'];
        Future<void> reopen() async {
          Navigator.of(tester.element(find.byType(PageTextView).first)).pop();
          await settle(tester);
          await settle(tester);
          expect(find.byType(PageTextView), findsNothing);
          ProviderScope.containerOf(tester.element(find.byType(BookWormApp)))
              .read(routerProvider)
              .push('/read/$bookId');
          await settle(tester);
          await settle(tester);
        }

        final ids = [
          for (final p in (await tester.runAsync(() => db.getPages(bookId)))!)
            p.id,
        ];

        // Basılı tutunca çıkan menüden işaretlenir, yeniden basınca kalkar.
        final flag = find.byKey(const ValueKey('mark_place'));
        await tester.longPressAt(wordRect(1, 'words').center);
        await settle(tester);
        await tester.tap(flag);
        await settle(tester);
        expect(await saved(), '${ids[0]}:8:words');
        expect(find.text('Kaldığın yer işaretlendi: words'), findsOneWidget);
        await tester.longPressAt(wordRect(1, 'words').center);
        await settle(tester);
        expect(find.byIcon(Icons.flag), findsOneWidget);
        await tester.tap(flag);
        await settle(tester);
        expect(await saved(), '');
        await tester.tap(find.text('Geri al'));
        await settle(tester);
        expect(await saved(), '${ids[0]}:8:words');

        // Sayfanın altındaki kelime: kitap açılınca görünür yerdedir.
        final offset = 'Opening words 2. $filler Then '.length;
        await tester.runAsync(
          () => db.writeSetting(
            'read_mark_$bookId',
            '${ids[1]}:$offset:zorblat2',
          ),
        );
        await reopen();
        expect(wordRect(2, 'zorblat2').center.dy, inInclusiveRange(80, 760));

        // Yer imleri listesinden de gidilir.
        await tester.runAsync(
          () => db.writeSetting('read_mark_$bookId', '${ids[0]}:8:words'),
        );
        await reopen();
        await tester.tapAt(const Offset(8, 400));
        await settle(tester);
        await tester.tap(find.byTooltip('Yer imleri').last);
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey('reading_place')));
        await settle(tester);
        expect(wordRect(1, 'words').center.dy, inInclusiveRange(20, 760));
        await tester.pump(const Duration(seconds: 9));
      });
    }

    testWidgets('Sözlük açılıp kapanınca seçim ve menü yerinde kalır', (
      tester,
    ) async {
      // Uygulama açıkken odak kaybı seçimi siler; testte de öyle olsun.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await open(tester, ReaderMode.paged);
      final word = find.descendant(
        of: find.byType(PageView),
        matching: find.byWidgetPredicate(
          (w) =>
              w is RichText &&
              w.text.toPlainText().contains('Paragraph of page 1.'),
        ),
      );
      await tester.longPressAt(tester.getTopLeft(word) + const Offset(20, 10));
      await settle(tester);
      await tester.tap(find.text('Sözlük'));
      await settle(tester);
      expect(find.text('Kartlara ekle'), findsOneWidget);
      // Pencere açıkken menü pencerenin üstünde görünmez.
      expect(find.byKey(const ValueKey('hl_add')), findsNothing);
      Navigator.of(tester.element(find.text('Kartlara ekle'))).pop();
      await settle(tester);
      // Seçim duruyor: Vurgula hâlâ çalışır.
      await tester.tap(find.byKey(const ValueKey('hl_add')));
      await settle(tester);
      final saved = await tester.runAsync(
        () => db.watchHighlights(bookId).first,
      );
      expect(saved!.single.content, 'Paragraph');
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets(
      'kelimeye dokununca anlam açılır, kaydedilen kelime işaretlenir',
      (tester) async {
        await open(tester, ReaderMode.scroll);
        RichText richOf(String text) => tester.widget<RichText>(
          find.byWidgetPredicate(
            (w) => w is RichText && w.text.toPlainText() == text,
          ),
        );
        final first = find.byWidgetPredicate(
          (w) =>
              w is RichText && w.text.toPlainText() == 'Paragraph of page 1.',
        );
        await tester.tapAt(tester.getTopLeft(first) + const Offset(30, 10));
        await settle(tester);
        expect(find.text('Kartlara ekle'), findsOneWidget);
        expect(find.text('paragraf, bölüntü, bölümce'), findsOneWidget);
        await tester.tap(find.text('paragraf, bölüntü, bölümce'));
        await tester.pump();
        await tester.tap(find.text('Kartlara ekle'));
        await settle(tester);
        final cards = await tester.runAsync(() => db.watchCards().first);
        expect(cards!.single.lemma, 'paragraph');
        expect(cards.single.meaning, 'paragraf, bölüntü, bölümce');
        expect(cards.single.contextSentence, 'Paragraph of page 1.');
        expect(find.text('Kaydettiğin anlam'), findsOneWidget);
        // Pencere kapanınca diğer sayfalardaki aynı kelimenin altı çizili.
        Navigator.of(tester.element(find.text('Kaydettiğin anlam'))).pop();
        await settle(tester);
        final spans = <TextSpan>[];
        richOf('Paragraph of page 2.').text.visitChildren((s) {
          if (s is TextSpan &&
              s.style?.decoration == TextDecoration.underline) {
            spans.add(s);
          }
          return true;
        });
        expect(spans.map((s) => s.text).join(), 'Paragraph');
        // Bakılan kelime pencere kapanınca da işaretli: okunan yer belli.
        String marked() {
          final out = StringBuffer();
          richOf('Paragraph of page 1.').text.visitChildren((s) {
            if (s is TextSpan &&
                s.style?.backgroundColor?.toARGB32() ==
                    lookedUpColor.withAlpha(235).toARGB32()) {
              out.write(s.text);
            }
            return true;
          });
          return out.toString();
        }

        expect(marked(), 'Paragraph');
        // Bir sonraki dokunuşta kalkar.
        await tester.tapAt(const Offset(200, 600));
        await settle(tester);
        expect(marked(), isEmpty);
        await tester.pump(const Duration(seconds: 9));
      },
    );
  });
}
