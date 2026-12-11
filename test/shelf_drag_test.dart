import 'package:bookworm/widgets/book_spine.dart';

import 'dart:io';

import 'package:bookworm/app/app.dart';
import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/core/files/app_files.dart';
import 'package:bookworm/core/providers.dart';
import 'package:bookworm/core/settings/app_settings.dart';
import 'package:drift/drift.dart' show DatabaseConnection, Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> load(String family, List<String> files) async {
  final l = FontLoader(family);
  for (final f in files) {
    l.addFont(
      Future.value(
        ByteData.sublistView(
          File(
            '/opt/homebrew/share/flutter/bin/cache/artifacts/material_fonts/$f',
          ).readAsBytesSync(),
        ),
      ),
    );
  }
  await l.load();
}

void main() {
  testWidgets('eğik kitaplar uzun basınca sürüklenir', (tester) async {
    await tester.runAsync(() async {
      await load('Roboto', [
        'Roboto-Regular.ttf',
        'Roboto-Medium.ttf',
        'Roboto-Bold.ttf',
      ]);
      await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
    });
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    await tester.runAsync(() async {
      for (final (t, n, r, total) in [
        ('I, Robot', 10, 4, 250),
        ('Dune', 30, 29, 620),
        ('Flowers For Algernon', 3, 1, 311),
        ('Fahrenheit 451', 3, 1, 190),
        ('Foundation', 3, 1, 255),
        ('Neuromancer', 3, 1, 271),
        ('The Hobbit', 3, 1, 310),
        ('Brave New World', 3, 1, 268),
        ('1984', 3, 1, 328),
      ]) {
        final id = await db.addBook(
          BooksCompanion.insert(
            title: t,
            author: const Value('Isaac Asimov'),
            totalPages: Value(total),
          ),
        );
        final ids = <int>[];
        for (var i = 0; i < n; i++) {
          ids.add(await db.addPage(id, 'p.jpg'));
        }
        await db.saveReadingPosition(id, ids[r]);
      }
      await db.addActivity(DateTime.now(), seconds: 600);
      await db.saveShelfLayout(
        [
          [1, 2, 3, 4, 5],
          [6, 7, 8, 9],
        ],
        const {},
        {1: 0, 2: 120, 3: 150, 4: 175, 5: 330},
      );
    });
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          appFilesProvider.overrideWithValue(AppFiles.at('/tmp')),
          initialSettingsProvider.overrideWithValue(
            const AppSettings(uiLanguage: 'tr', libraryView: LibraryView.shelf),
          ),
        ],
        child: Theme(
          data: ThemeData(fontFamily: 'Roboto'),
          child: const BookWormApp(),
        ),
      ),
    );
    Future<void> wait() async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    await wait();
    await tester.pump(const Duration(seconds: 2));
    // Eğik kitaplara da uzun basınca sürüklenebilmeli (kitabın her yerinden).
    for (final id in [1, 2, 3, 4, 5]) {
      for (final f in [0.3, 0.7]) {
        final f0 = find.byKey(ValueKey('shelf_book_$id'));
        final sp = tester.renderObject<RenderBox>(
          find.descendant(of: f0, matching: find.byType(BookSpine)).first,
        );
        final global = sp.localToGlobal(
          Offset(sp.size.width / 2, sp.size.height * (1 - f)),
        );
        final boxes2 = {
          for (final k in [1, 2, 3, 4, 5, 6, 7, 8, 9])
            tester.renderObject(find.byKey(ValueKey('shelf_book_$k'))): k,
        };
        final hitId = tester
            .hitTestOnBinding(global)
            .path
            .map((e) => boxes2[e.target])
            .firstWhere((k) => k != null, orElse: () => null);
        expect(hitId, id, reason: 'kitap $id, boyunun %${(f * 100).round()}');
        final g = await tester.startGesture(global);
        await tester.pump(const Duration(milliseconds: 700));
        await tester.pump();
        for (var k = 1; k <= 6; k++) {
          await g.moveTo(global + Offset(-12.0 * k, -5.0 * k));
          await tester.pump(const Duration(milliseconds: 16));
        }
        final dragging = find
            .byWidgetPredicate((w) => w is Opacity && w.opacity == 0.25)
            .evaluate()
            .length;
        await g.up();
        // Veritabanı yazılsın, yeni duruşa devrilme bitsin.
        for (var k = 0; k < 4; k++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump();
        }
        await tester.pump(const Duration(seconds: 2));
        await tester.pump();
        expect(dragging, 1, reason: 'kitap $id sürüklenmedi');
      }
    }
  });
}
