import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';

import '../db/database.dart';
import '../files/app_files.dart';
import '../languages/languages.dart';
import 'page_text.dart';
import 'vision_ocr.dart';

/// Bekleyen sayfaları sırayla Apple Vision ile okur. Tarama ekranı
/// beklemez; uygulama kapanıp açılınca kalan sayfalar kaldığı yerden okunur.
class PageOcrQueue {
  PageOcrQueue(this._db, this._files);

  final AppDatabase _db;
  final AppFiles _files;
  bool _running = false;

  /// Kuyruğu çalıştırır; zaten çalışıyorsa bir şey yapmaz.
  Future<void> kick() async {
    if (_running) return;
    _running = true;
    try {
      while (true) {
        final pending = await _db.pendingOcrPages();
        if (pending.isEmpty) break;
        for (final page in pending) {
          await _process(page);
        }
      }
    } finally {
      _running = false;
    }
  }

  Future<void> _process(BookPage page) async {
    try {
      final book = await _db.getBook(page.bookId);
      if (book == null || page.imagePath == null) return;
      final result = await VisionOcr.recognizeFile(
        _files.resolve(page.imagePath!),
        languages: [languageByCode(book.language).visionCode],
      );
      final lines = [for (final l in result.lines) OcrLine(l.text, l.box)];
      final analyzed = analyzePage(
        lines,
        runningHeaders: [book.title, book.author],
      );
      await _db.updatePage(
        page.id,
        PagesCompanion(
          ocrText: Value(analyzed.text),
          ocrLines: Value(
            jsonEncode([
              for (final l in lines)
                [l.text, l.box.left, l.box.top, l.box.right, l.box.bottom],
            ]),
          ),
          printedPageNo: page.pageNoManual
              ? const Value.absent()
              : Value(analyzed.printedPageNo),
          ocrStatus: const Value(OcrStatus.done),
        ),
      );
    } catch (e) {
      debugPrint('Sayfa ${page.id} okunamadı: $e');
      await _db.updatePage(
        page.id,
        const PagesCompanion(ocrStatus: Value(OcrStatus.failed)),
      );
    }
  }

  /// Sayfayı yeniden okunmak üzere kuyruğa koyar.
  Future<void> retry(int pageId) async {
    await _db.updatePage(
      pageId,
      const PagesCompanion(ocrStatus: Value(OcrStatus.pending)),
    );
    await kick();
  }
}
