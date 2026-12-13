import 'dart:async';

import 'package:bookworm/app/app.dart';
import 'package:bookworm/app/router.dart';
import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/core/srs/card_type.dart';
import 'package:bookworm/features/cards/study_screen.dart';
import 'package:bookworm/features/cards/swipe_deck.dart';
import 'package:bookworm/features/book3d/book_open_route.dart';
import 'package:flutter/services.dart';
import 'package:bookworm/core/files/app_files.dart';
import 'package:bookworm/core/providers.dart';
import 'package:bookworm/core/settings/app_settings.dart';
import 'package:bookworm/features/book3d/book_box.dart';
import 'package:bookworm/features/bookshelf/shelf_drag.dart';
import 'package:bookworm/widgets/book_spine.dart';
import 'package:drift/drift.dart' show DatabaseConnection, Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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

  /// Drift gerçek zamanlı çalışır; sahte saatte beklemek yerine kısa bir
  /// gerçek bekleme yapıp sonra kareleri çiziyoruz.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Telefon boyutunda ekran (iPhone 15 benzeri).
  void phoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  Widget app({AppSettings settings = const AppSettings(uiLanguage: 'tr')}) =>
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          appFilesProvider.overrideWithValue(AppFiles.at('/tmp')),
          initialSettingsProvider.overrideWithValue(settings),
        ],
        child: const BookWormApp(),
      );

  testWidgets('boş kitaplık mesajı ve alt menü görünür', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    expect(find.text('Kitaplığın boş'), findsOneWidget);
    expect(find.bySemanticsLabel('Kartlar'), findsOneWidget);
    expect(find.bySemanticsLabel('Ayarlar'), findsOneWidget);
  });

  testWidgets('eklenen kitap listede görünür ve detayı açılır', (tester) async {
    await tester.runAsync(
      () => db.addBook(
        BooksCompanion.insert(
          title: 'I, Robot',
          author: const Value('Isaac Asimov'),
        ),
      ),
    );
    phoneSize(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    expect(find.text('I, Robot'), findsWidgets);
    await tester.tap(find.text('Isaac Asimov').first);
    await settle(tester);
    expect(
      find.textContaining('English'),
      findsOneWidget,
    ); // varsayılan kitap dili
    expect(find.text('Henüz sayfa yok'), findsOneWidget);
  });

  testWidgets('raf görünümü: kitap sürüklenip başka rafa taşınır', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await db.addBook(BooksCompanion.insert(title: 'Bir'));
      await db.addBook(BooksCompanion.insert(title: 'İki'));
    });
    phoneSize(tester);
    await tester.pumpWidget(
      app(
        settings: const AppSettings(
          uiLanguage: 'tr',
          libraryView: LibraryView.shelf,
        ),
      ),
    );
    await settle(tester);
    expect(find.byKey(const ValueKey('bookshelf')), findsOneWidget);
    // İki kitap da ilk rafta.
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('shelf_0')),
        matching: find.text('BIR'),
      ),
      findsOneWidget,
    );
    final from = tester.getCenter(find.byKey(const ValueKey('shelf_book_1')));
    final to = tester.getCenter(find.byKey(const ValueKey('shelf_1')));
    final g = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 600));
    await g.moveTo(to);
    await tester.pump();
    await g.moveTo(to + const Offset(1, 0));
    await tester.pump();
    await g.up();
    await settle(tester);
    final moved = await tester.runAsync(() => db.getBook(1));
    expect(moved?.shelf, 1);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('shelf_1')),
        matching: find.byKey(const ValueKey('shelf_book_1')),
      ),
      findsOneWidget,
    );
  });

  testWidgets('raf görünümü: tabana yatırma, yığın, sıra değiştirme, dikme', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await db.addBook(BooksCompanion.insert(title: 'Bir'));
      await db.addBook(BooksCompanion.insert(title: 'İki'));
    });
    phoneSize(tester);
    await tester.pumpWidget(
      app(
        settings: const AppSettings(
          uiLanguage: 'tr',
          libraryView: LibraryView.shelf,
        ),
      ),
    );
    await settle(tester);
    final shelf = tester.getRect(find.byKey(const ValueKey('shelf_0')));
    Offset centerOf(int id) =>
        tester.getCenter(find.byKey(ValueKey('shelf_book_$id')));
    // Elde sürüklenirken kitap yatık mı görünüyor.
    late bool flat;
    Future<void> drag(int id, Offset to) async {
      final g = await tester.startGesture(centerOf(id));
      await tester.pump(const Duration(milliseconds: 600));
      await g.moveTo(to);
      await tester.pump();
      await g.moveTo(to + const Offset(1, 0));
      await tester.pump();
      final held = tester.widget<DraggedBook>(
        find.byKey(const ValueKey('drag_book')),
      );
      flat = held.lying.value;
      await g.up();
      await settle(tester);
      await tester.pump(const Duration(seconds: 1));
    }

    Future<int?> on(int id) async =>
        (await tester.runAsync(() => db.getBook(id)))!.stackedOn;

    // Dik kitabın üstünde, rafın üst yarısında: yatmaz, dik kalır.
    await drag(2, Offset(centerOf(1).dx, shelf.top + shelf.height * 0.2));
    expect(flat, isFalse);
    expect(await on(2), isNull);
    // Ortası tabanın altına inince (alttaki rafın üst kısmında) yatar.
    final middle = shelf.center.dx;
    await drag(2, Offset(middle, shelf.bottom + 12));
    expect(flat, isTrue);
    expect(await on(2), 2);
    expect((await tester.runAsync(() => db.getBook(2)))!.shelf, 0);
    // Yatık kitabın üstüne, yüksekten: yığının üstüne yatar.
    await drag(1, Offset(centerOf(2).dx, shelf.center.dy));
    expect(flat, isTrue);
    expect(await on(1), 2);
    // Yığının içinde en alta: sıraları değişir.
    await drag(1, Offset(centerOf(2).dx, shelf.bottom - 12));
    expect(await on(1), isNull);
    expect(await on(2), 1);
    expect(centerOf(2).dy, lessThan(centerOf(1).dy));
    // Yığının dışında, rafın ortasında: yeniden dikilir; kalan yatık durur.
    await drag(2, Offset(shelf.left + 22, shelf.center.dy));
    expect(flat, isFalse);
    expect(await on(2), isNull);
    expect(await on(1), 1);
  });

  testWidgets('raf: kitap tutulan yerden taşınır, dörtte biri inince yatar', (
    tester,
  ) async {
    await tester.runAsync(() async {
      for (final t in ['Bir', 'İki', 'Üç']) {
        await db.addBook(BooksCompanion.insert(title: t));
      }
      // 3 tek başına yatık, ikinci rafta.
      await db.saveShelfLayout(
        [
          [1, 2],
          [3],
        ],
        {3: []},
        {1: 0, 2: 330, 3: 20},
      );
    });
    phoneSize(tester);
    await tester.pumpWidget(
      app(
        settings: const AppSettings(
          uiLanguage: 'tr',
          libraryView: LibraryView.shelf,
        ),
      ),
    );
    await settle(tester);
    await tester.pump(const Duration(seconds: 2));
    final shelf = tester.getRect(find.byKey(const ValueKey('shelf_0')));
    final floor = shelf.bottom - 16;
    RenderBox spine(Finder of) => tester.renderObject<RenderBox>(
      find.descendant(of: of, matching: find.byType(BookSpine)),
    );
    final held = find.byKey(const ValueKey('drag_book'));
    // Ucundan (üstten %10) tutulan kitap: dik, eğik ve yatık.
    for (final id in [1, 2, 3]) {
      if (id > 1) {
        // 2: sağında boşluk, belirgin eğik. 3: üst rafta yatık.
        await tester.runAsync(
          () => db.saveShelfLayout(
            id == 2
                ? [
                    [1, 2],
                    [3],
                  ]
                : [
                    [3],
                    [1, 2],
                  ],
            {3: []},
            {1: 0, 2: 200, 3: 20},
          ),
        );
        await settle(tester);
        await tester.pump(const Duration(seconds: 2));
      }
      final book = spine(find.byKey(ValueKey('shelf_book_$id')));
      final size = book.size;
      final grab = Offset(size.width * 0.7, size.height * 0.1);
      final finger = book.localToGlobal(grab);
      final middle = book.localToGlobal(size.center(Offset.zero));
      final g = await tester.startGesture(finger);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();
      // İlk anda kitap raftaki yerinde: sıçrama yok.
      var box = spine(held);
      expect(
        (box.localToGlobal(size.center(Offset.zero)) - middle).distance,
        lessThan(1),
        reason: 'kitap $id tutulunca yerinden oynadı',
      );
      await tester.pump(const Duration(milliseconds: 300));
      if (id == 1) {
        // Dik kitabın alt ucu tabanın altına iner: dörtte birine kadar dik.
        Future<bool> sunk(double share) async {
          final foot = finger.dy + size.height * 0.9;
          final to = finger + Offset(150, floor - foot + size.height * share);
          await g.moveTo(to);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          box = spine(held);
          // Parmak hep kitabın aynı noktasında.
          expect((box.localToGlobal(grab) - to).distance, lessThan(1));
          return tester.widget<DraggedBook>(held).lying.value;
        }

        expect(await sunk(0.15), isFalse);
        expect(await sunk(0.32), isTrue);
        expect(await sunk(0), isFalse);
      }
      await g.moveTo(finger);
      await g.up();
      await settle(tester);
      await tester.pump(const Duration(seconds: 2));
    }
  });

  testWidgets(
    'raf: başka rafa taşınan kitap bırakıldığı yerden düşüp devrilir',
    (tester) async {
      await tester.runAsync(() async {
        for (final t in ['Bir', 'İki', 'Üç', 'Dört']) {
          await db.addBook(BooksCompanion.insert(title: t));
        }
        await db.saveShelfLayout(
          [
            [1, 2, 3],
            [4],
          ],
          const {},
          {4: 0, 1: 0, 2: 28, 3: 56},
        );
      });
      phoneSize(tester);
      await tester.pumpWidget(
        app(
          settings: const AppSettings(
            uiLanguage: 'tr',
            libraryView: LibraryView.shelf,
          ),
        ),
      );
      await settle(tester);
      await tester.pump(const Duration(seconds: 2));
      final target = tester.getRect(find.byKey(const ValueKey('shelf_1')));
      final moved = find.descendant(
        of: find.byKey(const ValueKey('shelf_1')),
        matching: find.byKey(const ValueKey('shelf_book_2')),
      );
      // Kitabın üst köşesinin yeri: hem düşme hem devrilme onu oynatır.
      Offset top() => tester
          .renderObject<RenderBox>(
            find.descendant(of: moved, matching: find.byType(BookSpine)),
          )
          .localToGlobal(Offset.zero);
      // Eğimi (yönü fark etmez): kitabın hangi yana düşeceği rastgele.
      double tilt() {
        final box = tester.renderObject<RenderBox>(
          find.descendant(of: moved, matching: find.byType(BookSpine)),
        );
        final side =
            box.localToGlobal(Offset(0, box.size.height)) -
            box.localToGlobal(Offset.zero);
        return (side.dx / side.distance).abs();
      }

      final g = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey('shelf_book_2'))),
      );
      await tester.pump(const Duration(milliseconds: 600));
      final to = Offset(target.left + 200, target.center.dy - 20);
      await g.moveTo(to);
      await tester.pump();
      await g.moveTo(to + const Offset(1, 0));
      await tester.pump();
      // Telefonda veritabanı yazılana kadar birkaç kare çizilir: yazma bekletilir.
      final gate = Completer<void>();
      late Future<void> blocked;
      await tester.runAsync(() async {
        final started = Completer<void>();
        blocked = db.transaction(() async {
          started.complete();
          await gate.future;
        });
        await started.future;
      });
      await g.up();
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(moved, findsNothing);
      await tester.runAsync(() async {
        gate.complete();
        await blocked;
      });
      final path = <Offset>[];
      final tilts = <double>[];
      for (var i = 0; i < 120; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 2)),
        );
        await tester.pump(const Duration(milliseconds: 16));
        if (moved.evaluate().isNotEmpty) {
          path.add(top());
          tilts.add(tilt());
        }
      }
      // Sekmez: rafa değdikten sonra eğimi hep artar, hiç geri dönmez. İlk
      // kare ölçüm karesidir, kitap görünmez.
      final lean = tilts.skip(1).toList();
      final upright = lean.indexOf(lean.reduce((a, b) => a < b ? a : b));
      for (var i = upright + 1; i < lean.length; i++) {
        expect(lean[i], greaterThanOrEqualTo(lean[i - 1] - 1e-6));
      }
      // Yerine birden değil, kare kare iner ve devrilir.
      expect({for (final p in path) p.dx.round()}.length, greaterThan(10));
      expect(
        path
            .skip(1)
            .map((p) => (p - path.last).distance)
            .reduce((a, b) => a > b ? a : b),
        greaterThan(30),
      );
    },
  );

  testWidgets('raf: incelenen kitap tam raftaki yerine döner', (tester) async {
    await tester.runAsync(() async {
      for (final t in ['Bir', 'İki', 'Üç', 'Dört']) {
        await db.addBook(BooksCompanion.insert(title: t));
      }
      // 1 ve 4 dik, 2 eğik; 3 yatık.
      await db.saveShelfLayout(
        [
          [3],
          [1, 4, 2],
        ],
        {3: []},
        {1: 0, 4: 27.3, 2: 170, 3: 20},
      );
    });
    phoneSize(tester);
    await tester.pumpWidget(
      app(
        settings: const AppSettings(
          uiLanguage: 'tr',
          libraryView: LibraryView.shelf,
        ),
      ),
    );
    await settle(tester);
    await tester.pump(const Duration(seconds: 2));
    // Sırtın ekrandaki dört köşesi.
    List<Offset> corners(Finder of) {
      final box = tester.renderObject<RenderBox>(
        find.descendant(of: of, matching: find.byType(BookSpine)),
      );
      final s = box.size;
      return [
        for (final c in [
          Offset.zero,
          Offset(s.width, 0),
          Offset(0, s.height),
          Offset(s.width, s.height),
        ])
          box.localToGlobal(c),
      ];
    }

    double gap(List<Offset> a, List<Offset> b) =>
        [for (var i = 0; i < 4; i++) (a[i] - b[i]).distance]
            .reduce((a, b) => a > b ? a : b);

    for (final id in [1, 2, 3]) {
      final onShelf = find.byKey(ValueKey('shelf_book_$id'));
      final flying = find.byKey(const ValueKey(BookFace.spine));
      final before = corners(onShelf);
      await tester.tap(onShelf);
      await tester.pump();
      await tester.pump();
      await settle(tester);
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.byKey(const ValueKey('preview_close')));
      await tester.pump();
      var last = <Offset>[];
      var frames = 0;
      while (flying.evaluate().isNotEmpty && frames++ < 200) {
        last = corners(flying);
        await tester.pump(const Duration(milliseconds: 8));
        // Uçan kitap gitmeden raftaki görünür: arada boş kare yok.
        if (flying.evaluate().isEmpty) {
          final hidden = find.ancestor(
            of: find.descendant(of: onShelf, matching: find.byType(BookSpine)),
            matching: find.byWidgetPredicate(
              (w) => w is Opacity && w.opacity == 0,
            ),
          );
          expect(hidden, findsNothing, reason: 'kitap $id');
        }
      }
      // Son karede tam rafındaki yerinde, boyunda ve açısında; raftaki
      // kitap görününce hiçbir şey oynamaz.
      expect(frames, greaterThan(20));
      expect(gap(last, before), lessThan(0.5), reason: 'kitap $id');
      expect(gap(corners(onShelf), before), lessThan(0.5));
      await tester.pump(const Duration(seconds: 2));
      expect(gap(corners(onShelf), before), lessThan(0.5));
    }
  });

  testWidgets('raftaki kitaba dokununca 3B önizleme açılır', (tester) async {
    await tester.runAsync(() async {
      final id = await db.addBook(BooksCompanion.insert(title: 'Bir'));
      final p = await db.addPage(id, 'p.jpg');
      await db.updatePage(
        p,
        const PagesCompanion(
          ocrText: Value('Arrakis was a desert planet.'),
          ocrStatus: Value(OcrStatus.done),
        ),
      );
    });
    phoneSize(tester);
    await tester.pumpWidget(
      app(
        settings: const AppSettings(
          uiLanguage: 'tr',
          libraryView: LibraryView.shelf,
          // Tek sayfalık kitap okununca "Son sayfa" rozeti kutlanmasın.
          badgesEarned: {'bookFinished': '2026-01-01'},
        ),
      ),
    );
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('shelf_book_1')));
    await settle(tester);
    expect(find.byKey(const ValueKey('book3d')), findsOneWidget);
    expect(find.text('Okumaya başla'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('preview_close')));
    await settle(tester);
    expect(find.byKey(const ValueKey('book3d')), findsNothing);
    expect(find.byKey(const ValueKey('bookshelf')), findsOneWidget);
    // Okumaya başla: kitap açılır; okumadan dönünce önizleme yerinde.
    await tester.tap(find.byKey(const ValueKey('shelf_book_1')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('preview_read')));
    for (var i = 0; i < 4; i++) {
      await settle(tester);
    }
    expect(find.byType(BookOpenTransition), findsOneWidget);
    expect(find.textContaining('Arrakis'), findsWidgets);
    Navigator.of(tester.element(find.textContaining('Arrakis').first)).pop();
    for (var i = 0; i < 3; i++) {
      await settle(tester);
    }
    expect(find.byKey(const ValueKey('preview_read')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('preview_close')));
    await settle(tester);
    // Kitap detayına geçince kitap detaydakinin üstüne iner.
    await tester.tap(find.byKey(const ValueKey('shelf_book_1')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('preview_details')));
    await settle(tester);
    expect(find.byKey(const ValueKey('detail_book3d')), findsOneWidget);
    expect(find.byKey(const ValueKey('preview_details')), findsNothing);
  });

  testWidgets('detay: bütün sayfalar taranınca tarama tamam görünür', (
    tester,
  ) async {
    late int id;
    Future<void> scan(int n) async {
      for (var i = 0; i < n; i++) {
        await db.addPage(id, 'p.jpg');
      }
    }

    await tester.runAsync(() async {
      id = await db.addBook(
        BooksCompanion.insert(title: 'I, Robot', totalPages: const Value(5)),
      );
      await scan(3);
    });
    phoneSize(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    ProviderScope.containerOf(tester.element(find.byType(BookWormApp)))
        .read(routerProvider)
        .go('/library/book/$id');
    await settle(tester);
    String facts() => tester
        .widget<Text>(find.byKey(const ValueKey('book_facts')))
        .textSpan!
        .toPlainText(includePlaceholders: false);
    expect(facts(), 'English · 3 / 5 tarandı');
    expect(find.byKey(const ValueKey('scan_complete')), findsNothing);
    // Önsöz ve içindekilerle girilen sayıyı geçebilir.
    // Ekran açıkken beklenmez: ekranın sorguları sahte saatte ilerler, kare
    // çizilmeden yazma da bitmez.
    unawaited(scan(4));
    await settle(tester);
    await settle(tester);
    expect(facts(), 'English · 7 sayfa tarandı');
    expect(find.byKey(const ValueKey('scan_complete')), findsOneWidget);
    expect(find.text('Taranıyor'), findsNothing);
  });

  testWidgets('sayfalar galeride: simgeler, yerini değiştirme, silme', (
    tester,
  ) async {
    late int id;
    final p = <int>[];
    await tester.runAsync(() async {
      id = await db.addBook(BooksCompanion.insert(title: 'I, Robot'));
      for (var i = 0; i < 4; i++) {
        p.add(await db.addPage(id, 'p$i.jpg'));
        await db.updatePage(
          p[i],
          PagesCompanion(
            imagePath: const Value(null),
            ocrStatus: const Value(OcrStatus.done),
            isToc: Value(i == 0),
            printedPageNo: Value(i == 1 ? 1 : null),
          ),
        );
      }
    });
    phoneSize(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    ProviderScope.containerOf(tester.element(find.byType(BookWormApp)))
        .read(routerProvider)
        .go('/library/book/$id');
    await settle(tester);
    Finder tile(int i) => find.byKey(ValueKey('page_tile_${p[i]}'));
    // Yan yana dururlar.
    expect(tester.getTopLeft(tile(0)).dy, tester.getTopLeft(tile(1)).dy);
    expect(find.byKey(ValueKey('toc_badge_${p[0]}')), findsOneWidget);
    expect(find.byKey(ValueKey('first_badge_${p[1]}')), findsOneWidget);
    expect(find.byKey(ValueKey('first_badge_${p[2]}')), findsNothing);

    List<int>? order;
    Future<void> readOrder() async {
      unawaited(
        db.watchPages(id).first.then((l) => order = [for (final x in l) x.id]),
      );
      await settle(tester);
    }

    await tester.longPress(tile(3));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('move_page')));
    await settle(tester);
    expect(find.textContaining('nereye gelsin?'), findsOneWidget);
    await tester.tap(tile(1));
    await settle(tester);
    await readOrder();
    expect(order, [p[0], p[3], p[1], p[2]]);
    expect(find.textContaining('nereye gelsin?'), findsNothing);

    await tester.longPress(tile(2));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('delete_page')));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Sil'));
    await settle(tester);
    await readOrder();
    expect(order, [p[0], p[3], p[1]]);
  });

  testWidgets('kitap detayından okumaya kitap açılarak geçilir', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final id = await db.addBook(BooksCompanion.insert(title: 'Dune'));
      final p = await db.addPage(id, 'p.jpg');
      await db.updatePage(
        p,
        const PagesCompanion(
          ocrText: Value('Arrakis was a desert planet.'),
          ocrStatus: Value(OcrStatus.done),
        ),
      );
    });
    phoneSize(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    await tester.tap(find.text('Dune').first);
    await settle(tester);
    expect(find.byKey(const ValueKey('detail_book3d')), findsOneWidget);
    // Kitaba dokunmak da okumayı açar.
    await tester.tap(find.byKey(const ValueKey('detail_book3d')));
    await settle(tester);
    // Kitap açılırken kapak geçişin üstünde.
    expect(find.byType(BookOpenTransition), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await settle(tester);
    }
    expect(find.textContaining('Arrakis'), findsWidgets);
    // Kısa kaydırma geri götürmez.
    final edge = find.byKey(const ValueKey('book_close_edge'));
    await tester.timedDrag(
      edge,
      const Offset(60, 0),
      const Duration(seconds: 1),
    );
    for (var i = 0; i < 3; i++) {
      await settle(tester);
    }
    expect(find.textContaining('Arrakis'), findsWidgets);
    expect(find.byKey(const ValueKey('detail_book3d')), findsNothing);
    // Soldan kaydırınca kitap kapanır, detaya dönülür.
    await tester.timedDrag(
      edge,
      const Offset(300, 0),
      const Duration(seconds: 1),
    );
    for (var i = 0; i < 3; i++) {
      await settle(tester);
    }
    expect(find.byKey(const ValueKey('detail_book3d')), findsOneWidget);
  });

  testWidgets('raf menüsü: tema seçilir, raflar sıralanır', (tester) async {
    await tester.runAsync(() async {
      await db.addBook(BooksCompanion.insert(title: 'Zeta'));
      await db.addBook(BooksCompanion.insert(title: 'Alfa'));
    });
    phoneSize(tester);
    await tester.pumpWidget(
      app(
        settings: const AppSettings(
          uiLanguage: 'tr',
          libraryView: LibraryView.shelf,
        ),
      ),
    );
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('shelf_menu')));
    await settle(tester);
    await tester.tap(find.text('Raf teması'));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('shelf_theme_white')));
    await settle(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byKey(const ValueKey('bookshelf'))),
    );
    expect(container.read(settingsProvider).shelfTheme, ShelfTheme.white);
    await tester.tap(find.byKey(const ValueKey('shelf_menu')));
    await settle(tester);
    await tester.tap(find.text('Rafları sırala'));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('sort_title')));
    await settle(tester);
    expect(find.text('Raflar sıralandı'), findsOneWidget);
    final books = await tester.runAsync(db.getBooks);
    final alfa = books!.firstWhere((b) => b.title == 'Alfa');
    final zeta = books.firstWhere((b) => b.title == 'Zeta');
    expect((alfa.shelf, alfa.shelfOrder), (0, 0));
    expect((zeta.shelf, zeta.shelfOrder), (0, 1));
  });

  testWidgets('görünüm menüsünde raf seçilir', (tester) async {
    await tester.runAsync(
      () => db.addBook(BooksCompanion.insert(title: 'Bir')),
    );
    phoneSize(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('library_view_menu')));
    await settle(tester);
    await tester.tap(find.text('Raf'));
    await settle(tester);
    expect(find.byKey(const ValueKey('bookshelf')), findsOneWidget);
    // Boş rafa basılı tut, kaldır: 3 raftan 2 kalır.
    await tester.longPress(find.byKey(const ValueKey('shelf_1')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('remove_shelf')));
    await settle(tester);
    expect(find.text('Raf kaldırıldı'), findsOneWidget);
    expect(find.byKey(const ValueKey('shelf_2')), findsNothing);
    // Kaydırınca sil düğmesi belirir; dışarı dokununca kapanır, raf kalır.
    await tester.drag(
      find.byKey(const ValueKey('shelf_1')),
      const Offset(-120, 0),
    );
    await settle(tester);
    expect(find.byKey(const ValueKey('delete_shelf_1')), findsOneWidget);
    await tester.tapAt(const Offset(10, 120));
    await settle(tester);
    expect(find.byKey(const ValueKey('delete_shelf_1')), findsNothing);
    expect(find.byKey(const ValueKey('shelf_1')), findsOneWidget);
    // Yeniden kaydır, düğmeye bas: raf kaldırılır.
    await tester.drag(
      find.byKey(const ValueKey('shelf_1')),
      const Offset(-120, 0),
    );
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('delete_shelf_1')));
    await settle(tester);
    expect(find.byKey(const ValueKey('shelf_1')), findsNothing);
    // Kitaplı raf kaldırılamaz.
    expect(find.byKey(const ValueKey('shelf_0')), findsOneWidget);
  });

  testWidgets('uzun sayfa listesinde Sayfa tara düğmesi üstte kalır', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final id = await db.addBook(BooksCompanion.insert(title: 'Uzun'));
      for (var i = 0; i < 40; i++) {
        await db.addPage(id, 'p$i.jpg');
      }
    });
    phoneSize(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    await tester.tap(find.text('Uzun').first);
    await settle(tester);
    await tester.drag(find.byType(NestedScrollView), const Offset(0, -3000));
    await settle(tester);
    expect(find.text('Sayfa tara').hitTestable(), findsOneWidget);
  });

  testWidgets('sayfa görüntüleyicide kaydırınca sonraki sayfanın metni', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final id = await db.addBook(BooksCompanion.insert(title: 'Kaydır'));
      for (var i = 1; i <= 3; i++) {
        final pid = await db.addPage(id, 'p$i.jpg');
        await db.updatePage(
          pid,
          PagesCompanion(
            ocrText: Value('Metin $i'),
            ocrStatus: const Value(OcrStatus.done),
          ),
        );
      }
    });
    phoneSize(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    await tester.tap(find.text('Kaydır').first);
    await settle(tester);
    await tester.tap(find.text('Metin 1').first);
    await settle(tester);
    expect(find.text('1 / 3'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('pageViewer')),
        matching: find.text('Metin 1'),
      ),
      findsWidgets,
    );
    await tester.fling(
      find.byKey(const ValueKey('pageViewer')),
      const Offset(-300, 0),
      1000,
    );
    await settle(tester);
    expect(find.text('2 / 3'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('pageViewer')),
        matching: find.text('Metin 2'),
      ),
      findsWidgets,
    );
  });

  testWidgets('kartlar: rozet, çalış, cevaplar sonraki tekrarı belirler', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final id = await db.addBook(BooksCompanion.insert(title: 'I, Robot'));
      for (final w in ['run', 'robot']) {
        await db.addCard(
          CardsCompanion.insert(
            bookId: Value(id),
            surfaceForm: w == 'run' ? 'running' : w,
            lemma: w,
            meaning: w == 'run' ? 'koşmak' : 'robot',
            contextSentence: Value(
              w == 'run' ? 'He was running home.' : 'A robot.',
            ),
          ),
        );
      }
    });
    phoneSize(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    // Alt menüde bugünkü kart sayısı.
    expect(find.text('2'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('nav_1')));
    await settle(tester);
    expect(find.text('Bugün 2 kart'), findsOneWidget);
    await tester.tap(find.text('Çalış'));
    await settle(tester);
    expect(find.text('run'), findsWidgets);
    await tester.tap(find.text('Cevabı göster'));
    await settle(tester);
    expect(find.text('koşmak'), findsOneWidget);
    await tester.tap(find.text('Bildim'));
    await settle(tester);
    // İkinci kartı bilemedin: oturum sonunda yeniden sorulur.
    await tester.tap(find.text('Cevabı göster'));
    await settle(tester);
    await tester.tap(find.text('Bilemedim'));
    await settle(tester);
    expect(find.text('robot'), findsWidgets);
    await tester.tap(find.text('Cevabı göster'));
    await settle(tester);
    await tester.tap(find.text('Bildim'));
    await settle(tester);
    expect(find.text('Bugünlük bitti!'), findsOneWidget);
    // Oturum özeti: 2 bildim, 0 zorlandım, 1 bilemedim; en uzun kombo 1.
    final summary = find.byKey(const ValueKey('study_summary'));
    expect(
      find.descendant(of: summary, matching: find.text('2')),
      findsOneWidget,
    );
    expect(find.text('En uzun kombo ×1'), findsOneWidget);
    final cards = await tester.runAsync(() => db.watchCards().first);
    final run = cards!.firstWhere((c) => c.lemma == 'run');
    expect(run.interval, 1);
    expect(run.dueAt!.isAfter(DateTime.now()), isTrue);
    final robot = cards.firstWhere((c) => c.lemma == 'robot');
    expect(robot.lapses, 1);
    expect(robot.interval, 1);
  });

  testWidgets('kart kaydırılarak cevaplanır, son cevap geri alınır', (
    tester,
  ) async {
    await tester.runAsync(() async {
      for (final w in ['run', 'robot', 'tree']) {
        await db.addCard(
          CardsCompanion.insert(surfaceForm: w, lemma: w, meaning: 'm_$w'),
        );
      }
    });
    phoneSize(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('nav_1')));
    await settle(tester);
    await tester.tap(find.text('Çalış'));
    await settle(tester);
    expect(find.text('3 kart kaldı', findRichText: true), findsNothing);
    final card = find.byType(SwipeCard);
    // Kısa sürükleme sayılmaz: kart yerine döner.
    await tester.drag(card, const Offset(40, 0));
    await settle(tester);
    expect(find.textContaining('3 kart kaldı'), findsOneWidget);
    // Cevap görülmeden sağa: bildim.
    await tester.drag(card, const Offset(300, 0));
    await settle(tester);
    expect(find.textContaining('2 kart kaldı'), findsOneWidget);
    // Yukarı: zorlandım.
    await tester.drag(find.byType(SwipeCard), const Offset(0, -400));
    await settle(tester);
    expect(find.textContaining('1 kart kaldı'), findsOneWidget);
    var cards = await tester.runAsync(() => db.watchCards().first);
    final hardOne = cards!.firstWhere(
      (c) => c.lastReviewedAt != null && c.repetitions == 1 && c.ease < 2.5,
    );
    // Geri al: zorlandım cevabı silinir, kart yeniden sorulur.
    await tester.tap(find.byKey(const ValueKey('study_undo')));
    await settle(tester);
    expect(find.textContaining('2 kart kaldı'), findsOneWidget);
    cards = await tester.runAsync(() => db.watchCards().first);
    final restored = cards!.firstWhere((c) => c.id == hardOne.id);
    expect(restored.lastReviewedAt, isNull);
    expect(restored.repetitions, 0);
    final reviewedToday = await tester.runAsync(() => db.watchActivity().first);
    expect(reviewedToday!.values.single.cardsReviewed, 1);
  });

  testWidgets('uzun, kayan kart da yukarı atılır', (tester) async {
    await tester.runAsync(() async {
      for (final w in ['run', 'tree']) {
        await db.addCard(
          CardsCompanion.insert(
            surfaceForm: w,
            lemma: w,
            meaning: List.filled(40, 'uzun bir anlam satırı').join('\n'),
          ),
        );
      }
    });
    phoneSize(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('nav_1')));
    await settle(tester);
    await tester.tap(find.text('Çalış'));
    await settle(tester);
    await tester.tap(find.text('Cevabı göster'));
    await settle(tester);
    // Önce içerik sonuna kadar kayar, sonra kart kalkar ve atılır.
    await tester.drag(
      find.byType(SingleChildScrollView).last,
      const Offset(0, -3000),
    );
    await settle(tester);
    expect(find.textContaining('1 kart kaldı'), findsOneWidget);
  });

  testWidgets('çalışırken karta cihazda çeviri eklenir ve sözlüğe kaydedilir', (
    tester,
  ) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('bookworm/speech'),
      (call) async => call.method == 'translate' ? 'Koşmak' : null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('bookworm/speech'),
        null,
      ),
    );
    await tester.runAsync(
      () => db.addCard(
        CardsCompanion.insert(
          surfaceForm: 'running',
          lemma: 'run',
          meaning: 'to move quickly on foot',
        ),
      ),
    );
    phoneSize(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('nav_1')));
    await settle(tester);
    await tester.tap(find.text('Çalış'));
    await settle(tester);
    await tester.tap(find.text('Cevabı göster'));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('study_translate')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('card_translate_device')));
    await settle(tester);
    await tester.tap(find.widgetWithText(ActionChip, 'koşmak'));
    await tester.pump();
    expect(find.text('Seçtiğin çevirileri sözlüğe de ekle'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('card_meaning_save')));
    await settle(tester);
    expect(find.text('koşmak'), findsOneWidget);
    expect(find.text('to move quickly on foot'), findsOneWidget);
    final cards = await tester.runAsync(() => db.watchCards().first);
    expect(cards!.single.meaning, 'koşmak; to move quickly on foot');
    final words = await tester.runAsync(() => db.watchUserWords().first);
    expect(words!.single.meaning, 'koşmak');
  });

  testWidgets('seri düğmesi haftalık özeti açar', (tester) async {
    await tester.runAsync(
      () => db.addActivity(DateTime.now(), seconds: 300, cards: 4),
    );
    phoneSize(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('streak_button')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('streak_button')));
    await settle(tester);
    expect(find.text('1 gün seri'), findsWidgets);
    expect(find.text('Bu hafta'), findsOneWidget);
    expect(find.text('5'), findsWidgets);
    // Günlük hedef (20 kart) halkası.
    expect(find.byKey(const ValueKey('summary_goal_ring')), findsOneWidget);
    expect(find.text('Hedefe 16 kart kaldı'), findsOneWidget);
  });

  testWidgets('günlük hedef dolunca kutlanır, özette görünür', (tester) async {
    await tester.runAsync(() async {
      for (final w in ['run', 'robot']) {
        await db.addCard(
          CardsCompanion.insert(surfaceForm: w, lemma: w, meaning: 'm_$w'),
        );
      }
    });
    phoneSize(tester);
    await tester.pumpWidget(
      app(settings: const AppSettings(uiLanguage: 'tr', dailyGoal: 2)),
    );
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('nav_1')));
    await settle(tester);
    await tester.tap(find.text('Çalış'));
    await settle(tester);
    expect(find.byKey(const ValueKey('study_goal_ring')), findsOneWidget);
    await tester.tap(find.text('Cevabı göster'));
    await settle(tester);
    await tester.tap(find.text('Bildim'));
    await settle(tester);
    expect(find.byKey(const ValueKey('goal_reached')), findsNothing);
    await tester.tap(find.text('Cevabı göster'));
    await settle(tester);
    await tester.tap(find.text('Bildim'));
    await settle(tester);
    expect(find.byKey(const ValueKey('goal_reached')), findsOneWidget);
    expect(find.text('Bugünkü hedef tamam'), findsOneWidget);
  });

  testWidgets('boşluk doldurma kartı: cümlede kelime gizli, cevapta görünür', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await db.addCard(
        CardsCompanion.insert(
          surfaceForm: 'running',
          lemma: 'run',
          meaning: 'koşmak',
          contextSentence: const Value('He was running home.'),
        ),
      );
    });
    phoneSize(tester);
    await tester.pumpWidget(
      app(
        settings: const AppSettings(
          uiLanguage: 'tr',
          studyCardTypes: {StudyCardType.cloze},
        ),
      ),
    );
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('nav_1')));
    await settle(tester);
    await tester.tap(find.text('Çalış'));
    await settle(tester);
    expect(find.byKey(const ValueKey('card_type_cloze')), findsOneWidget);
    expect(
      find.text('He was r______ home.', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(StudyScreen),
        matching: find.text('koşmak'),
      ),
      findsNothing,
    );
    await tester.tap(find.text('Cevabı göster'));
    await settle(tester);
    expect(
      find.text('He was running home.', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(StudyScreen),
        matching: find.text('koşmak'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('ayarlarda kart ve veri bölümleri', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('nav_2')));
    await settle(tester);
    await tester.scrollUntilVisible(find.text('Çekim hassasiyeti'), 200);
    await tester.scrollUntilVisible(
      find.text('Sayfa fotoğraflarını sakla'),
      200,
    );
    await tester.scrollUntilVisible(find.text('20 kart'), 200);
    expect(find.text('Günlük hedef'), findsOneWidget);
    expect(find.text('20 kart'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Yedekten geri yükle'), 200);
    expect(find.text('Kartları dışa aktar'), findsOneWidget);
    expect(find.text('Yedekten geri yükle'), findsOneWidget);
  });
}
