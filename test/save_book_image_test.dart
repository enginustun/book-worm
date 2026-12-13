import 'dart:io';

import 'package:bookworm/core/files/app_files.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('bookworm/vision_ocr');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory dir;
  late File photo;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('cover');
    photo = await File('${dir.path}/foto.jpg').writeAsString('büyük');
  });
  tearDown(() async {
    messenger.setMockMethodCallHandler(channel, null);
    await dir.delete(recursive: true);
  });

  Future<String> save() async {
    final files = AppFiles.at('${dir.path}/belgeler');
    final path = await files.saveBookImage(photo.path, name: 'cover');
    return File(files.resolve(path)).readAsString();
  }

  test('büyük kapak fotoğrafının küçüğü saklanır', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      final args = call.arguments as Map;
      expect(args['maxSide'], 2000);
      await File(args['output'] as String).writeAsString('küçük');
      return true;
    });
    expect(await save(), 'küçük');
  });

  test('küçültmek gerekmiyorsa fotoğraf olduğu gibi kopyalanır', () async {
    messenger.setMockMethodCallHandler(channel, (_) async => false);
    expect(await save(), 'büyük');
  });

  test('küçültme başarısız olursa fotoğraf yine saklanır', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => throw PlatformException(code: 'compress_failed'),
    );
    expect(await save(), 'büyük');
    expect(await photo.exists(), isTrue);
  });
}
