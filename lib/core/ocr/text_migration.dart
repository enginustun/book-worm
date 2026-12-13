import 'package:drift/drift.dart' show Value;

import '../db/database.dart';
import 'ocr_punctuation.dart';

/// Sayfa metni yeniden çıkarılınca (ör. noktalama kuralları değişince)
/// sayfadaki vurguların ve bu sayfadan kaydedilmiş kartların cümlesini yeni
/// metne uydurur. Vurgu ve kart cümlesi metinde aynen arandığı için
/// "don't" → "don’t" gibi bir değişiklik onları kaybettirirdi; eski metin
/// yeni kurallardan geçirilip yeni metinde bulunursa o yazılır.
///
/// Sayfa elle düzeltilmişse (`editedText`) okuma ekranı onu gösterir; bu
/// durumda bir şey yapılmaz.
Future<void> migratePageAnchors(
  AppDatabase db, {
  required BookPage page,
  required String oldText,
  required String newText,
  required String language,
}) async {
  if (page.editedText != null || oldText == newText || oldText.isEmpty) return;
  String? moved(String s) {
    if (s.isEmpty || newText.contains(s)) return null;
    final fixed = fixOcrPunctuation(s, language: language).trim();
    if (fixed != s && newText.contains(fixed)) return fixed;
    // Kenardaki tırnak bağlama göre farklı kıvrılmış olabilir.
    final inner = fixed.replaceAll(RegExp('^[“‘"\']|[”’"\']\$'), '');
    if (inner.isNotEmpty && inner != s && newText.contains(inner)) return inner;
    return null;
  }

  for (final h in await db.watchHighlights(page.bookId).first) {
    if (h.pageId != page.id) continue;
    final content = moved(h.content.trim());
    if (content == null) continue;
    await db.updateHighlight(
      h.id,
      HighlightsCompanion(
        content: Value(content),
        start: Value(newText.indexOf(content)),
      ),
    );
  }
  for (final c in await db.watchCards().first) {
    if (c.pageId != page.id) continue;
    final sentence = c.contextSentence;
    if (sentence == null) continue;
    final fixed = moved(sentence.trim());
    if (fixed == null) continue;
    await db.updateCard(c.id, CardsCompanion(contextSentence: Value(fixed)));
  }
}
