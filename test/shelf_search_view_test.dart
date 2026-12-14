import 'package:bookworm/app/app.dart';
import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/core/files/app_files.dart';
import 'package:bookworm/core/providers.dart';
import 'package:bookworm/core/settings/app_settings.dart';
import 'package:drift/drift.dart' show DatabaseConnection, Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'rafta arama: klavye rafı küçültmez, uyan çerçevelenir, uymayan solar',
    (tester) async {
      const keyboard = 336.0;
      final db = AppDatabase(
        DatabaseConnection(
          NativeDatabase.memory(),
          closeStreamsSynchronously: true,
        ),
      );
      await tester.runAsync(() async {
        for (final title in ['Dune', 'Foundation', 'The Hobbit', '1984']) {
          await db.addBook(
            BooksCompanion.insert(title: title, totalPages: const Value(300)),
          );
        }
        // Aranan kitap son rafta: klavyenin üstüne kaydırılabilmeli.
        await db.saveShelfLayout(
          [
            [1, 2],
            [4],
            [3],
          ],
          const {},
          const {},
        );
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
                libraryView: LibraryView.shelf,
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

      double shelfHeight() =>
          tester.getSize(find.byKey(const ValueKey('shelf_0'))).height;
      double opacityOf(int id) => tester
          .widget<AnimatedOpacity>(
            find
                .descendant(
                  of: find.byKey(ValueKey('shelf_book_$id')),
                  matching: find.byType(AnimatedOpacity),
                )
                .first,
          )
          .opacity;
      double outlineOf(int id) {
        final box = tester.widget<AnimatedContainer>(
          find
              .descendant(
                of: find.byKey(ValueKey('shelf_book_$id')),
                matching: find.byType(AnimatedContainer),
              )
              .first,
        );
        final border =
            (box.foregroundDecoration! as BoxDecoration).border! as Border;
        return border.top.color.a;
      }

      await settle();
      final before = shelfHeight();
      await tester.tap(find.byKey(const ValueKey('shelf_search')));
      await settle();
      tester.view.viewInsets = const FakeViewPadding(bottom: keyboard * 3);
      await settle();
      expect(shelfHeight(), before);
      // Henüz bir şey yazılmadı: ne solma ne çerçeve.
      expect(opacityOf(1), 1);
      expect(outlineOf(1), 0);

      await tester.enterText(
        find.byKey(const ValueKey('shelf_search_field')),
        'hobbit',
      );
      await settle();
      expect(opacityOf(3), 1);
      expect(outlineOf(3), 1);
      expect(opacityOf(4), lessThan(0.5));
      expect(outlineOf(4), 0);
      final last = tester.getRect(find.byKey(const ValueKey('shelf_2')));
      expect(last.height, before);
      expect(last.bottom, lessThanOrEqualTo(2556 / 3 - keyboard));

      await tester.tap(find.byKey(const ValueKey('shelf_search_close')));
      await settle();
      expect(opacityOf(4), 1);
      expect(outlineOf(3), 0);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      await tester.runAsync(db.close);
    },
  );
}
