import 'dart:convert';
import 'dart:io';

/// İnternetten kelime çevirisi (MyMemory, anahtarsız ücretsiz servis).
/// Yalnızca kullanıcı "İnternetten bul" deyince çağrılır; gönderilen tek
/// şey kelimenin kendisi.
class OnlineTranslator {
  OnlineTranslator({HttpClient Function()? client})
    : _client = client ?? HttpClient.new;

  final HttpClient Function() _client;

  /// Cümle çevirisi: yalnızca makine çevirisi.
  Future<String?> translateText(
    String text, {
    String source = 'en',
    String target = 'tr',
  }) async {
    final json = await _get(text, source, target);
    if (json['responseData'] case {'translatedText': final String t}) {
      return t.trim().isEmpty ? null : t.trim();
    }
    return null;
  }

  /// Çeviri önerileri (en çok 5); bağlantı yoksa SocketException vb.
  Future<List<String>> translate(
    String word, {
    String source = 'en',
    String target = 'tr',
  }) async => parseTranslations(word, await _get(word, source, target));

  Future<Map<String, dynamic>> _get(
    String word,
    String source,
    String target,
  ) async {
    final uri = Uri.https('api.mymemory.translated.net', '/get', {
      'q': word,
      'langpair': '$source|$target',
    });
    final client = _client()..connectionTimeout = const Duration(seconds: 8);
    try {
      final request = await client.getUrl(uri);
      final response = await request.close().timeout(
        const Duration(seconds: 10),
      );
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode != 200) {
        throw HttpException('HTTP ${response.statusCode}', uri: uri);
      }
      return jsonDecode(body) as Map<String, dynamic>;
    } finally {
      client.close();
    }
  }
}

/// Yanıttaki makine çevirisi ve kelimenin tam kendisi için kayıtlı
/// çeviriler; tekrarlar ve kelimenin aynısı atılır.
List<String> parseTranslations(String word, Map<String, dynamic> json) {
  final candidates = <String>[
    if (json['responseData'] case {'translatedText': final String t}) t,
    for (final m in (json['matches'] as List? ?? const []))
      if (m case {'segment': final String s, 'translation': final String t}
          when s.trim().toLowerCase() == word.trim().toLowerCase())
        t,
  ];
  final seen = <String>{};
  final result = <String>[];
  for (var c in candidates) {
    c = c.trim().replaceAll(RegExp(r'[.!?]+$'), '');
    if (c.isEmpty || c.length > 60) continue;
    // Cihazdaki çeviriyle tutarlı: baş harf hep büyük.
    c = capitalizeFirst(c);
    final key = c.toLowerCase();
    if (key == word.toLowerCase() || !seen.add(key)) continue;
    result.add(c);
    if (result.length == 5) break;
  }
  return result;
}

/// Baş harfi büyütür; Türkçede i → İ, ı → I.
String capitalizeFirst(String s) {
  if (s.isEmpty) return s;
  final first = switch (s[0]) {
    'i' => 'İ',
    'ı' => 'I',
    final c => c.toUpperCase(),
  };
  return first + s.substring(1);
}
