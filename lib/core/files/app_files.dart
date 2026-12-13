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

  /// Taranan sayfa görüntüsünü kitabın sayfa klasörüne taşır.
  Future<String> savePageImage(String tempPath, {required int bookId}) async {
    final relative = p.join(
      'books',
      '$bookId',
      'pages',
      '${DateTime.now().microsecondsSinceEpoch}.jpg',
    );
    final target = File(resolve(relative));
    await target.parent.create(recursive: true);
    await _move(File(tempPath), target.path);
    return relative;
  }

  /// Taşır; birimler arası taşınamıyorsa kopyalayıp kaynağı siler.
  static Future<void> _move(File from, String to) async {
    try {
      await from.rename(to);
    } on FileSystemException {
      await from.copy(to);
      try {
        await from.delete();
      } on FileSystemException {
        // Geçici dosya silinemezse iOS temizler; sayfa kaydedildi.
      }
    }
  }

  /// Sıkıştırılan sayfanın tam boy fotoğrafının yolu: aynı ad, sayfa
  /// klasörünün yanındaki `originals` içinde. Sayfa görüntüsü değilse null.
  static String? originalOf(String relative) {
    final parts = p.split(relative);
    if (parts.length != 4 || parts[0] != 'books' || parts[2] != 'pages') {
      return null;
    }
    return p.join(parts[0], parts[1], 'originals', parts[3]);
  }

  /// Sayfanın eldeki en iyi fotoğrafı: duruyorsa orijinali.
  Future<String> bestPageImage(String relative) async {
    final original = originalOf(relative);
    if (original != null && await File(resolve(original)).exists()) {
      return original;
    }
    return relative;
  }

  /// [smaller] dosyasını sayfa fotoğrafının yerine koyar; tam boy fotoğraf
  /// `originals` klasöründe saklanır. Her adımda sayfanın yolunda sağlam bir
  /// fotoğraf durur. Sayfa bu arada silindiyse false.
  Future<bool> replacePageImage(String relative, String smaller) async {
    final current = File(resolve(relative));
    final original = File(resolve(originalOf(relative)!));
    if (!await current.exists()) {
      await File(smaller).delete();
      return false;
    }
    if (!await original.exists()) {
      await original.parent.create(recursive: true);
      final part = await current.copy('${original.path}.part');
      await part.rename(original.path);
    }
    await File(smaller).rename(current.path);
    return true;
  }

  /// Kitabın telefonda kapladığı yer (bayt): sayfalar, saklanan orijinaller
  /// ve verilen kapak / sırt fotoğrafları.
  Future<int> bookSize(
    int bookId, {
    Iterable<String?> covers = const [],
  }) async {
    var total = await _folderSize(p.join('books', '$bookId'));
    for (final cover in covers.nonNulls) {
      total += await _fileSize(File(resolve(cover)));
    }
    return total;
  }

  /// Bütün kitapların kapladığı yer.
  Future<int> booksSize() => _folderSize('books');

  /// Sıkıştırılan sayfaların saklanan orijinallerinin kapladığı yer.
  Future<int> originalsSize() async {
    var total = 0;
    for (final dir in await _originalFolders()) {
      total += await _folderSize(p.relative(dir.path, from: root));
    }
    return total;
  }

  /// Saklanan orijinalleri siler; sayfaların küçük kopyaları kalır.
  Future<void> deleteOriginals() async {
    for (final dir in await _originalFolders()) {
      await dir.delete(recursive: true);
    }
  }

  Future<List<Directory>> _originalFolders() async {
    final books = Directory(resolve('books'));
    if (!await books.exists()) return const [];
    final found = <Directory>[];
    await for (final e in books.list(followLinks: false)) {
      if (e is! Directory) continue;
      final dir = Directory(p.join(e.path, 'originals'));
      if (await dir.exists()) found.add(dir);
    }
    return found;
  }

  Future<int> _folderSize(String relative) async {
    final dir = Directory(resolve(relative));
    if (!await dir.exists()) return 0;
    var total = 0;
    await for (final e in dir.list(recursive: true, followLinks: false)) {
      if (e is File) total += await _fileSize(e);
    }
    return total;
  }

  /// Sayarken silinen dosya 0 sayılır.
  static Future<int> _fileSize(File file) async {
    final stat = await file.stat();
    return stat.type == FileSystemEntityType.notFound ? 0 : stat.size;
  }

  /// Kitabın sayfa klasörünü (varsa) siler.
  Future<void> deleteBookFolder(int bookId) async {
    final dir = Directory(resolve(p.join('books', '$bookId')));
    if (await dir.exists()) await dir.delete(recursive: true);
  }

  /// Dosyayı, sayfa fotoğrafıysa saklanan orijinaliyle birlikte siler.
  Future<void> deleteIfExists(String? relative) async {
    if (relative == null) return;
    for (final path in [relative, ?originalOf(relative)]) {
      final f = File(resolve(path));
      if (await f.exists()) await f.delete();
    }
  }
}
