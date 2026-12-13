import 'dart:async';
import 'dart:io';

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
  Future<bool> compress(String relative) {
    final result = _last.then((_) => _run(relative));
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
