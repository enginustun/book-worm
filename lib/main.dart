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
  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        appFilesProvider.overrideWithValue(files),
        initialSettingsProvider.overrideWithValue(settings),
      ],
      child: const BookWormApp(),
    ),
  );
}
