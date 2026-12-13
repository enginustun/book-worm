import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/backup/backup.dart';
import 'core/db/database.dart';
import 'core/files/app_files.dart';
import 'core/providers.dart';
import 'core/settings/app_settings.dart';
import 'features/cards/card_sentences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Uygulama yalnız dik kullanılır (Info.plist'te de öyle).
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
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
  LicenseRegistry.addLicense(
    () => Stream.value(
      const LicenseEntryWithLineBreaks(
        ['Kelime seviyeleri / Word levels (CEFR)'],
        'The CEFR-J Wordlist Version 1.5. Compiled by Yukio Tono, Tokyo '
        'University of Foreign Studies. Retrieved from '
        'https://github.com/openlanguageprofiles/olp-en-cefrj\n\n'
        'Octanove Vocabulary Profile C1/C2 1.0, Octanove Labs, '
        'CC BY-SA 4.0 (same repository).',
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
  unawaited(
    container
        .read(ocrQueueProvider)
        .kick()
        // Sonra cümlesi olmayan eski kartlara kitaptaki cümle aranır.
        .whenComplete(
          () => fillCardSentences(
            db,
            formsOf: () async =>
                (await container.read(dictionaryProvider.future)).formsOf,
          ),
        ),
  );
  runApp(
    UncontrolledProviderScope(container: container, child: const BookWormApp()),
  );
}
