import 'package:drift/drift.dart' show Value;

import '../../core/db/database.dart';
import '../../core/dictionary/lemmatizer.dart';
import '../highlights/highlight_ranges.dart';

/// Okurken yapılan düzeltme: sayfa metninde [start, end) aralığının yerine
/// [replacement] gelir.
class PageEdit {
  const PageEdit(this.start, this.end, this.replacement);

  /// Yazılanı sayfaya uygun hâle getirir: tek satır sonu boşluk olur,
  /// silinen kelimenin iki yanındaki boşluklardan biri de gider.
  factory PageEdit.typed(String text, int start, int end, String typed) {
    final clean = typed
        .split(RegExp(r'\n\s*\n'))
        .map((p) => p.replaceAll(RegExp(r'\s+'), ' ').trim())
        .where((p) => p.isNotEmpty)
        .join(paragraphSeparator);
    if (clean.isEmpty) {
      if (start > 0 && text[start - 1] == ' ') {
        start--;
      } else if (end < text.length && text[end] == ' ') {
        end++;
      }
    }
    return PageEdit(start, end, clean);
  }

  final int start;
  final int end;
  final String replacement;

  int get newEnd => start + replacement.length;

  String apply(String text) => text.replaceRange(start, end, replacement);

  /// Düzeltmeyi geri alan düzeltme.
  PageEdit inverse(String oldText) =>
      PageEdit(start, newEnd, oldText.substring(start, end));

  /// Eski metindeki bir aralığın yeni metindeki yeri: düzeltilen yere
  /// değiyorsa yeni yazıyı da kapsar, sonrasındaysa kayar.
  (int, int) moved(int a, int b) {
    final shift = newEnd - end;
    if (b <= start) return (a, b);
    if (a >= end) return (a + shift, b + shift);
    return (a < start ? a : start, b > end ? b + shift : newEnd);
  }
}

/// Düzeltmeyi sayfanın metnine yazar. Sayfadaki vurgular ve bu sayfadan
/// kaydedilmiş kartların cümlesi de düzelen metne uyar.
Future<void> applyPageEdit(
  AppDatabase db, {
  required int bookId,
  required int pageId,
  int? previousPageId,
  required String text,
  required PageEdit edit,
}) => db.transaction(() async {
  final updated = edit.apply(text);
  final highlights = await db.watchHighlights(bookId).first;
  final ranges = {
    for (final r in findHighlightRanges(text, pageId, previousPageId, [
      for (final h in highlights)
        HighlightRef(
          id: h.id,
          pageId: h.pageId,
          content: h.content,
          start: h.start,
        ),
    ]))
      r.id: r,
  };
  await db.updatePage(pageId, PagesCompanion(editedText: Value(updated)));

  for (final h in highlights) {
    final r = ranges[h.id];
    if (r == null) continue;
    final (a, b) = edit.moved(r.start, r.end);
    final before = text.substring(r.start, r.end);
    final after = updated.substring(a, b);
    if (after.trim().isEmpty) continue;
    var content = h.content.trim();
    if (before != after) {
      // Sayfa sınırında bölünen vurgunun yalnız bu sayfadaki parçası değişir.
      if (h.pageId != pageId) {
        content = content.substring(0, content.length - before.length) + after;
      } else {
        content = after + content.substring(before.length);
      }
    }
    final start = h.pageId == pageId ? a : h.start;
    if (content == h.content && start == h.start) continue;
    await db.updateHighlight(
      h.id,
      HighlightsCompanion(content: Value(content), start: Value(start)),
    );
  }

  final oldSentence = sentenceAt(text, edit.start);
  final newSentence = sentenceAt(updated, edit.start.clamp(0, updated.length));
  final oldWord = text.substring(edit.start, edit.end);
  if (oldSentence.isEmpty || newSentence.isEmpty) return;
  for (final c in await db.watchCards().first) {
    if (c.pageId != pageId || c.contextSentence != oldSentence) continue;
    await db.updateCard(
      c.id,
      CardsCompanion(
        contextSentence: Value(newSentence),
        surfaceForm: c.surfaceForm == oldWord && edit.replacement.isNotEmpty
            ? Value(edit.replacement)
            : const Value.absent(),
      ),
    );
  }
});
