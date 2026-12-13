import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/core/providers.dart';
import 'package:bookworm/core/settings/app_settings.dart';
import 'package:bookworm/features/settings/settings_screen.dart';
import 'package:bookworm/l10n/app_localizations.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Google Books anahtarı kaydedilir, silinir, ayarla gizlenir', (
    tester,
  ) async {
    // Bütün ayarlar kaydırmadan görünsün.
    tester.view.physicalSize = const Size(1179, 9000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<String?> stored() async =>
        (await tester.runAsync(db.readSettings))![googleBooksKeySetting];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          initialSettingsProvider.overrideWithValue(
            const AppSettings(uiLanguage: 'tr'),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SettingsScreen(),
        ),
      ),
    );
    await settle();
    final tile = find.byKey(const ValueKey('google_books_key'));
    expect(
      find.text('Yok: Türkçe kitaplarda daha az kapak bulunur'),
      findsOneWidget,
    );

    await tester.tap(tile);
    await settle();
    expect(find.text('Sil'), findsNothing);
    await tester.enterText(find.byType(TextField), '  deneme-anahtar-wxyz \n');
    await tester.pump();
    await tester.tap(find.text('Kaydet'));
    await settle();
    expect(find.text('Kayıtlı (••••wxyz)'), findsOneWidget);
    expect(await stored(), 'deneme-anahtar-wxyz');

    await tester.tap(tile);
    await settle();
    await tester.tap(find.text('Sil'));
    await settle();
    expect(find.text('Kayıtlı (••••wxyz)'), findsNothing);
    expect(await stored(), '');

    await tester.tap(find.text('Raf taramasında kapak ara'));
    await settle();
    expect(tile, findsNothing);
  });
}
