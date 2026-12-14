import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/app_settings.dart';

/// İnternette bulunan bir kitap (Open Library ya da Google Books).
class BookMatch {
  const BookMatch({
    required this.title,
    required this.author,
    required this.coverUrl,
    required this.source,
    this.year,
    this.score = 0,
    this.workKey,
    this.otherCovers = const [],
  });

  final String title;
  final String author;
  final String coverUrl;
  final LookupSource source;
  final int? year;

  /// Sırttan okunan ad ve yazarla benzerlik (0–1), bkz. [scoreMatch].
  final double score;

  /// Open Library'deki eser (`/works/OL…W`); baskıları bununla bulunur.
  final String? workKey;

  /// Aynı aramada çıkan, uygun sayılan diğer sonuçların kapakları. Bütün
  /// seçenekler için bkz. [BookLookup.coverOptions].
  final List<CoverOption> otherCovers;

  CoverOption get cover =>
      CoverOption(url: coverUrl, source: source, year: year);

  /// Bu puanla kapak kendiliğinden seçili gelir.
  bool get confident => score >= confidentScore;

  BookMatch copyWith({
    CoverOption? cover,
    double? score,
    String? workKey,
    List<CoverOption>? otherCovers,
  }) => BookMatch(
    title: title,
    author: author,
    coverUrl: cover?.url ?? coverUrl,
    source: cover?.source ?? source,
    year: cover == null ? year : cover.year,
    score: score ?? this.score,
    workKey: workKey ?? this.workKey,
    otherCovers: otherCovers ?? this.otherCovers,
  );

  @override
  String toString() => '$title / $author ($source, $score)';
}

/// Bir kitabın seçilebilecek kapaklarından biri.
class CoverOption {
  const CoverOption({
    required this.url,
    required this.source,
    this.year,
    this.extraImages = const [],
  });

  final String url;
  final LookupSource source;

  /// Baskının ön kapaktan sonraki görselleri (büyük boy). Open Library'de
  /// çoğu zaman arka kapaktır ama etiketli değildir: kullanıcı seçer.
  final List<String> extraImages;

  /// Baskının yılı.
  final int? year;

  /// Listede gösterilecek küçük boy; indirilen [url] büyük boydur.
  String get previewUrl => source == LookupSource.openLibrary
      ? url.replaceFirst(RegExp(r'-L\.jpg$'), '-M.jpg')
      : url;
}

/// Aynı kapağı bir kez, ilk geçtiği yerde bırakır. Sonraki kopyada baskının
/// diğer görselleri varsa onlar alınır.
List<CoverOption> uniqueCovers(Iterable<CoverOption> covers) {
  final out = <CoverOption>[];
  final at = <String, int>{};
  for (final c in covers) {
    final i = at[c.url];
    if (i == null) {
      at[c.url] = out.length;
      out.add(c);
    } else if (out[i].extraImages.isEmpty && c.extraImages.isNotEmpty) {
      final kept = out[i];
      out[i] = CoverOption(
        url: kept.url,
        source: kept.source,
        year: kept.year ?? c.year,
        extraImages: c.extraImages,
      );
    }
  }
  return out;
}

enum LookupSource {
  openLibrary('Open Library'),
  googleBooks('Google Books');

  const LookupSource(this.label);

  final String label;
}

/// Bu puanın altındaki eşleşmeler gösterilmez.
const minScore = 0.65;

/// Bu puanın üstündekilerde kapak kendiliğinden seçili gelir.
const confidentScore = 0.85;

/// Karşılaştırma için: küçük harf, yalnız harf ve rakam; Türkçe harfler
/// sadeleşir (OCR "ı"yı "i", "ş"yi "s" okuyabilir).
String foldText(String s) {
  const from = 'çğıiöşüâîû';
  const to = 'cgiiosuaiu';
  final lower = s.toLowerCase();
  final b = StringBuffer();
  for (final r in lower.runes) {
    final c = String.fromCharCode(r);
    final i = from.indexOf(c);
    final f = i >= 0 ? to[i] : c;
    if (RegExp(r'[a-z0-9]').hasMatch(f)) b.write(f);
  }
  return b.toString();
}

int _distance(String a, String b) {
  var prev = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final cur = [i, ...List<int>.filled(b.length, 0)];
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      cur[j] = [
        prev[j] + 1,
        cur[j - 1] + 1,
        prev[j - 1] + cost,
      ].reduce((x, y) => x < y ? x : y);
    }
    prev = cur;
  }
  return prev[b.length];
}

double _similarity(String a, String b) {
  if (a.isEmpty || b.isEmpty) return 0;
  if (a == b) return 1;
  final longer = a.length > b.length ? a : b;
  return 1 - _distance(a, b) / longer.length;
}

/// Başlık benzerliği; alt başlık (":" sonrası) varsa yalnız asıl başlıkla da
/// denenir, sırtta çoğu zaman alt başlık yazmaz.
double titleSimilarity(String scanned, String found) {
  final s = foldText(scanned);
  var best = _similarity(s, foldText(found));
  final main = found.split(RegExp(r'[:(]')).first;
  if (main != found) {
    best = [
      best,
      _similarity(s, foldText(main)),
    ].reduce((a, b) => a > b ? a : b);
  }
  return best;
}

/// Yazarın soyadı (ya da en uzun adı) bulunan yazarlarda geçiyor mu?
double authorSimilarity(String scanned, String found) {
  final words = [
    for (final w in scanned.split(RegExp(r'\s+')))
      if (foldText(w).length >= 3) foldText(w),
  ];
  final other = [
    for (final w in found.split(RegExp(r'[\s,;.]+')))
      if (foldText(w).length >= 3) foldText(w),
  ];
  if (words.isEmpty || other.isEmpty) return 0;
  var best = 0.0;
  for (final w in words) {
    for (final o in other) {
      final s = _similarity(w, o);
      if (s > best) best = s;
    }
  }
  return best >= 0.8 ? best : 0;
}

/// Sırttan okunan ad ve yazara göre puan (0–1). Yazar okunamadıysa yalnız
/// başlığa bakılır ama puan [confidentScore]'a ulaşmaz: kullanıcı seçsin.
double scoreMatch(String title, String author, BookMatch m) {
  final t = titleSimilarity(title, m.title);
  if (author.trim().isEmpty) return t * 0.84;
  final a = authorSimilarity(author, m.author);
  return t * 0.7 + a * 0.3;
}

List<BookMatch> parseOpenLibrary(Map<String, dynamic> json) => [
  for (final d in (json['docs'] as List? ?? const []))
    if (d case {'title': final String title, 'cover_i': final int cover})
      BookMatch(
        title: title,
        author: ((d['author_name'] as List?) ?? const []).join(', '),
        coverUrl: _openLibraryCover(cover),
        source: LookupSource.openLibrary,
        year: d['first_publish_year'] as int?,
        workKey: d['key'] as String?,
      ),
];

String _openLibraryCover(int id) =>
    'https://covers.openlibrary.org/b/id/$id-L.jpg';

/// En çok bu kadar baskının kapağı gösterilir.
const maxEditionCovers = 8;

/// Bir eserin baskılarının (`/works/…/editions.json`) kapakları: tekrarsız,
/// yeni baskılar önde, yılı bilinmeyenler sonda.
List<CoverOption> parseEditions(Map<String, dynamic> json) {
  final covers = <CoverOption>[];
  for (final e in (json['entries'] as List? ?? const [])) {
    if (e is! Map) continue;
    final year = RegExp(r'\b(1[5-9]|20)\d\d\b')
        .firstMatch('${e['publish_date'] ?? ''}')
        ?.group(0);
    // Baskının ilk görseli ön kapaktır, varsa sonrakiler çoğunlukla arka
    // kapak; silinen görsel -1 ya da null olur.
    final ids = (e['covers'] as List? ?? const [])
        .whereType<int>()
        .where((c) => c > 0)
        .toList();
    if (ids.isEmpty) continue;
    covers.add(
      CoverOption(
        url: _openLibraryCover(ids.first),
        source: LookupSource.openLibrary,
        year: year == null ? null : int.parse(year),
        extraImages: [for (final id in ids.skip(1)) _openLibraryCover(id)],
      ),
    );
  }
  // List.sort sırayı korumaz; eşit yıllarda gelen sıra kalsın.
  final order = List.generate(covers.length, (i) => i)
    ..sort((a, b) {
      final byYear = (covers[b].year ?? 0).compareTo(covers[a].year ?? 0);
      return byYear != 0 ? byYear : a.compareTo(b);
    });
  return uniqueCovers([for (final i in order) covers[i]])
      .take(maxEditionCovers)
      .toList();
}

List<BookMatch> parseGoogleBooks(Map<String, dynamic> json) {
  final out = <BookMatch>[];
  for (final item in (json['items'] as List? ?? const [])) {
    final v = item is Map ? item['volumeInfo'] : null;
    if (v is! Map || v['title'] is! String) continue;
    final url = _googleImage(v['imageLinks']);
    if (url == null) continue;
    out.add(
      BookMatch(
        title: v['title'] as String,
        author: ((v['authors'] as List?) ?? const []).join(', '),
        coverUrl: url,
        source: LookupSource.googleBooks,
        year: int.tryParse(
          ((v['publishedDate'] as String?) ?? '').split('-').first,
        ),
      ),
    );
  }
  return out;
}

String? _googleImage(Object? links) {
  if (links is! Map) return null;
  for (final k in ['large', 'medium', 'small', 'thumbnail']) {
    if (links[k] case final String url) {
      return url
          .replaceFirst('http://', 'https://')
          .replaceAll('&edge=curl', '');
    }
  }
  return null;
}

/// Sırttan okunan ad ve yazarla internette kitap arar, kapağını indirir.
/// Gönderilen tek şey ad ve yazardır. Önce Open Library (saniyede en çok
/// bir istek), bulunamazsa ve [googleKey] varsa Google Books (anahtarsız
/// günlük kotası 0 olduğundan anahtar yoksa hiç sorulmaz).
class BookLookup {
  BookLookup({HttpClient Function()? client, this.googleKey, this._fetch})
    : _client = client ?? HttpClient.new;

  final HttpClient Function() _client;

  /// Testte ağ yerine kullanılır; 200 dışı yanıtta [HttpStatusException] atar.
  final Future<List<int>> Function(Uri uri)? _fetch;

  final String? googleKey;

  /// Google kotayı ya da anahtarı reddetti: uygulama kapanana ya da anahtar
  /// değişene kadar yeniden sorulmaz.
  bool _googleRefused = false;

  /// Open Library'ye sıradaki isteğin en erken gidebileceği an.
  DateTime? _openLibraryFree;

  /// En iyi eşleşme ([minScore] üstü) ya da null. Bağlantı yoksa hata
  /// fırlatır; çağıran bütün aramayı bırakabilir.
  Future<BookMatch?> find(String title, String author) async {
    if (foldText(title).length < 2) return null;
    Object? openLibraryError;
    BookMatch? best;
    try {
      best = _best(title, author, await _openLibrary(title, author));
    } catch (e) {
      openLibraryError = e;
    }
    final key = googleKey;
    if (key != null && !_googleRefused && (best == null || !best.confident)) {
      try {
        final g = _best(title, author, await _google(title, author, key));
        if (g != null && (best == null || g.score > best.score)) {
          // Open Library'de bulunan eserin baskıları da seçenek kalsın.
          best = g.copyWith(
            workKey: best?.workKey,
            otherCovers: [
              ...g.otherCovers,
              if (best != null) ...[best.cover, ...best.otherCovers],
            ],
          );
        } else if (g != null && best != null) {
          best = best.copyWith(
            otherCovers: [...best.otherCovers, g.cover, ...g.otherCovers],
          );
        }
        openLibraryError = null;
      } catch (_) {}
    }
    // Hiçbiri yanıt vermediyse büyük olasılıkla internet yok.
    if (openLibraryError != null) throw openLibraryError;
    return best;
  }

  /// [find] ile bulunan kitabın seçilebilecek kapakları, şu anki başta:
  /// Open Library'deki baskılar ve anahtar varsa Google'daki uygun
  /// sonuçlar. Ağ isteği yaptığından yalnız kullanıcı isteyince çağrılır.
  /// Yeni seçenek yoksa ve bir kaynak yanıt vermediyse hata fırlatır.
  Future<List<CoverOption>> coverOptions(
    BookMatch match,
    String title,
    String author,
  ) async {
    Object? error;
    var editions = const <CoverOption>[];
    var google = const <CoverOption>[];
    if (match.workKey case final work?) {
      try {
        editions = await _editions(work);
      } catch (e) {
        error = e;
      }
    }
    final key = googleKey;
    if (key != null && !_googleRefused) {
      try {
        final g = _best(title, author, await _google(title, author, key));
        if (g != null) google = [g.cover, ...g.otherCovers];
      } catch (e) {
        error ??= e;
      }
    }
    final all = uniqueCovers([
      match.cover,
      ...editions,
      ...google,
      ...match.otherCovers,
    ]);
    if (all.length == 1 && error != null) throw error;
    return all;
  }

  BookMatch? _best(String title, String author, List<BookMatch> found) {
    final good = [
      for (final m in found)
        if (scoreMatch(title, author, m) case final s when s >= minScore)
          m.copyWith(score: s),
    ];
    if (good.isEmpty) return null;
    final best = good.reduce((a, b) => b.score > a.score ? b : a);
    return best.copyWith(
      otherCovers: [
        for (final m in good)
          if (!identical(m, best)) m.cover,
      ],
    );
  }

  /// Open Library saniyede en çok bir istek ister; aynı anda gelen istekler
  /// sıraya girer.
  Future<void> _openLibraryTurn() async {
    final now = DateTime.now();
    final free = _openLibraryFree;
    final turn = free != null && free.isAfter(now) ? free : now;
    _openLibraryFree = turn.add(const Duration(milliseconds: 1100));
    if (turn.isAfter(now)) await Future<void>.delayed(turn.difference(now));
  }

  Future<List<CoverOption>> _editions(String workKey) async {
    await _openLibraryTurn();
    return parseEditions(
      await _json(
        Uri.https('openlibrary.org', '$workKey/editions.json', {'limit': '30'}),
      ),
    );
  }

  Future<List<BookMatch>> _openLibrary(String title, String author) async {
    await _openLibraryTurn();
    final uri = Uri.https('openlibrary.org', '/search.json', {
      'title': title,
      if (author.trim().isNotEmpty) 'author': author,
      'fields': 'key,title,author_name,cover_i,first_publish_year',
      'limit': '5',
    });
    return parseOpenLibrary(await _json(uri));
  }

  Future<List<BookMatch>> _google(
    String title,
    String author,
    String key,
  ) async {
    final q = [
      'intitle:$title',
      if (author.trim().isNotEmpty) 'inauthor:$author',
    ].join(' ');
    final uri = Uri.https('www.googleapis.com', '/books/v1/volumes', {
      'q': q,
      'maxResults': '5',
      'printType': 'books',
      'key': key,
    });
    try {
      return parseGoogleBooks(await _json(uri));
    } on HttpStatusException catch (e) {
      if (e.status == HttpStatus.tooManyRequests ||
          e.status == HttpStatus.forbidden) {
        _googleRefused = true;
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _json(Uri uri) async =>
      jsonDecode(utf8.decode(await _bytes(uri))) as Map<String, dynamic>;

  /// Kapağı geçici bir dosyaya indirir.
  Future<String> downloadCover(String url) async {
    final bytes = await _bytes(Uri.parse(url));
    // Open Library kapağı olmayanlar için 1×1 boş görsel verebilir.
    if (bytes.length < 1000) throw const HttpException('Kapak boş');
    final dir = await Directory.systemTemp.createTemp('cover');
    final file = File('${dir.path}/cover.jpg');
    await file.writeAsBytes(bytes);
    return file.path;
  }

  Future<List<int>> _bytes(Uri uri) async {
    final fetch = _fetch;
    if (fetch != null) return fetch(uri);
    final client = _client()
      ..connectionTimeout = const Duration(seconds: 8)
      ..userAgent = 'LingoWorm/1.0 (iOS kitap uygulamasi)';
    try {
      final request = await client.getUrl(uri);
      final response = await request.close().timeout(
        const Duration(seconds: 12),
      );
      final bytes = await response
          .fold<List<int>>([], (a, b) => a..addAll(b))
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) {
        throw HttpStatusException(response.statusCode, uri.host);
      }
      return bytes;
    } finally {
      client.close();
    }
  }
}

/// 200 dışı yanıt. Yalnız sunucu adını taşır: tam adreste anahtar olabilir.
class HttpStatusException extends HttpException {
  HttpStatusException(this.status, String host) : super('HTTP $status ($host)');

  final int status;
}

final bookLookupProvider = Provider<BookLookup>(
  (ref) => BookLookup(
    googleKey: ref.watch(settingsProvider.select((s) => s.googleBooksKey)),
  ),
);
