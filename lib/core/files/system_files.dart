import 'package:flutter/services.dart';

/// Paylaşım menüsü, dosya seçici ve uygulama içi web sayfası (ios/Runner/FilesPlugin.swift).
class SystemFiles {
  static const _channel = MethodChannel('bookworm/files');

  static Future<bool> share(String path) async =>
      await _channel.invokeMethod<bool>('share', {'path': path}) ?? false;

  /// Web sayfasını uygulama içinde (Safari görünümü) açar.
  static Future<bool> openUrl(Uri url) async =>
      await _channel.invokeMethod<bool>('openUrl', {'url': '$url'}) ?? false;

  static Future<String?> pick({String extension = 'zip'}) =>
      _channel.invokeMethod<String>('pick', {'extension': extension});
}
