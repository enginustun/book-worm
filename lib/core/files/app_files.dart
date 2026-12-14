import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../ocr/vision_ocr.dart';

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

  /// Geçici bir görüntüyü (kapak, sırt) kitabın klasörüne kopyalar, göreli
  /// yolunu döndürür. Tam boy fotoğraf kitaplıkta gereksiz yer ve bellek
  /// tutacağından uzun kenarı 2000 pikseli aşan küçültülür.
  Future<String> saveBookImage(String tempPath, {required String name}) async {
    final relative = p.join(
      'books',
      '${name}_${DateTime.now().microsecondsSinceEpoch}.jpg',
    );
    final target = File(resolve(relative));
    await target.parent.create(recursive: true);
    if (!await _copySmaller(tempPath, target.path)) {
      await File(tempPath).copy(target.path);
    }
    return relative;
  }

  /// Küçültmek gerekmiyorsa ya da olmuyorsa false.
  static Future<bool> _copySmaller(String from, String to) async {
    try {
      return await ImageCompressor.compress(
        from,
        to,
        quality: 0.85,
        maxBytes: 20000000,
      );
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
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

  /// Düzenleme yönteminin sürümü. Belirgin iyileşince artırılır: eskisiyle
  /// düzenlenmiş sayfalar "Var olan sayfaları düzenle" ile yenilenebilir.
  static const tidyVersion = 2;

  /// Sayfanın düzenlenmiş (kırpılıp düzleştirilmiş) fotoğrafı için yeni yol:
  /// `<ad>_t<sürüm>-<an>.jpg` (ilk sürümde `<ad>_t.jpg`). Her düzenlemede
  /// ad değişir ki ekranlar önbellekteki eski görüntüyü göstermesin.
  static String newTidiedOf(String relative) =>
      '${_untidied(p.withoutExtension(relative))}_t$tidyVersion-'
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
      '${p.extension(relative)}';

  static final _tidied = RegExp(r'_t(?:(\d+)-[0-9a-z]+)?$');

  static String _untidied(String name) => name.replaceFirst(_tidied, '');

  /// Önceki bir sürümle düzenlenmiş sayfa fotoğrafı mı.
  static bool isOutdatedTidy(String relative) {
    final match = _tidied.firstMatch(p.withoutExtension(relative));
    return match != null && int.parse(match.group(1) ?? '1') < tidyVersion;
  }

  /// Sıkıştırılan ya da düzenlenen sayfanın tam boy fotoğrafının yolu: ilk
  /// adıyla, sayfa klasörünün yanındaki `originals` içinde. Sayfa görüntüsü
  /// değilse null.
  static String? originalOf(String relative) {
    final parts = p.split(relative);
    if (parts.length != 4 || parts[0] != 'books' || parts[2] != 'pages') {
      return null;
    }
    final name = p.basenameWithoutExtension(parts[3]);
    return p.join(
      parts[0],
      parts[1],
      'originals',
      '${_untidied(name)}${p.extension(parts[3])}',
    );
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
    if (!await _keepOriginal(relative)) {
      await File(smaller).delete();
      return false;
    }
    await File(smaller).rename(resolve(relative));
    return true;
  }

  /// Düzenlenmiş [tidied] dosyasını sayfanın klasörüne yeni adıyla koyar ve
  /// göreli yolunu döndürür; ilk fotoğraf `originals` klasöründe saklanır.
  /// Eski dosya, yeni yol veritabanına yazılınca [dropUntidied] ile silinir.
  /// Sayfa bu arada silindiyse null.
  Future<String?> saveTidied(String relative, String tidied) async {
    if (!await _keepOriginal(relative)) return null;
    final target = newTidiedOf(relative);
    await File(tidied).rename(resolve(target));
    return target;
  }

  /// [saveTidied] işini geri alır: ilk fotoğrafı, saklanan orijinalden
  /// sayfanın klasörüne ilk adıyla koyar ve göreli yolunu döndürür.
  /// Düzenlenmiş dosyaya dokunmaz. Orijinal silindiyse null.
  Future<String?> restoreUntidied(String tidied) async {
    final original = File(resolve(originalOf(tidied)!));
    if (!await original.exists()) return null;
    final target =
        '${_untidied(p.withoutExtension(tidied))}${p.extension(tidied)}';
    final part = await original.copy('${resolve(target)}.part');
    await part.rename(resolve(target));
    return target;
  }

  /// Sayfanın fotoğrafı orijinaliyle birebir aynıysa ikinci kopyayı siler.
  Future<void> dropSameOriginal(String relative) async {
    final page = File(resolve(relative));
    final original = File(resolve(originalOf(relative)!));
    if (!await page.exists() || !await original.exists()) return;
    if (listEquals(await page.readAsBytes(), await original.readAsBytes())) {
      await original.delete();
    }
  }

  Future<void> dropUntidied(String relative) async {
    final old = File(resolve(relative));
    if (await old.exists()) await old.delete();
  }

  /// Sayfanın fotoğrafını `originals` içine kopyalar (zaten varsa dokunmaz).
  /// Sayfanın fotoğrafı yoksa false.
  Future<bool> _keepOriginal(String relative) async {
    final current = File(resolve(relative));
    final original = File(resolve(originalOf(relative)!));
    if (!await current.exists()) return false;
    if (!await original.exists()) {
      await original.parent.create(recursive: true);
      final part = await current.copy('${original.path}.part');
      await part.rename(original.path);
    }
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

  /// Dosyayı, sayfa fotoğrafıysa düzenlenmiş kopyası ve saklanan
  /// orijinaliyle birlikte siler. Açık ekran sayfanın eski yolunu tutuyor
  /// olabilir.
  Future<void> deleteIfExists(String? relative) async {
    if (relative == null) return;
    final original = originalOf(relative);
    for (final path in [relative, ?original]) {
      final f = File(resolve(path));
      if (await f.exists()) await f.delete();
    }
    if (original == null) return;
    final folder = File(resolve(relative)).parent;
    if (!await folder.exists()) return;
    final name = p.basename(original);
    await for (final f in folder.list(followLinks: false)) {
      final other = p.basename(f.path);
      if (f is File &&
          '${_untidied(p.withoutExtension(other))}${p.extension(other)}' ==
              name) {
        await f.delete();
      }
    }
  }
}
