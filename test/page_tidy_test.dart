import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/core/files/app_files.dart';
import 'package:bookworm/core/ocr/page_dewarp.dart';
import 'package:bookworm/core/ocr/page_image_compressor.dart';
import 'package:bookworm/core/ocr/page_ocr_queue.dart';
import 'package:bookworm/core/ocr/page_text.dart';
import 'package:bookworm/core/ocr/page_tidy.dart';
import 'package:bookworm/core/ocr/vision_ocr.dart';
import 'package:bookworm/core/providers.dart';
import 'package:bookworm/features/settings/tidy_existing.dart';
import 'package:drift/drift.dart' show DatabaseConnection, Value;
import 'package:drift/native.dart';
import 'package:flutter/painting.dart' show Rect, Size;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

const _w = 1000.0;
const _h = 1600.0;

/// Düz sayfadaki kutular: üst bilgi, numara ve [count] satır.
List<TidyRect> _page({int count = 30, double left = 100, double right = 900}) =>
    [
      const TidyRect(420, 90, 580, 125),
      const TidyRect(860, 90, 895, 125),
      for (var i = 0; i < count; i++)
        TidyRect(
          i % 7 == 0 ? left + 30 : left,
          160 + i * 45,
          i % 7 == 6 ? right - 300 : right,
          200 + i * 45,
        ),
    ];

/// Kutuyu fotoğraftaki dörtgene çevirir; [tilt]: y'ye göre eğim.
TidyLine _line(TidyRect r, [double Function(double y)? tilt]) {
  Pt at(double x, double y) => Pt(x, y + (tilt?.call(y) ?? 0) * (x - _w / 2));
  return TidyLine([
    at(r.left, r.top),
    at(r.right, r.top),
    at(r.right, r.bottom),
    at(r.left, r.bottom),
  ]);
}

TidyResult _plan(List<TidyLine> lines, [BookCanvas? canvas]) =>
    planTidy(lines, width: _w, height: _h, canvas: canvas);

void main() {
  group('keepColumnLines', () {
    test('yandaki, küçücük ve çok uzak kutular atılır, numara kalır', () {
      final page = _page(left: 0, right: 800);
      const finger = TidyRect(-200, 700, -60, 740);
      const neighbour = TidyRect(950, 500, 1100, 540);
      const speck = TidyRect(300, 640, 310, 650);
      const far = TidyRect(300, 2600, 500, 2640);
      final kept = keepColumnLines([
        ...page,
        finger,
        neighbour,
        speck,
        far,
      ], columnWidth: 900);
      expect(kept, unorderedEquals(page));
    });

    test('kısa satırlı sayfada sağdaki numaralar kitabın enine göre kalır', () {
      final titles = [
        for (var i = 0; i < 9; i++) TidyRect(0, i * 60, 300, i * 60 + 40),
      ];
      const number = TidyRect(600, 0, 640, 40);
      expect(
        keepColumnLines([...titles, number], columnWidth: 300),
        isNot(contains(number)),
      );
      expect(
        keepColumnLines([...titles, number], columnWidth: 300, pageWidth: 800),
        contains(number),
      );
    });
  });

  test('paperStrips satırların arasında kalır', () {
    final strips = paperStrips(const [
      TidyRect(0, 100, 500, 140),
      TidyRect(0, 160, 400, 200),
    ]);
    final s = strips.single;
    expect(s.top, greaterThan(140));
    expect(s.bottom, lessThan(160));
    expect(s.right, 400);
  });

  test('okunmamış üst bilginin yeri kırpılmaz', () {
    final all = _page();
    expect(startsWithHeader(all, 800), isTrue);
    expect(startsWithHeader(all.sublist(1), 800), isTrue);
    expect(startsWithHeader(all.sublist(2), 800), isFalse);
    // Kısa satırla başlayan sayfa: üst bilgi değil.
    expect(startsWithHeader(all.sublist(8), 800), isFalse);
    final plan = _plan([for (final r in all.skip(2)) _line(r)]).plan!;
    // Üst bilgi 90'da başlıyor.
    expect(plan.source[0].y, lessThan(90));
    expect(plan.source[1].y, lessThan(90));
  });

  group('planTidy', () {
    test('az satırda atlar, tuval yokken yarım sayfada bekler', () {
      expect(_plan([]).outcome, TidyOutcome.skip);
      expect(
        _plan([for (final r in _page(count: 2).skip(2)) _line(r)]).outcome,
        TidyOutcome.skip,
      );
      expect(
        _plan([for (final r in _page(count: 10)) _line(r)]).outcome,
        TidyOutcome.waiting,
      );
    });

    test('eğik ve kıvrık sayfa düzelir, bütün yazı çerçevede kalır', () {
      // Üstte -6°, altta +5° eğim.
      double tilt(double y) => -0.105 + 0.19 * y / _h;
      final lines = [for (final r in _page()) _line(r, tilt)];
      final plan = _plan(lines).plan!;
      expect(plan.kept, hasLength(lines.length));
      final canvas = plan.canvas;
      expect(max(canvas.width, canvas.height), BookCanvas.longSide);
      // Yazının bütün köşeleri kesilen dörtgenin içinde.
      for (final l in lines) {
        for (final c in l.quad) {
          for (var i = 0; i < 4; i++) {
            final a = plan.source[i];
            final b = plan.source[(i + 1) % 4];
            final side = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x);
            expect(side, greaterThan(0), reason: '$c kenar $i');
          }
        }
      }
      // Kesilen dörtgen sayfanın eğimine uyar.
      double slope(Pt a, Pt b) => (b.y - a.y) / (b.x - a.x);
      expect(slope(plan.source[0], plan.source[1]), closeTo(tilt(90), 0.03));
      expect(slope(plan.source[3], plan.source[2]), closeTo(tilt(1500), 0.03));
    });

    test('bölüm başında okunamayan numara için üstte yer kalır', () {
      final canvas = _plan([for (final r in _page()) _line(r)]).plan!.canvas;
      final plan = _plan([
        _line(const TidyRect(400, 350, 600, 400)),
        for (var i = 0; i < 21; i++)
          _line(TidyRect(100, 620 + i * 45, 900, 660 + i * 45)),
      ], canvas).plan!;
      // Başlığın iki satır üstündeki numara (y ≈ 260) çerçevede.
      expect(plan.source[0].y, lessThan(250));
    });

    test('aynı kitabın sayfaları aynı tuvale, aynı sütun enine gelir', () {
      final canvas = _plan([for (final r in _page()) _line(r)]).plan!.canvas;
      // Uzaktan çekilmiş (küçük) sayfa.
      final small = [
        for (final r in _page())
          _line(
            TidyRect(
              200 + r.left * 0.6,
              40 + r.top * 0.6,
              200 + r.right * 0.6,
              40 + r.bottom * 0.6,
            ),
          ),
      ];
      final plan = _plan(small, canvas).plan!;
      expect(plan.canvas, same(canvas));
      final full = _plan([for (final r in _page()) _line(r)], canvas).plan!;
      expect(plan.target.left, closeTo(full.target.left, 4));
      expect(plan.target.right, closeTo(full.target.right, 4));
      expect(plan.target.top, closeTo(full.target.top, 4));
    });
  });

  group('placeOnCanvas', () {
    const canvas = BookCanvas(aspect: 1.6, lineHeight: 0.045);
    const margin = 1250 * BookCanvas.margin;

    test('kısa sayfa üste yaslanır, bölüm başı boşluğunu korur', () {
      const text = TidyRect(0, 100, 800, 500);
      final top = placeOnCanvas(
        text: text,
        lineHeight: 36,
        fullColumn: true,
        topGap: 100,
        canvas: canvas,
      );
      expect(top.dy + text.top * top.scale, closeTo(margin, 0.5));
      final chapter = placeOnCanvas(
        text: text,
        lineHeight: 36,
        fullColumn: true,
        topGap: 300,
        canvas: canvas,
      );
      expect(
        chapter.dy + text.top * chapter.scale,
        closeTo(300 * chapter.scale, 0.5),
      );
    });

    test('uzun blok tuvale sığacak kadar küçülür', () {
      const text = TidyRect(0, 0, 800, 2000);
      final place = placeOnCanvas(
        text: text,
        lineHeight: 36,
        fullColumn: true,
        topGap: 0,
        canvas: canvas,
      );
      expect(place.dy, greaterThanOrEqualTo(0));
      expect(
        place.dy + text.bottom * place.scale,
        lessThanOrEqualTo(canvas.height),
      );
    });
  });

  group('kıvrık satırlar', () {
    // Sağ kenara doğru sertleşen, aşağı indikçe azalan kıvrım.
    double bend(double x, double y) {
      final t = ((x - 100) / 800).clamp(0.0, 1.0);
      return 42 * pow(t, 4) * (1 - y / _h);
    }

    /// Kıvrık sayfanın [trace] ile düzlenmiş gri kopyası: kutular kelimelere
    /// bölünüp x yüksekliğinde koyu şeritler olarak çizilir.
    GrayPage draw(TidyTrace trace, double Function(double, double) bend) {
      final pixels = Uint8List(trace.width * trace.height);
      for (var j = 0; j < trace.height; j++) {
        for (var i = 0; i < trace.width; i++) {
          final Point(:x, :y) = trace.toPhoto(Pt(i + 0.5, j + 0.5));
          final ink = _page().any((r) {
            final top = r.top + bend(x, r.top);
            return x > r.left &&
                x < r.right &&
                x % 61 > 12 &&
                x % 9 > 3 &&
                y > top + 12 &&
                y < top + 30;
          });
          // Sağa doğru gölge.
          pixels[j * trace.width + i] = ((ink ? 60 : 220) * (1 - x / 3000))
              .round();
        }
      }
      return GrayPage(pixels, trace.width, trace.height);
    }

    /// Vision gibi: kıvrık satırın iki ucundan geçen düz dörtgen.
    List<TidyLine> lines(double Function(double, double) bend) => [
      for (final r in _page())
        TidyLine([
          Pt(r.left, r.top + bend(r.left, r.top)),
          Pt(r.right, r.top + bend(r.right, r.top)),
          Pt(r.right, r.bottom + bend(r.right, r.top)),
          Pt(r.left, r.bottom + bend(r.left, r.top)),
        ]),
    ];

    test('düz sayfaya dokunulmaz', () {
      double none(double x, double y) => 0;
      final trace = _plan(lines(none)).plan!.trace;
      expect(trace.findWarpIn(draw(trace, none)).warp, isNull);
    });

    test('boş görüntüde kıvrım aranmaz', () {
      final trace = _plan(lines(bend)).plan!.trace;
      final blank = GrayPage(
        Uint8List(trace.width * trace.height)
          ..fillRange(0, trace.width * trace.height, 220),
        trace.width,
        trace.height,
      );
      expect(trace.findWarpIn(blank).warp, isNull);
    });

    test('kıvrık satırlar yatay olur, kutular yeni yerine taşınır', () {
      final read = lines(bend);
      final first = _plan(read).plan!;
      final found = first.trace.findWarpIn(draw(first.trace, bend));
      expect(found.warp, isNotNull);
      expect(found.after, lessThan(found.before / 3));
      final plan = planTidy(
        read,
        width: _w,
        height: _h,
        dewarp: (trace: first.trace, warp: found.warp!, stretch: null),
      ).plan!;
      expect(plan.kept, hasLength(read.length));
      // Satır boyunca küçük kutular aynı yüksekliğe gelir.
      for (final r in _page().skip(2).where((r) => r.right > 800)) {
        final row = plan.mapBoxes([
          for (var x = r.left; x < r.right - 40; x += 40)
            TidyRect(
              x,
              r.top + bend(x + 20, r.top),
              x + 40,
              r.bottom + bend(x + 20, r.top),
            ),
        ], const []);
        final ys = [for (final b in row) (b.top + b.bottom) / 2]..sort();
        expect(ys.last - ys.first, lessThan(6), reason: 'satır ${r.top}');
        expect(ys.first, greaterThan(plan.target.top));
        expect(ys.last, lessThan(plan.target.bottom));
      }
      final map = plan.toMap();
      final warp = map['warp']! as Map;
      expect(
        warp['offsets'],
        hasLength((warp['columns'] as int) * (warp['rows'] as int) * 2),
      );
      expect(first.toMap().containsKey('warp'), isFalse);
    });

    group('cilde yakın daralan harfler', () {
      // Kâğıttaki x'in fotoğraftaki yeri: 600'den sonra harfler daralır,
      // sağ kenarda yarı enine iner.
      double seen(double x) =>
          x < 600 ? x : x - 0.5 * pow(x - 600, 3) / (3 * 300 * 300);
      double paper(double x) {
        var from = 0.0;
        var to = 1200.0;
        for (var i = 0; i < 30; i++) {
          final m = (from + to) / 2;
          if (seen(m) < x) {
            from = m;
          } else {
            to = m;
          }
        }
        return from;
      }

      // Kâğıtta satır başına 12 kelime, kelimede 11 piksellik 5 harf.
      const words = 12;
      const step = 800 / words;
      final rows = [for (var i = 0; i < 28; i++) 120.0 + i * 48];

      List<TidyLine> read() => [
        for (final y in rows)
          TidyLine([
            Pt(100, y),
            Pt(seen(900), y + bend(seen(900), y)),
            Pt(seen(900), y + 40 + bend(seen(900), y)),
            Pt(100, y + 40),
          ], text: List.filled(words, 'nnnnn').join(' ')),
      ];

      GrayPage photo(TidyTrace trace, {required bool gutter}) {
        final pixels = Uint8List(trace.width * trace.height);
        for (var j = 0; j < trace.height; j++) {
          for (var i = 0; i < trace.width; i++) {
            final Point(:x, :y) = trace.toPhoto(Pt(i + 0.5, j + 0.5));
            final flat = paper(x) - 100;
            final inWord = flat % step;
            final ink =
                flat >= 0 &&
                flat < 800 &&
                inWord < 55 &&
                inWord % 11 < 8 &&
                rows.any((r) {
                  final top = r + bend(x, r);
                  return y > top + 12 && y < top + 30;
                });
            // Yazının hemen yanında cildin koyu çizgisi.
            final edge = gutter && x > 858 && x < 862;
            pixels[j * trace.width + i] = ink || edge ? 60 : 220;
          }
        }
        return GrayPage(pixels, trace.width, trace.height);
      }

      List<double> widths(TidyPlan plan) => [
        for (final r in plan.mapBoxes([
          for (var i = 0; i < words; i++)
            TidyRect(
              seen(100 + i * step),
              rows[12] + bend(seen(125 + i * step), rows[12]),
              seen(155 + i * step),
              rows[12] + 40 + bend(seen(125 + i * step), rows[12]),
            ),
        ], const []))
          r.width,
      ]..sort();

      TidyPlan plan(TidyTrace trace, DewarpResult found, {bool open = true}) =>
          planTidy(
            read(),
            width: _w,
            height: _h,
            dewarp: (
              trace: trace,
              warp: found.warp!,
              stretch: open ? found.stretch : null,
            ),
          ).plan!;

      for (final gutter in [false, true]) {
        test('eşit ene gelir${gutter ? ', cilt çizgisi yanıltmaz' : ''}', () {
          final trace = _plan(read()).plan!.trace;
          final found = trace.findWarpIn(photo(trace, gutter: gutter));
          expect(found.stretch, isNotNull);
          final closed = widths(plan(trace, found, open: false));
          expect(closed.first / closed.last, lessThan(0.65));
          final open = widths(plan(trace, found));
          expect(open.first / open.last, greaterThan(0.9));
        });
      }

      test('metin yoksa harf eni ölçülmez, satırlar yine düzleşir', () {
        final silent = [for (final l in read()) TidyLine(l.quad)];
        final trace = _plan(silent).plan!.trace;
        final found = trace.findWarpIn(photo(trace, gutter: false));
        expect(found.warp, isNotNull);
        expect(found.stretch, isNull);
      });

      test('açılan yer geri kapanınca aynı noktaya döner', () {
        final trace = _plan(read()).plan!.trace;
        final stretch = trace.findWarpIn(photo(trace, gutter: false)).stretch!;
        for (var x = 0.0; x < trace.width; x += 37) {
          for (var y = 0.0; y < trace.height; y += 211) {
            expect(stretch.close(stretch.open(x, y), y), closeTo(x, 1e-6));
          }
        }
      });
    });
  });

  test('üst bilgili sayfa masa payı bırakmadan üste yaslanır', () {
    // Sayfanın üstünde masa görünüyor; bölüm başı sanılmamalı.
    final boxes = [
      for (final r in _page(count: 14))
        TidyRect(r.left, r.top + 250, r.right, r.bottom + 250),
    ];
    const canvas = BookCanvas(aspect: 1.5, lineHeight: 0.04);
    double top(List<TidyRect> boxes) => _plan([
      for (final b in boxes) _line(b),
    ], canvas).plan!.mapBoxes([boxes.first], const []).single.top;
    expect(top(boxes), lessThan(canvas.height * 0.06));
    // Üst bilgi yerine uzakta bölüm adı varsa boşluk korunur.
    final chapter = [const TidyRect(420, 250, 580, 285), ...boxes.skip(2)];
    expect(top(chapter), greaterThan(canvas.height * 0.1));
  });

  test('üst bilgi ve numara düzenlenmiş sayfada da ayrılır', () {
    // Üstte numaralı sayfa ve altta numaralı sayfa; ikisi de en dıştaki
    // satırda, tuvalin ilk ve son %10'unda olmalı.
    for (final bottom in [false, true]) {
      final boxes = [
        if (!bottom) ..._page().take(2),
        ..._page().skip(2),
        if (bottom) const TidyRect(480, 1520, 520, 1555),
      ];
      final texts = [
        if (!bottom) ...['ISAAC ASIMOV', '42'],
        for (var i = 0; i < 30; i++) 'line number words',
        if (bottom) '42',
      ];
      final plan = _plan([for (final b in boxes) _line(b)]).plan!;
      // Eğik olmayan sayfada kaynak → tuval doğrusaldır.
      final s = plan.source;
      final t = plan.target;
      final kx = t.width / (s[1].x - s[0].x);
      final ky = t.height / (s[3].y - s[0].y);
      double x(double v) => (t.left + (v - s[0].x) * kx) / plan.canvas.width;
      double y(double v) => (t.top + (v - s[0].y) * ky) / plan.canvas.height;
      final page = analyzePage(
        [
          for (final (i, b) in boxes.indexed)
            OcrLine(
              texts[i],
              Rect.fromLTRB(x(b.left), y(b.top), x(b.right), y(b.bottom)),
            ),
        ],
        runningHeaders: ['Isaac Asimov'],
      );
      expect(page.printedPageNo, 42, reason: 'altta: $bottom');
      expect(page.text, isNot(contains('ASIMOV')));
    }
  });

  group('OCR sırası', () {
    late Directory root;
    late AppFiles files;
    late AppDatabase db;
    late int bookId;

    /// Fotoğraf içeriği satır sayısıdır; düzenlenmiş dosya "tidy:" ile başlar.
    Future<VisionOcrResult> recognize(
      String path, {
      List<String> languages = const [],
    }) async {
      final content = File(path).readAsStringSync();
      final count = int.parse(content.split(':').last);
      return VisionOcrResult(
        [
          for (final b in _page(count: count))
            VisionLine(
              'some words here',
              1,
              Rect.fromLTRB(
                b.left / _w,
                b.top / _h,
                b.right / _w,
                b.bottom / _h,
              ),
            ),
        ],
        0,
        const Size(_w, _h),
      );
    }

    Future<bool> render(String path, String output, TidyPlan plan) async {
      File(output).writeAsStringSync(
        'tidy:${File(path).readAsStringSync().split(':').last}',
      );
      return true;
    }

    PageOcrQueue queue({RenderTidy? tidy, GrayTidy? gray}) => PageOcrQueue(
      db,
      files,
      PageImageCompressor(files, compress: (_, _) async => false),
      recognize: recognize,
      render: tidy ?? render,
      gray: gray ?? (_, _) async => GrayPage(Uint8List(0), 0, 0),
    );

    Future<int> add(int lines) async {
      final temp = File(p.join(root.path, 't.jpg'))
        ..writeAsStringSync('$lines');
      return db.addPage(
        bookId,
        await files.savePageImage(temp.path, bookId: bookId),
      );
    }

    Future<String> photo(int id) async =>
        File(files.resolve((await db.getPage(id))!.imagePath!))
            .readAsStringSync();

    setUp(() async {
      root = Directory.systemTemp.createTempSync('tidy_test');
      files = AppFiles.at(p.join(root.path, 'docs'));
      db = AppDatabase(DatabaseConnection(NativeDatabase.memory()));
      bookId = await db.addBook(BooksCompanion.insert(title: 'I, Robot'));
    });
    tearDown(() async {
      await db.close();
      root.deleteSync(recursive: true);
    });

    test('bekleyen sayfa tuval belli olunca düzenlenir', () async {
      final toc = await add(8);
      await queue().kick();
      expect((await db.getPage(toc))!.tidy, TidyState.waiting);
      expect((await db.getPage(toc))!.ocrStatus, OcrStatus.done);
      expect(await photo(toc), '8');

      final full = await add(30);
      await queue().kick();
      expect((await db.getBook(bookId))!.canvasAspect, isNotNull);
      for (final (id, lines) in [(toc, 8), (full, 30)]) {
        final page = (await db.getPage(id))!;
        expect(page.tidy, TidyState.done);
        expect(page.ocrStatus, OcrStatus.done);
        expect(await photo(id), 'tidy:$lines');
        // Kırpılmamış fotoğraf saklanır, eskisi ortada kalmaz.
        final original = AppFiles.originalOf(page.imagePath!)!;
        expect(File(files.resolve(original)).readAsStringSync(), '$lines');
      }
      final folder = Directory(files.resolve('books/$bookId/pages'));
      expect(folder.listSync(), hasLength(2));

      // Yeniden okuma düzenlenmiş fotoğrafı okur, bir daha kırpmaz.
      await queue(tidy: (_, _, _) => fail('yeniden kırptı')).retry(full);
      expect((await db.getPage(full))!.ocrStatus, OcrStatus.done);

      // Eski yolla silinse de üç dosya birden gider.
      final page = (await db.getPage(full))!;
      final original = p.basename(AppFiles.originalOf(page.imagePath!)!);
      await files.deleteIfExists('books/$bookId/pages/$original');
      expect(File(files.resolve(page.imagePath!)).existsSync(), isFalse);
      expect(folder.listSync(), hasLength(1));
    });

    test(
      'yazı kaybolursa ya da hata çıkarsa sayfa olduğu gibi kalır',
      () async {
        final lost = await add(30);
        await queue(
          tidy: (_, output, _) async {
            File(output).writeAsStringSync('tidy:20');
            return true;
          },
        ).kick();
        final broken = await add(30);
        await queue(tidy: (_, _, _) async => throw Exception('hata')).kick();
        for (final id in [lost, broken]) {
          final page = (await db.getPage(id))!;
          expect(page.tidy, TidyState.skipped);
          expect(page.ocrStatus, OcrStatus.done);
          expect(jsonDecode(page.ocrLines!), hasLength(32));
          expect(await photo(id), '30');
        }
        expect((await db.getBook(bookId))!.canvasAspect, isNull);
      },
    );

    test('ayar kapalıyken ve eski sayfalarda düzenlenmez', () async {
      await db.writeSetting('tidy_pages', 'false');
      final id = await add(30);
      await queue(tidy: (_, _, _) => fail('kırptı')).kick();
      expect((await db.getPage(id))!.tidy, isNull);
      await db.writeSetting('tidy_pages', 'true');
      await queue(tidy: (_, _, _) => fail('kırptı')).retry(id);
      expect(await photo(id), '30');
    });

    group('var olan sayfalar', () {
      /// Özellikten önce taranmış gibi: okunmuş, düzenlenmemiş sayfa.
      Future<int> old(int lines) async {
        await db.writeSetting('tidy_pages', 'false');
        final id = await add(lines);
        await queue().kick();
        await db.writeSetting('tidy_pages', 'true');
        return id;
      }

      List<OcrLine> lines(BookPage p) => decodeOcrLines(p.ocrLines!);

      test('metin ve düzeltme kalır, satırlar taşınır, geri alınır', () async {
        final id = await old(30);
        await db.updatePage(
          id,
          const PagesCompanion(
            editedText: Value('düzeltilmiş'),
            printedPageNo: Value(7),
            pageNoManual: Value(true),
          ),
        );
        final before = (await db.getPage(id))!;
        expect(await queue().tidyExisting(id), TidyState.done);
        final after = (await db.getPage(id))!;
        expect(await photo(id), 'tidy:30');
        expect(after.ocrText, before.ocrText);
        expect(after.editedText, 'düzeltilmiş');
        expect(after.printedPageNo, 7);
        expect(after.untidiedLines, before.ocrLines);
        // Yazı sütunu tuvalin kenar payına oturur; üst bilgi sayfada kalır.
        final moved = lines(after);
        expect(
          moved.map((l) => l.box.left).reduce(min),
          closeTo(BookCanvas.margin, 0.01),
        );
        expect(
          moved.map((l) => l.box.right).reduce(max),
          closeTo(1 - BookCanvas.margin, 0.01),
        );
        expect(moved.first.box.top, greaterThan(0));
        // İkinci kez bir şey yapmaz.
        final again = queue(tidy: (_, _, _) => fail('yeniden kırptı'));
        expect(await again.tidyExisting(id), isNull);

        expect(await queue().untidy(id), isTrue);
        final back = (await db.getPage(id))!;
        expect(back.tidy, TidyState.reverted);
        expect(back.imagePath, before.imagePath);
        expect(back.ocrLines, before.ocrLines);
        expect(back.untidiedLines, isNull);
        expect(back.ocrStatus, OcrStatus.done);
        expect(back.editedText, 'düzeltilmiş');
        expect(await photo(id), '30');
        // Fotoğraf tek kopya kalır.
        final folder = Directory(files.resolve('books/$bookId'));
        expect(
          folder.listSync(recursive: true).whereType<File>(),
          hasLength(1),
        );
        // İstenirse yeniden düzenlenir.
        expect(await queue().tidyExisting(id), TidyState.done);
      });

      test(
        'her düzenlemede dosya adı değişir, önbellekte eskisi kalmaz',
        () async {
          final id = await old(30);
          await queue().tidyExisting(id);
          final first = (await db.getPage(id))!.imagePath!;
          expect(await queue().untidy(id, state: null), isTrue);
          await queue().tidyExisting(id);
          final second = (await db.getPage(id))!.imagePath!;
          expect(second, isNot(first));
          expect(AppFiles.originalOf(second), AppFiles.originalOf(first));
          expect(AppFiles.isOutdatedTidy(second), isFalse);
        },
      );

      test('eski sürümle düzenlenmiş sayfa orijinalinden yenilenir', () async {
        final id = await old(30);
        final before = (await db.getPage(id))!;
        await queue().tidyExisting(id);
        // İlk sürümün adı.
        final page = (await db.getPage(id))!;
        final name = before.imagePath!.replaceFirst('.jpg', '_t.jpg');
        File(files.resolve(page.imagePath!)).renameSync(files.resolve(name));
        File(files.resolve(name)).writeAsStringSync('eski:30');
        await db.updatePage(id, PagesCompanion(imagePath: Value(name)));
        expect(TidyExisting.isCandidate((await db.getPage(id))!), isTrue);

        // Olmazsa eski düzenli hâli kalır.
        final left = await db.getPage(id);
        expect(
          await queue(tidy: (_, _, _) async => false).tidyExisting(id),
          TidyState.skipped,
        );
        expect(await db.getPage(id), left);

        expect(await queue().tidyExisting(id), TidyState.done);
        final after = (await db.getPage(id))!;
        expect(await photo(id), 'tidy:30');
        expect(TidyExisting.isCandidate(after), isFalse);
        // Satırlar eski düzenli hâlden değil, çekildiği fotoğraftan taşınır.
        expect(after.ocrLines, page.ocrLines);
        expect(after.untidiedLines, before.ocrLines);
        expect(after.ocrText, before.ocrText);
        expect(File(files.resolve(name)).existsSync(), isFalse);
        expect(await queue().untidy(id), isTrue);
        expect(await photo(id), '30');

        // Orijinali silinmişse dokunulmaz.
        await queue().tidyExisting(id);
        final kept = (await db.getPage(id))!;
        File(files.resolve(kept.imagePath!)).renameSync(files.resolve(name));
        await db.updatePage(id, PagesCompanion(imagePath: Value(name)));
        await files.deleteOriginals();
        expect(await queue().tidyExisting(id), isNull);
        expect(await photo(id), 'tidy:30');
      });

      test('tuval yokken sayfaya dokunulmaz, metin yeniden okunmaz', () async {
        final toc = await old(8);
        final before = await db.getPage(toc);
        expect(await queue().tidyExisting(toc), TidyState.waiting);
        expect(await db.getPage(toc), before);
        expect(await queue().tidyExisting(await old(30)), TidyState.done);
        expect((await db.getPage(toc))!.ocrStatus, OcrStatus.done);
        expect(await queue().tidyExisting(toc), TidyState.done);
      });

      test('hata çıkan sayfa sonra denenir, resimli sayfa atlanır', () async {
        final id = await old(30);
        final before = await db.getPage(id);
        await expectLater(
          queue(tidy: (_, _, _) async => throw Exception('hata'))
              .tidyExisting(id),
          throwsException,
        );
        expect(await db.getPage(id), before);
        expect(
          await queue(tidy: (_, _, _) async => false).tidyExisting(id),
          TidyState.skipped,
        );
        final skipped = (await db.getPage(id))!;
        expect(skipped.ocrLines, before!.ocrLines);
        expect(await photo(id), '30');
      });

      test('bu sırada yeniden çekilen sayfanın üstüne yazılmaz', () async {
        final id = await old(30);
        final temp = File(p.join(root.path, 'yeni.jpg'))
          ..writeAsStringSync('25');
        final retaken = await files.savePageImage(temp.path, bookId: bookId);
        await queue(
          tidy: (path, output, plan) async {
            await db.updatePage(id, PagesCompanion(imagePath: Value(retaken)));
            return render(path, output, plan);
          },
        ).tidyExisting(id);
        final page = (await db.getPage(id))!;
        expect(page.imagePath, retaken);
        expect(page.tidy, isNull);
        expect(await photo(id), '25');
      });

      test('orijinal silindiyse geri alınmaz, sayfa bozulmaz', () async {
        final id = await old(30);
        await queue().tidyExisting(id);
        await files.deleteOriginals();
        final before = await db.getPage(id);
        expect(await queue().untidy(id), isFalse);
        expect(await db.getPage(id), before);
        expect(await photo(id), 'tidy:30');
      });

      test('tararken düzenlenen sayfa da geri alınır', () async {
        final id = await add(30);
        await queue().kick();
        expect((await db.getPage(id))!.untidiedLines, isNotNull);
        expect(await queue().untidy(id), isTrue);
        expect(await photo(id), '30');
        // Satırları saklamayan ilk sürümden kalan sayfa yeniden okunur.
        expect(await queue().tidyExisting(id), TidyState.done);
        await db.updatePage(
          id,
          const PagesCompanion(untidiedLines: Value(null)),
        );
        expect(await queue().untidy(id), isTrue);
        final page = (await db.getPage(id))!;
        expect(page.ocrStatus, OcrStatus.done);
        expect(page.tidy, TidyState.reverted);
        expect(await photo(id), '30');
      });

      test('Ayarlar’daki iş kitabı düzenler ve geri alır', () async {
        final toc = await old(8);
        final empty = await old(0);
        final full = await old(30);
        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            appFilesProvider.overrideWithValue(files),
            ocrQueueProvider.overrideWithValue(queue()),
          ],
        );
        addTearDown(container.dispose);
        final work = container.read(tidyExistingProvider.notifier);
        await work.start([bookId]);
        var result = container.read(tidyExistingProvider)!;
        expect(result.running, isFalse);
        expect((result.done, result.total), (3, 3));
        expect((result.changed, result.left, result.failed), (2, 1, 0));
        expect(await photo(toc), 'tidy:8');
        expect((await db.getPage(empty))!.tidy, TidyState.skipped);

        await work.start([bookId]);
        expect(container.read(tidyExistingProvider)!.total, 0);

        await work.undo(bookId);
        result = container.read(tidyExistingProvider)!;
        expect((result.undo, result.changed), (true, 2));
        for (final (id, lines) in [(toc, '8'), (full, '30')]) {
          expect(await photo(id), lines);
          // Kitap sonra yeniden düzenlenebilir.
          expect((await db.getPage(id))!.tidy, isNull);
        }
      });
    });
  });

  test('şema 17 ve 18: eski sayfalar ve kitaplar olduğu gibi kalır', () async {
    final raw = sqlite3.openInMemory();
    final first = AppDatabase(
      DatabaseConnection(
        NativeDatabase.opened(raw, closeUnderlyingOnClose: false),
      ),
    );
    final book = await first.addBook(BooksCompanion.insert(title: 'Eski'));
    final page = await first.addPage(book, 'books/1/pages/1.jpg');
    await first.updatePage(page, const PagesCompanion(ocrText: Value('metin')));
    await first.close();
    raw
      ..execute('ALTER TABLE books DROP COLUMN canvas_aspect')
      ..execute('ALTER TABLE books DROP COLUMN canvas_line')
      ..execute('ALTER TABLE pages DROP COLUMN tidy')
      ..execute('ALTER TABLE pages DROP COLUMN untidied_lines')
      ..execute('PRAGMA user_version = 16');
    final second = AppDatabase(DatabaseConnection(NativeDatabase.opened(raw)));
    expect((await second.getBook(book))!.canvasAspect, isNull);
    final old = (await second.getPage(page))!;
    expect(old.ocrText, 'metin');
    expect(old.tidy, isNull);
    await second.close();
  });
}
