import 'package:bookworm/app/app.dart';
import 'package:bookworm/core/badges/badges.dart';
import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/core/files/app_files.dart';
import 'package:bookworm/core/providers.dart';
import 'package:bookworm/core/settings/app_settings.dart';
import 'package:bookworm/features/bookshelf/shelf_book_preview.dart';
import 'package:bookworm/features/room/room_catalog.dart';
import 'package:bookworm/features/room/room_painter.dart' show sunOffWindow;
import 'package:bookworm/features/room/room_scene.dart';
import 'package:bookworm/features/room/room_spots.dart';
import 'package:bookworm/features/room/sun.dart';
import 'package:bookworm/features/room/weather.dart';
import 'package:bookworm/features/room/weather_service.dart';
import 'package:drift/drift.dart' show DatabaseConnection, Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('güneş', () {
    // Türkiye saati (UTC+3), Ankara boylamı.
    DateTime at(int month, int hour, [int minute = 0]) =>
        DateTime.utc(2026, month, 15, hour - 3, minute);
    SunPosition sun(DateTime utc) => sunAt(utc, longitude: 32.8);

    test('yazın öğlen yüksek, gece yarısı ufkun altında', () {
      expect(sun(at(6, 13)).elevation, greaterThan(65));
      expect(sun(at(6, 0)).elevation, lessThan(-20));
    });

    test('kışın öğlen yazdan alçak', () {
      expect(sun(at(12, 12, 30)).elevation, inInclusiveRange(20, 32));
    });

    test('sabah doğuda, akşam batıda', () {
      expect(sun(at(6, 8)).azimuth, inInclusiveRange(60, 110));
      expect(sun(at(6, 18)).azimuth, inInclusiveRange(250, 300));
    });

    test('Haziranda gün batımı 20:00 dolayında', () {
      expect(sun(at(6, 19, 45)).elevation, greaterThan(0));
      expect(sun(at(6, 20, 30)).elevation, lessThan(0));
    });

    test('lambalar hava kararınca yanar, istenirse elle', () {
      expect(RoomLight.at((elevation: 40, azimuth: 180)).lamps, 0);
      expect(RoomLight.at((elevation: -10, azimuth: 300)).lamps, 1);
      expect(RoomLight.at((elevation: 40, azimuth: 180), lamps: true).lamps, 1);
      expect(RoomLight.at((elevation: -10, azimuth: 0), lamps: false).lamps, 0);
    });

    test('gece oda karanlık, lamba yakınını ısıtır', () {
      const wall = Color(0xFFCDBDA8);
      final night = RoomLight.at((elevation: -20, azimuth: 0));
      final day = RoomLight.at((elevation: 50, azimuth: 180));
      expect(night.shade(wall).r, lessThan(day.shade(wall).r * 0.5));
      expect(night.shade(wall, lamp: 1).r, greaterThan(night.shade(wall).r));
    });
  });

  group('kitaplık', () {
    test('raf ekranındaki her raf bir göz; çok rafta gözler basıklaşır', () {
      for (final n in [1, 3, 5, 8]) {
        final g = CaseGeom(n);
        expect(g.rows.length, n);
        for (var i = 1; i < n; i++) {
          expect(g.rows[i].top, lessThan(g.rows[i - 1].bottom));
        }
        expect(g.rows.last.bottom, greaterThan(g.legs));
        expect(g.top, lessThanOrEqualTo(CaseModel.classic.maxTop + 1e-9));
      }
      final three = CaseGeom(3).rows.first;
      expect(three.top - three.bottom, closeTo(0.36, 1e-9));
    });

    test('süs rafta kitap gibi öğedir: birden çok, yeri kayda yazılır', () {
      var room = const RoomState();
      room = room
          .buy(DecorItem.globe, 1000)!
          .buy(DecorItem.smallPlant, 1000)!
          .place(DecorItem.globe, shelfSpot)
          .place(DecorItem.smallPlant, shelfSpot);
      expect(room.placed.length, 2, reason: 'rafta birden çok süs durur');
      room = room.withShelfPos({
        DecorItem.globe: (shelf: 1, order: 2, x: 33.5),
      });
      final back = RoomState.decode(room.encode());
      expect(back.shelfPos[DecorItem.globe], (shelf: 1, order: 2, x: 33.5));
      expect(DecorItem.ofShelfId(DecorItem.globe.shelfId), DecorItem.globe);
      room = room.store(DecorItem.globe);
      expect(room.shelfPos, isEmpty);
      // Eski kayıttaki göz yeri rafa taşınır.
      final old = RoomState.decode(
        '{"owned":["globe"],"placed":{"globe":"row1"}}',
      );
      expect(old.placed[DecorItem.globe], shelfSpot);
    });
  });

  group('kitaplık modelleri', () {
    test('her modelin ölçüsü tutarlı', () {
      for (final m in CaseModel.values) {
        for (final n in [1, 3, 6]) {
          final g = CaseGeom(n, model: m);
          expect(g.rows.length, n);
          expect(g.top, lessThanOrEqualTo(Room.caseCeiling + 1e-9));
          if (n == 1) expect(g.top, lessThanOrEqualTo(m.maxTop + 1e-9));
          expect(g.x1 - g.x0, closeTo(m.width, 1e-9));
        }
      }
      expect(CaseGeom(3, model: CaseModel.wall).legs, 1.0);
      expect(
        CaseGeom(3, model: CaseModel.short).top,
        lessThan(CaseGeom(3).top),
      );
      expect(
        CaseGeom(3, model: CaseModel.wide).innerWidth,
        greaterThan(CaseGeom(3).innerWidth),
      );
    });

    test('model ve renk satın alınır, kullanılır, kayıt gidiş dönüş yapar', () {
      var room = const RoomState();
      expect(room.model, CaseModel.thin);
      expect(room.finish, CaseFinish.oak);
      expect(room.useCase(CaseModel.glass), same(room), reason: 'alınmadı');
      room = room.buyCase(CaseModel.glass, 1000)!;
      expect(room.buyCase(CaseModel.glass, 1000), isNull);
      room = room.useCase(CaseModel.glass);
      room = room.buyFinish(CaseFinish.navy, 1000)!.useFinish(CaseFinish.navy);
      final back = RoomState.decode(room.encode());
      expect(back.model, CaseModel.glass);
      expect(back.finish, CaseFinish.navy);
      expect(back.cases, containsAll([CaseModel.thin, CaseModel.glass]));
    });
  });

  group('market', () {
    test('jeton okumayla kazanılır', () {
      expect(earnedCoins(const BadgeStats()), startingCoins);
      expect(
        earnedCoins(
          const BadgeStats(
            readingMinutes: 30,
            knownCards: 4,
            finishedBooks: 1,
            bestStreak: 2,
          ),
        ),
        startingCoins + 30 + 20 + 100 + 20,
      );
    });

    test('satın al, yere koy; aynı yerdeki eşya depoya kalkar', () {
      var room = const RoomState();
      expect(room.buy(DecorItem.armchair, 100), isNull, reason: 'jeton az');
      room = room.buy(DecorItem.monstera, 400)!;
      expect(room.balance(400), 250);
      expect(room.isPlaced(DecorItem.monstera), isFalse);
      expect(room.buy(DecorItem.monstera, 400), isNull, reason: 'zaten var');
      room = room.place(DecorItem.monstera, 'floorWindow');
      room = room
          .buy(DecorItem.ficus, 400)!
          .place(DecorItem.ficus, 'floorWindow');
      expect(room.at('floorWindow'), DecorItem.ficus);
      expect(room.isPlaced(DecorItem.monstera), isFalse);
      room = room.place(DecorItem.monstera, 'floorCorner');
      expect(room.placed, {
        DecorItem.ficus: 'floorWindow',
        DecorItem.monstera: 'floorCorner',
      });
      room = room.store(DecorItem.ficus);
      expect(room.owned, {DecorItem.monstera, DecorItem.ficus});
      expect(room.placed.keys, [DecorItem.monstera]);
    });

    test('masadaki eşya masa kalkınca görünmez, yeri geri gelince döner', () {
      var room = const RoomState()
          .buy(DecorItem.deskLamp, 1000)!
          .place(DecorItem.deskLamp, 'desk0');
      RoomLayout layout() => RoomLayout(room, CaseGeom(3), 0.4);
      expect(layout().has(DecorItem.deskLamp), isFalse);
      expect(
        layout().choicesFor(DecorItem.deskLamp).map((s) => s.id),
        isNot(contains('desk0')),
      );
      room = room.buy(DecorItem.desk, 1000)!.place(DecorItem.desk, 'desk');
      expect(layout().has(DecorItem.deskLamp), isTrue);
      expect(
        layout().choicesFor(DecorItem.deskLamp).map((s) => s.id),
        contains('desk0'),
      );
    });

    test('kayıt geri okunur; ilk sürümün kaydı yeni yerlere taşınır', () {
      final room = const RoomState()
          .buy(DecorItem.monstera, 1000)!
          .place(DecorItem.monstera, 'floorFront')
          .buy(DecorItem.globe, 1000)!
          .withBrightness(0.8);
      final back = RoomState.decode(room.encode());
      expect(back.owned, room.owned);
      expect(back.placed, room.placed);
      expect(back.spent, room.spent);
      expect(back.brightness, 0.8);
      final old = RoomState.decode(
        '{"owned":["desk","rugWarm"],"placed":{"desk":"desk","rug":"rugWarm"},'
        '"spent":220}',
        legacySpot: legacySpot,
      );
      expect(old.placed, {DecorItem.desk: 'desk', DecorItem.rugWarm: 'rug'});
      expect(RoomState.decode('{bozuk').owned, isEmpty);
      expect(RoomState.decode(null).spent, 0);
    });

    test('ışık ayarı geceyi aydınlatır', () {
      const wall = Color(0xFFCDBDA8);
      const night = (elevation: -20.0, azimuth: 0.0);
      final dim = RoomLight.at(night, brightness: 0).shade(wall);
      final bright = RoomLight.at(night, brightness: 1).shade(wall);
      expect(bright.r, greaterThan(dim.r * 1.8));
    });
  });

  test('zemin kaplaması satın alınır, kullanılır, kayıt gidiş dönüş yapar', () {
    const s = RoomState();
    expect(s.floor, FloorStyle.oak);
    expect(s.buyFloor(FloorStyle.marble, 10), isNull);
    final bought = s.buyFloor(FloorStyle.marble, 500)!;
    expect(bought.floor, FloorStyle.marble);
    expect(bought.spent, FloorStyle.marble.price);
    expect(bought.useFloor(FloorStyle.oak).floor, FloorStyle.oak);
    // Alınmayan kaplama kullanılamaz.
    expect(s.useFloor(FloorStyle.checker).floor, FloorStyle.oak);
    final back = RoomState.decode(bought.encode());
    expect(back.floor, FloorStyle.marble);
    expect(back.floors, {FloorStyle.oak, FloorStyle.marble});
  });

  test('avizeler tavandaki tek yere konur, biri öbürünü depoya kaldırır', () {
    final chandeliers = [
      for (final i in DecorItem.values)
        if (i.kind == DecorKind.chandelier) i,
    ];
    expect(chandeliers.length, inInclusiveRange(8, 10));
    var s = RoomState(owned: chandeliers.toSet());
    s = s.place(chandeliers[0], 'ceiling').place(chandeliers[1], 'ceiling');
    expect(s.placed.keys, [chandeliers[1]]);
    final layout = RoomLayout(s, CaseGeom(4), 0.4);
    expect(layout.has(chandeliers[1]), isTrue);
    expect(layout.choicesFor(chandeliers[0]).map((e) => e.id), ['ceiling']);
  });

  test(
    'pencere yere kadar uzanır, güneş yalnız akşam pencerenin önünden geçer',
    () {
      expect(Room.windowY.$1, lessThan(0.1));
      expect(Room.windowY.$2, greaterThan(2.3));
      // Güneybatıya bakan pencere: öğlen güney (180°) pencerenin önünde, sabah
      // doğu (100°) arkasında kalır.
      expect(sunOffWindow(240).abs(), lessThan(20));
      expect(sunOffWindow(100).abs(), greaterThan(90));
    },
  );

  test('hava: Open-Meteo kodları ve konum yokken rastgele', () async {
    expect(WeatherKind.fromWmo(0), WeatherKind.clear);
    expect(WeatherKind.fromWmo(63), WeatherKind.rain);
    expect(WeatherKind.fromWmo(73), WeatherKind.snow);
    expect(WeatherKind.fromWmo(45), WeatherKind.fog);
    expect(
      parseOpenMeteo('{"current":{"weather_code":2}}'),
      WeatherKind.partly,
    );
    expect(parseOpenMeteo('bozuk'), isNull);
    final none = await fetchRoomWeather(locate: () async => null);
    expect(none.kind, isNull);
    expect(none.latitude, isNull);
    // Aynı gün ve saat dilimi içinde rastgele hava sabit kalır.
    expect(
      WeatherKind.random(DateTime(2026, 12, 15, 8)),
      WeatherKind.random(DateTime(2026, 12, 15, 10)),
    );
  });

  testWidgets('oda görünümü: market, yer seçme, raf ekranına geçiş', (
    tester,
  ) async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    await tester.runAsync(() async {
      for (final title in ['Dune', 'Foundation', 'The Hobbit']) {
        await db.addBook(
          BooksCompanion.insert(title: title, totalPages: const Value(300)),
        );
      }
    });
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          appFilesProvider.overrideWithValue(AppFiles.at('/tmp')),
          initialSettingsProvider.overrideWithValue(
            const AppSettings(
              uiLanguage: 'tr',
              libraryView: LibraryView.room,
              badgesEarned: {},
              // Deneme için fazladan jeton.
              room: '{"spent":-500}',
            ),
          ),
        ],
        child: const BookWormApp(),
      ),
    );
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pump(const Duration(seconds: 1));
    }

    await settle();
    expect(find.byKey(const ValueKey('room')), findsOneWidget);
    for (final id in [1, 2, 3]) {
      expect(find.byKey(ValueKey('shelf_book_$id')), findsOneWidget);
    }
    expect(find.text('650 jeton'), findsOneWidget);

    // Masa tek yerli: alınınca hemen konur.
    await tester.tap(find.byKey(const ValueKey('room_market')));
    await settle();
    // Kitaplık sekmesi: ince kitaplıkla başlanır, klasiği al (hemen kullanılır).
    expect(find.byKey(const ValueKey('case_buy_thin')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('case_buy_classic')));
    await settle();
    expect(find.byKey(const ValueKey('case_use_thin')), findsOneWidget);
    var cs = await tester.runAsync(db.readSettings);
    expect(RoomState.decode(cs!['room']).model, CaseModel.classic);
    await tester.tap(find.byKey(const ValueKey('market_tab_room')));
    await settle();
    await tester.tap(find.byKey(const ValueKey('room_buy_desk')));
    await settle();
    expect(find.byKey(const ValueKey('room_store_desk')), findsOneWidget);
    expect(find.text('440 jeton'), findsWidgets);
    var saved = await tester.runAsync(db.readSettings);
    expect(RoomState.decode(saved!['room']).placed, {DecorItem.desk: 'desk'});

    // Lambader: alınınca market kapanır, odada yer seçilir.
    await tester.tap(find.byKey(const ValueKey('room_store_desk')));
    await settle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('room_buy_deskLamp')),
      200,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .hitTestable()
          .first,
    );
    await tester.ensureVisible(find.byKey(const ValueKey('room_buy_deskLamp')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('room_buy_deskLamp')));
    await settle();
    expect(find.byKey(const ValueKey('room_pick_cancel')), findsOneWidget);
    expect(find.byKey(const ValueKey('room_spot_top1')), findsOneWidget);
    expect(find.byKey(const ValueKey('room_spot_desk0')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('room_spot_top1')));
    await settle();
    expect(find.byKey(const ValueKey('room_pick_cancel')), findsNothing);
    saved = await tester.runAsync(db.readSettings);
    expect(RoomState.decode(saved!['room']).placed[DecorItem.deskLamp], 'top1');

    // Uzaktayken dokunmak yakınlaştırır; yakınken kitaplık düzenlenir:
    // raf düğmeleri gelir, kitaba dokununca önizleme açılır.
    expect(find.byKey(const ValueKey('shelf_menu')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('room_bookcase')));
    await settle();
    expect(find.byKey(const ValueKey('room_bookcase')), findsNothing);
    expect(find.byKey(const ValueKey('room_zoom_out')), findsOneWidget);
    expect(find.byKey(const ValueKey('shelf_menu')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('shelf_book_1')));
    await settle();
    expect(find.byType(ShelfBookPreview), findsOneWidget);
    Navigator.of(
      tester.element(find.byType(ShelfBookPreview)),
      rootNavigator: true,
    ).pop();
    await settle();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ShelfBookPreview), findsNothing);

    // Uzun basıp sürükleyince kitap raf kurallarıyla başka yere taşınır.
    final before = await tester.runAsync(db.getBooks);
    final from = tester.getCenter(find.byKey(const ValueKey('shelf_book_1')));
    final to = tester.getCenter(find.byKey(const ValueKey('shelf_book_3')));
    final g = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 700));
    await g.moveTo(to + const Offset(12, 0));
    await tester.pump(const Duration(milliseconds: 200));
    await g.up();
    await settle();
    final after = await tester.runAsync(db.getBooks);
    expect([
      for (final b in after!) (b.id, b.shelf, b.shelfX),
    ], isNot([for (final b in before!) (b.id, b.shelf, b.shelfX)]));

    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(db.close);
  });

  testWidgets('raftaki süs kitap gibi sürüklenir, devrilmez, yeri kaydedilir', (
    tester,
  ) async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    await tester.runAsync(() async {
      for (final title in ['Dune', 'Foundation', 'The Hobbit']) {
        await db.addBook(
          BooksCompanion.insert(title: title, totalPages: const Value(300)),
        );
      }
    });
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          appFilesProvider.overrideWithValue(AppFiles.at('/tmp')),
          initialSettingsProvider.overrideWithValue(
            AppSettings(
              uiLanguage: 'tr',
              libraryView: LibraryView.room,
              badgesEarned: const {},
              // Deneme için fazladan jeton.
              room: RoomState(
                owned: {DecorItem.globe},
                placed: {DecorItem.globe: shelfSpot},
                cases: {CaseModel.thin, CaseModel.classic},
                model: CaseModel.classic,
              ).encode(),
            ),
          ),
        ],
        child: const BookWormApp(),
      ),
    );
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pump(const Duration(seconds: 1));
    }

    await settle();
    final globe = ValueKey('shelf_book_${DecorItem.globe.shelfId}');
    await tester.tap(find.byKey(const ValueKey('room_bookcase')));
    await settle();
    expect(find.byKey(globe), findsOneWidget);
    // Dokununca önizleme açılmaz (kitap değil).
    await tester.tap(find.byKey(globe));
    await settle();
    expect(find.byType(ShelfBookPreview), findsNothing);
    // Sürüklenince yeri kayda yazılır; ilk göze, kitapların yanına.
    final from = tester.getCenter(find.byKey(globe));
    final to = tester.getCenter(find.byKey(const ValueKey('shelf_book_3')));
    final g = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 700));
    await g.moveTo(to + const Offset(14, 0));
    await tester.pump(const Duration(milliseconds: 200));
    await g.up();
    await settle();
    final saved = await tester.runAsync(db.readSettings);
    final room = RoomState.decode(saved!['room']);
    expect(room.shelfPos[DecorItem.globe], isNotNull);
    expect(room.placed[DecorItem.globe], shelfSpot);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(db.close);
  });
}
