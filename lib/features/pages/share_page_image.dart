import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/files/system_files.dart';
import '../../core/providers.dart';

/// Sayfanın eldeki en iyi fotoğrafını (duruyorsa sıkıştırılmamış orijinali)
/// paylaşım menüsüyle gönderir; ör. AirDrop ile Mac'e.
Future<void> sharePageImage(WidgetRef ref, BookPage page) async {
  final relative = page.imagePath;
  if (relative == null) return;
  final files = ref.read(appFilesProvider);
  await SystemFiles.share(files.resolve(await files.bestPageImage(relative)));
}
