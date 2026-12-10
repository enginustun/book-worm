import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Uygulamanın kalıcı dosyaları. Veritabanında yalnızca belgeler klasörüne
/// göre yol tutulur; tam yol açılışta [resolve] ile kurulur.
class AppFiles {
  AppFiles._(this.root);

  /// Testler için belirli bir klasörle.
  AppFiles.at(this.root);

  final String root;

  static Future<AppFiles> open() async =>
      AppFiles._((await getApplicationDocumentsDirectory()).path);

  /// Göreli yolu tam yola çevirir.
  String resolve(String relative) => p.join(root, relative);

  /// Geçici bir görüntüyü kitabın klasörüne taşır, göreli yolunu döndürür.
  Future<String> saveBookImage(String tempPath, {required String name}) async {
    final relative = p.join(
      'books',
      '${name}_${DateTime.now().microsecondsSinceEpoch}.jpg',
    );
    final target = File(resolve(relative));
    await target.parent.create(recursive: true);
    await File(tempPath).copy(target.path);
    return relative;
  }

  Future<void> deleteIfExists(String? relative) async {
    if (relative == null) return;
    final f = File(resolve(relative));
    if (await f.exists()) await f.delete();
  }
}
