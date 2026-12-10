import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/backup/backup.dart';
import 'core/db/database.dart';
import 'core/files/app_files.dart';
import 'core/providers.dart';
import 'core/settings/app_settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Gömülü sözlüğün kaynakları lisans sayfasında görünsün.
  LicenseRegistry.addLicense(
    () => Stream.value(
      const LicenseEntryWithLineBreaks(
        ['Sözlük / Dictionary'],
        'Wiktionary (https://www.wiktionary.org), CC BY-SA 4.0. '
        'Extracted with wiktextract (https://kaikki.org).\n\n'
        'Example sentences: Tatoeba (https://tatoeba.org), CC BY 2.0 FR, '
        'via https://www.manythings.org/anki/.',
      ),
    ),
  );
  final files = await AppFiles.open();
  // Ayarlar'dan seçilen yedek varsa veritabanı açılmadan önce yerine koy.
  await applyPendingRestore(files.root);
  final db = AppDatabase();
  final settings = AppSettings.fromMap(await db.readSettings());
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      appFilesProvider.overrideWithValue(files),
      initialSettingsProvider.overrideWithValue(settings),
    ],
  );
  // Önceki açılıştan kalan, okunmamış sayfalar varsa okumaya devam et.
  unawaited(container.read(ocrQueueProvider).kick());
  runApp(
    UncontrolledProviderScope(container: container, child: const BookWormApp()),
  );
}
