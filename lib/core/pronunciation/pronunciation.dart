import 'package:flutter/services.dart';

/// Telaffuz alıştırması için konuşma tanıma (iOS Speech, destekliyorsa
/// cihazda). Dinleme sırasında ara sonuçlar [onPartial], bitince sonuç
/// [onFinal] ile gelir.
class Pronunciation {
  static const _channel = MethodChannel('bookworm/pronounce');

  static void Function(String text)? onPartial;
  static void Function(String text)? onFinal;
  static bool _handlerSet = false;

  static void _ensureHandler() {
    if (_handlerSet) return;
    _handlerSet = true;
    _channel.setMethodCallHandler((call) async {
      final text = ((call.arguments as Map?)?['text'] as String?) ?? '';
      switch (call.method) {
        case 'onPartial':
          onPartial?.call(text);
        case 'onFinal':
          onFinal?.call(text);
      }
    });
  }

  /// Dinlemeye başlar. İzin verilmezse PlatformException (kod
  /// speechDenied / micDenied), tanıma yoksa kod failed.
  static Future<void> start({
    required String language,
    List<String> hints = const [],
  }) {
    _ensureHandler();
    return _channel.invokeMethod('start', {
      'language': language,
      'hints': hints,
    });
  }

  /// Dinlemeyi bitirir; sonuç [onFinal] ile gelir.
  static Future<void> stop() => _channel.invokeMethod('stop');

  /// Sonuç beklemeden bırakır.
  static Future<void> cancel() => _channel.invokeMethod('cancel');
}

/// Beklenen metnin bir kelimesi ve söylenip söylenmediği.
class SpokenWord {
  const SpokenWord(this.start, this.end, this.text, this.matched);

  /// Metindeki aralık.
  final int start;
  final int end;
  final String text;
  final bool matched;
}

final _token = RegExp(r"[\p{L}\p{N}]+(?:['’][\p{L}]+)*", unicode: true);

String _norm(String w) => w.toLowerCase().replaceAll('’', "'");

/// Söyleneni [expected] metniyle kelime kelime karşılaştırır (en uzun ortak
/// dizi): sırası doğru söylenen kelimeler eşleşmiş sayılır.
List<SpokenWord> compareSpeech(String expected, String heard) {
  final exp = _token.allMatches(expected).toList();
  final got = _token.allMatches(heard).map((m) => _norm(m[0]!)).toList();
  final a = exp.map((m) => _norm(m[0]!)).toList();
  final n = a.length, m = got.length;
  // lcs[i][j]: a[i:] ile got[j:] arasındaki en uzun ortak dizi.
  final lcs = List.generate(n + 1, (_) => List.filled(m + 1, 0));
  for (var i = n - 1; i >= 0; i--) {
    for (var j = m - 1; j >= 0; j--) {
      lcs[i][j] = _same(a[i], got[j])
          ? lcs[i + 1][j + 1] + 1
          : (lcs[i + 1][j] > lcs[i][j + 1] ? lcs[i + 1][j] : lcs[i][j + 1]);
    }
  }
  final matched = List.filled(n, false);
  var i = 0, j = 0;
  while (i < n && j < m) {
    if (_same(a[i], got[j])) {
      matched[i] = true;
      i++;
      j++;
    } else if (lcs[i + 1][j] >= lcs[i][j + 1]) {
      i++;
    } else {
      j++;
    }
  }
  return [
    for (var k = 0; k < n; k++)
      SpokenWord(exp[k].start, exp[k].end, exp[k][0]!, matched[k]),
  ];
}

/// Kısaltmalar tanımada açık yazılabilir (I'm / I am değil, ama "it's" ~
/// "its" gibi): kesme işareti yok sayılarak da karşılaştırılır.
bool _same(String a, String b) =>
    a == b || a.replaceAll("'", '') == b.replaceAll("'", '');

/// Doğru söylenen kelimelerin oranı (0–1).
double speechScore(List<SpokenWord> words) =>
    words.isEmpty ? 0 : words.where((w) => w.matched).length / words.length;
