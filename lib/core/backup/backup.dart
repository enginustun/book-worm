import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../db/database.dart';
import '../files/app_files.dart';
import '../settings/app_settings.dart';

/// Veritabanı dosyasının adı (drift_flutter, belgeler klasöründe).
const _dbFile = 'bookworm.sqlite';
const _manifest = 'lingoworm_backup.json';
const _pending = 'restore_pending';

/// Bütün veriler (kitaplar, sayfa görüntüleri, vurgular, kartlar, ayarlar)
/// tek .zip dosyasına; dosyanın tam yolunu döndürür. Google Books anahtarı
/// yedeğe girmez: dosya başkasıyla paylaşılabilir.
Future<String> createBackup(
  AppDatabase db,
  AppFiles files, {
  required String tempDir,
  DateTime? now,
}) async {
  final t = now ?? DateTime.now();
  final stamp =
      '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
  final work = Directory(p.join(tempDir, 'backup_work'));
  if (await work.exists()) await work.delete(recursive: true);
  await work.create(recursive: true);
  // Açık veritabanının tutarlı bir kopyası.
  final snapshot = p.join(work.path, _dbFile);
  await db.customStatement('VACUUM INTO ?', [snapshot]);
  _replaceGoogleKey(snapshot, null);
  final manifest = File(p.join(work.path, _manifest));
  await manifest.writeAsString(
    jsonEncode({
      'app': 'LingoWorm',
      'schema': db.schemaVersion,
      'created': t.toIso8601String(),
    }),
  );
  final zipPath = p.join(tempDir, 'LingoWorm-yedek-$stamp.zip');
  final zip = ZipFileEncoder()..create(zipPath);
  await zip.addFile(File(snapshot), _dbFile);
  await zip.addFile(manifest, _manifest);
  final books = Directory(files.resolve('books'));
  if (await books.exists()) await zip.addDirectory(books);
  await zip.close();
  await work.delete(recursive: true);
  return zipPath;
}

/// Yedeği açıp bir sonraki açılışta uygulanmak üzere bekletir. Açık
/// veritabanının altından dosya değiştirmemek için asıl değişim
/// [applyPendingRestore] ile uygulama açılırken yapılır.
Future<void> stageRestore(String zipPath, AppFiles files) async {
  final pending = Directory(files.resolve(_pending));
  if (await pending.exists()) await pending.delete(recursive: true);
  await pending.create(recursive: true);
  try {
    await extractFileToDisk(zipPath, pending.path);
  } catch (_) {
    await pending.delete(recursive: true);
    throw const FormatException('zip');
  }
  if (!File(p.join(pending.path, _manifest)).existsSync() ||
      !File(p.join(pending.path, _dbFile)).existsSync()) {
    await pending.delete(recursive: true);
    throw const FormatException('not a LingoWorm backup');
  }
}

/// Bekleyen geri yükleme varsa, veritabanı açılmadan önce uygular.
Future<void> applyPendingRestore(String root) async {
  final pending = Directory(p.join(root, _pending));
  final db = File(p.join(pending.path, _dbFile));
  if (!db.existsSync()) {
    if (pending.existsSync()) await pending.delete(recursive: true);
    return;
  }
  // Telefondaki Google Books anahtarı geri yüklemeden etkilenmez.
  final current = File(p.join(root, _dbFile));
  if (current.existsSync()) {
    try {
      _replaceGoogleKey(db.path, _readGoogleKey(current.path));
    } catch (_) {
      // Anahtar taşınamadı diye geri yükleme durmasın.
    }
  }
  for (final suffix in ['', '-wal', '-shm']) {
    final f = File(p.join(root, '$_dbFile$suffix'));
    if (f.existsSync()) await f.delete();
  }
  final books = Directory(p.join(root, 'books'));
  if (books.existsSync()) await books.delete(recursive: true);
  await db.rename(p.join(root, _dbFile));
  final newBooks = Directory(p.join(pending.path, 'books'));
  if (newBooks.existsSync()) await newBooks.rename(books.path);
  await pending.delete(recursive: true);
}

String? _readGoogleKey(String dbPath) {
  final db = sqlite3.open(dbPath);
  try {
    final rows = db.select('SELECT value FROM settings WHERE "key" = ?', [
      googleBooksKeySetting,
    ]);
    return rows.isEmpty ? null : rows.first['value'] as String;
  } finally {
    db.close();
  }
}

/// Veritabanı dosyasındaki anahtarı [value] yapar; null ise siler. Silinen
/// metin boş sayfalarda kalmasın diye `secure_delete` açılır.
void _replaceGoogleKey(String dbPath, String? value) {
  final db = sqlite3.open(dbPath);
  try {
    db.execute('PRAGMA secure_delete = ON');
    db.execute('DELETE FROM settings WHERE "key" = ?', [googleBooksKeySetting]);
    if (value != null) {
      db.execute('INSERT INTO settings ("key", value) VALUES (?, ?)', [
        googleBooksKeySetting,
        value,
      ]);
    }
  } finally {
    db.close();
  }
}
