import 'package:flutter/services.dart';

/// Cihazdaki ses sentezi ve iOS sözlüğü (ios/Runner/SpeechPlugin.swift).
/// Cihazdaki bir ses. [quality]: 1 standart, 2 gelişmiş, 3 premium.
class SpeechVoice {
  const SpeechVoice(this.id, this.name, this.language, this.quality);

  final String id;
  final String name;
  final String language;
  final int quality;
}

class Speech {
  static const _channel = MethodChannel('bookworm/speech');

  /// Ayarlarda seçilen ses; null ise yüklü en kaliteli ses.
  static String? voiceId;

  /// Sesli okuma hızı (iOS varsayılanına göre çarpan).
  static double readingRate = 0.9;

  static List<SpeechVoice> _parseVoices(List<Object?>? raw) =>
      [
        for (final v in raw ?? const [])
          if (v case {
            'id': final String id,
            'name': final String name,
            'language': final String lang,
            'quality': final int q,
          })
            SpeechVoice(id, name, lang, q),
      ]..sort((a, b) {
        final q = b.quality.compareTo(a.quality);
        return q != 0 ? q : a.name.compareTo(b.name);
      });

  /// Dil için yüklü sesler (en kaliteliler önce).
  static Future<List<SpeechVoice>> voices(String language) async =>
      _parseVoices(
        await _channel.invokeMethod<List<Object?>>('voices', {
          'language': language,
        }),
      );

  /// Seçim yoksa kullanılacak ses.
  static Future<String?> bestVoice(String language) =>
      _channel.invokeMethod<String>('bestVoice', {'language': language});

  /// Sesli okuma: [onRange] okunan aralıkla, [onDone] metin bitince çağrılır
  /// ([id] okumayı ayırt eder).
  static void Function(int id, int start, int end)? onRange;
  static void Function(int id)? onDone;
  static bool _handlerSet = false;

  static void _ensureHandler() {
    if (_handlerSet) return;
    _handlerSet = true;
    _channel.setMethodCallHandler((call) async {
      final a = (call.arguments as Map?) ?? const {};
      switch (call.method) {
        case 'onReadRange':
          onRange?.call(a['id'] as int, a['start'] as int, a['end'] as int);
        case 'onReadDone':
          onDone?.call(a['id'] as int);
      }
    });
  }

  static Future<void> readAloud(
    String text, {
    required int id,
    String language = 'en-US',
  }) {
    _ensureHandler();
    return _channel.invokeMethod('readAloud', {
      'text': text,
      'id': id,
      'language': language,
      'voice': voiceId,
      'rate': readingRate,
    });
  }

  static Future<void> pauseReading() => _channel.invokeMethod('pauseReading');
  static Future<void> continueReading() =>
      _channel.invokeMethod('continueReading');
  static Future<void> stopReading() => _channel.invokeMethod('stopReading');

  /// [language] BCP 47 kodu, ör. en-US.
  static Future<void> speak(
    String text, {
    String language = 'en-US',
    bool slow = false,
  }) => _channel.invokeMethod('speak', {
    'text': text,
    'language': language,
    'slow': slow,
    'voice': voiceId,
  });

  /// Apple Çeviri ile cihazda çeviri. Dil paketi yoksa
  /// PlatformException(code: notInstalled), desteklenmiyorsa unsupported.
  static Future<String?> translate(
    String text, {
    String source = 'en',
    String target = 'tr',
  }) => _channel.invokeMethod<String>('translate', {
    'text': text,
    'source': source,
    'target': target,
  });

  /// Dil paketini indirmek için sistemin izin penceresini açar.
  static Future<bool> prepareTranslation({
    String source = 'en',
    String target = 'tr',
  }) async =>
      await _channel.invokeMethod<bool>('prepareTranslation', {
        'source': source,
        'target': target,
      }) ??
      false;

  static Future<bool> hasSystemDefinition(String word) async =>
      await _channel.invokeMethod<bool>('hasSystemDefinition', {
        'word': word,
      }) ??
      false;

  static Future<void> showSystemDictionary(String word) =>
      _channel.invokeMethod('showSystemDictionary', {'word': word});
}
