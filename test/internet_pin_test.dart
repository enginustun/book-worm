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
  testWidgets('internet kapatılırken PIN belirlenir, açarken sorulur', (
    tester,
  ) async {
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

    Future<Map<String, String>> stored() async =>
        (await tester.runAsync(db.readSettings))!;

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
    final toggle = find.byKey(const ValueKey('internet_features'));
    SwitchListTile tile() => tester.widget<SwitchListTile>(toggle);
    expect(tile().value, isTrue);

    // Kapatırken PIN belirlenir; vazgeçilirse açık kalır.
    await tester.tap(toggle);
    await settle();
    expect(find.text("İnternet PIN'i belirle"), findsOneWidget);
    await tester.tap(find.text('Vazgeç'));
    await settle();
    expect(tile().value, isTrue);

    await tester.tap(toggle);
    await settle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '1234');
    await tester.enterText(fields.at(1), '1235');
    await tester.pump();
    await tester.tap(find.text('Kaydet'));
    await settle();
    expect(find.text("PIN'ler aynı değil"), findsOneWidget);
    await tester.enterText(fields.at(1), '1234');
    await tester.pump();
    await tester.tap(find.text('Kaydet'));
    await settle();
    expect(tile().value, isFalse);
    expect((await stored())['internet_pin'], '1234');
    expect((await stored())['internet_features'], 'false');

    // Açmak için PIN sorulur; yanlışsa kapalı kalır.
    await tester.tap(toggle);
    await settle();
    expect(find.text("İnternet PIN'i"), findsOneWidget);
    await tester.enterText(find.byType(TextField), '0000');
    await tester.pump();
    await tester.tap(find.text('Tamam'));
    await settle();
    expect(find.byKey(const ValueKey('internet_pin_error')), findsOneWidget);
    await tester.tap(find.text('Vazgeç'));
    await settle();
    expect(tile().value, isFalse);

    await tester.tap(toggle);
    await settle();
    await tester.enterText(find.byType(TextField), '1234');
    await tester.pump();
    await tester.tap(find.text('Tamam'));
    await settle();
    expect(tile().value, isTrue);
    expect(find.byKey(const ValueKey('internet_pin_change')), findsOneWidget);

    // PIN varken kapatmak yeniden sormaz.
    await tester.tap(toggle);
    await settle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(tile().value, isFalse);
  });
}
