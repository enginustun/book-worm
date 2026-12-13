import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../files/app_files.dart';
import 'vision_ocr.dart';

/// [output] yoluna küçük kopya yazar; gerek yoksa false.
typedef CompressImage = Future<bool> Function(String path, String output);

/// Okunmuş sayfaların fotoğraflarını küçültür. Tam boy fotoğraf silinmez,
/// kitabın `originals` klasörüne geçer (Ayarlar > Depolama'dan silinir).
class PageImageCompressor {
  PageImageCompressor(this._files, {CompressImage? compress})
    : _compress = compress ?? ImageCompressor.compress;

  final AppFiles _files;
  final CompressImage _compress;

  /// Tarama sırası ve Ayarlar'daki düğme aynı sayfaya birlikte girmesin diye
  /// işler sırayla yapılır.
  Future<void> _last = Future.value();

  /// Fotoğraf küçüldüyse true; zaten küçükse ya da dosya yoksa false.
  Future<bool> compress(String relative) => _inOrder(() => _run(relative));

  /// Düzenlenmiş [tidied] dosyasını sayfanın fotoğrafı yapar, orijinali
  /// saklar; [commit] yeni yolu veritabanına yazar, sayfanın fotoğrafı bu
  /// arada değiştiyse false döner. Aynı sayfanın sıkıştırmasıyla çakışmasın
  /// diye aynı sıradan geçer. Sayfa değiştiyse ya da silindiyse false.
  Future<bool> replace(
    String relative,
    String tidied, {
    required Future<bool> Function(String path) commit,
  }) => _inOrder(() async {
    final path = await _files.saveTidied(relative, tidied);
    if (path == null) return false;
    if (!await commit(path)) {
      await _deleteFile(path);
      return false;
    }
    await _files.dropUntidied(relative);
    return true;
  });

  /// [replace] işini geri alır: sayfaya çekildiği fotoğrafı koyar. Orijinal
  /// silindiyse ya da sayfa bu arada değiştiyse false.
  Future<bool> restore(
    String tidied, {
    required Future<bool> Function(String path) commit,
  }) => _inOrder(() async {
    final path = await _files.restoreUntidied(tidied);
    if (path == null) return false;
    if (!await commit(path)) {
      await _deleteFile(path);
      return false;
    }
    await _deleteFile(tidied);
    try {
      if (!await _run(path)) await _files.dropSameOriginal(path);
    } catch (e) {
      // Sayfa geri döndü; yalnız fotoğrafı büyük kaldı.
      debugPrint('$path küçültülemedi: $e');
    }
    return true;
  });

  Future<void> _deleteFile(String relative) async {
    final file = File(_files.resolve(relative));
    if (await file.exists()) await file.delete();
  }

  Future<bool> _inOrder(Future<bool> Function() job) {
    final result = _last.then((_) => job());
    _last = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<bool> _run(String relative) async {
    if (AppFiles.originalOf(relative) == null) return false;
    final path = _files.resolve(relative);
    if (!await File(path).exists()) return false;
    // Aynı klasörde yazılır ki yerine koymak tek adımda olsun.
    final output = '$path.small';
    try {
      if (!await _compress(path, output)) return false;
      return await _files.replacePageImage(relative, output);
    } finally {
      final left = File(output);
      if (await left.exists()) await left.delete();
    }
  }
}
