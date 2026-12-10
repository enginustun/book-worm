import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/db/database.dart';
import 'core/files/app_files.dart';
import 'core/providers.dart';
import 'core/settings/app_settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = AppDatabase();
  final files = await AppFiles.open();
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
