import 'package:flutter/services.dart';

/// Cihazdaki ses sentezi ve iOS sözlüğü (ios/Runner/SpeechPlugin.swift).
class Speech {
  static const _channel = MethodChannel('bookworm/speech');

  /// [language] BCP 47 kodu, ör. en-US.
  static Future<void> speak(
    String text, {
    String language = 'en-US',
    bool slow = false,
  }) => _channel.invokeMethod('speak', {
    'text': text,
    'language': language,
    'slow': slow,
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
