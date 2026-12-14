// ignore_for_file: avoid_print
// run.sh çağırır: tidy.dart <yardımcı program> <çıktı klasörü> <foto>...
// Ortamda DUZ=0 ise satırlar düzleştirilmez (karşılaştırma için).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bookworm/core/ocr/page_dewarp.dart';
import 'package:bookworm/core/ocr/page_tidy.dart';

Future<Map<String, dynamic>> read(String tool, String path) async =>
    jsonDecode((await Process.run(tool, ['read', path])).stdout as String)
        as Map<String, dynamic>;

Future<GrayPage> gray(String tool, String path, TidyTrace trace) async {
  final result = await Process.run(tool, [
    'gray',
    path,
    '${trace.width}',
    '${trace.height}',
    for (final p in trace.source) ...['${p.x}', '${p.y}'],
  ], stdoutEncoding: null);
  return GrayPage(
    Uint8List.fromList(result.stdout as List<int>),
    trace.width,
    trace.height,
  );
}

int letters(Map<String, dynamic> page) => [
  for (final l in page['lines'] as List) ((l as Map)['text'] as String).length,
].fold(0, (a, b) => a + b);

Future<void> main(List<String> args) async {
  BookCanvas? canvas;
  final queue = args.sublist(2);
  final waiting = <String>[];
  while (queue.isNotEmpty) {
    final path = queue.removeAt(0);
    final name = path.split('/').last;
    final page = await read(args[0], path);
    final lines = [
      for (final l in page['lines'] as List)
        TidyLine(
          [
            for (var i = 0; i < 8; i += 2)
              Pt(
                ((l as Map)['quad'][i] as num).toDouble(),
                (l['quad'][i + 1] as num).toDouble(),
              ),
          ],
          confidence: ((l as Map)['confidence'] as num).toDouble(),
          text: l['text'] as String,
        ),
    ];
    TidyResult plan0({
      ({TidyTrace trace, PageWarp warp, PageStretch? stretch})? dewarp,
    }) => planTidy(
      lines,
      width: (page['width'] as num).toDouble(),
      height: (page['height'] as num).toDouble(),
      canvas: canvas,
      dewarp: dewarp,
    );
    final result = plan0();
    if (result.outcome == TidyOutcome.waiting) waiting.add(path);
    var plan = result.plan;
    if (plan == null) {
      print('$name ${result.outcome.name}');
      continue;
    }
    if (canvas == null) {
      canvas = plan.canvas;
      print(
        'tuval ${canvas.width}x${canvas.height} satır ${canvas.lineHeight}',
      );
      queue.addAll(waiting);
    }
    var bend = '';
    if (Platform.environment['DUZ'] != '0') {
      final trace = plan.trace;
      final image = await gray(args[0], path, trace);
      final watch = Stopwatch()..start();
      final found = trace.findWarpIn(image);
      if (found.warp case final warp?) {
        plan =
            plan0(dewarp: (trace: trace, warp: warp, stretch: found.stretch))
                .plan ??
            plan;
      }
      bend =
          ', kıvrım ${found.before.toStringAsFixed(1)} > '
          '${found.after.toStringAsFixed(1)} px'
          '${found.warp == null ? ' (dokunulmadı)' : ''}, '
          'satır arası ${trace.pitch.round()}, ${watch.elapsedMilliseconds} ms';
    }
    final output = '${args[1]}/$name';
    final tool = await Process.start(args[0], ['render', path, output]);
    tool.stdin.write(jsonEncode(plan.toMap()));
    await tool.stdin.close();
    final answer = (await tool.stdout.transform(utf8.decoder).join()).trim();
    stderr.write(await tool.stderr.transform(utf8.decoder).join());
    if (answer != 'true') {
      print('$name resim var: $answer$bend');
      continue;
    }
    final after = await read(args[0], output);
    print(
      '$name harf ${letters(page)} > ${letters(after)}, '
      'satır ${(page['lines'] as List).length} > ${(after['lines'] as List).length}, '
      '${File(output).lengthSync() ~/ 1000} KB$bend',
    );
  }
}
