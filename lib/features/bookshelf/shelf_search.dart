import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';

/// Raftaki arama: null kapalı, boş yazı açık ama henüz bir şey yazılmamış.
/// Eşleşen kitaplar parlak, diğerleri soluk görünür.
class ShelfQuery extends Notifier<String?> {
  @override
  String? build() => null;

  void open() => state ??= '';

  void set(String query) => state = query;

  void close() => state = null;
}

final shelfQueryProvider = NotifierProvider<ShelfQuery, String?>(
  ShelfQuery.new,
);

/// Aramada karşılaştırılacak biçim: küçük harf, Türkçe harfler ve noktalı
/// büyük İ sadeleşir ("utangac ayi" → "UTANGAÇ AYI" ile eşleşir).
String foldForSearch(String text) {
  const plain = {
    'ç': 'c',
    'ğ': 'g',
    'ı': 'i',
    'ö': 'o',
    'ş': 's',
    'ü': 'u',
    'â': 'a',
    'î': 'i',
    'û': 'u',
    'é': 'e',
  };
  final lower = text.toLowerCase().replaceAll('̇', '');
  final out = StringBuffer();
  for (final ch in lower.split('')) {
    out.write(plain[ch] ?? ch);
  }
  return out.toString();
}

/// Kitap aramaya uyuyor mu: yazılan her sözcük adda ya da yazarda geçmeli.
/// Boş arama her kitaba uyar.
bool shelfSearchMatches(Book book, String query) {
  final words = foldForSearch(
    query,
  ).split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  if (words.isEmpty) return true;
  final text = foldForSearch('${book.title} ${book.author}');
  return words.every(text.contains);
}
