import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/db/database.dart';
import '../core/providers.dart';
import 'sized_file_image.dart';

/// Kapağın baskın rengi (küçük kopyanın ortalaması); kapak yoksa null.
/// Sırt fotoğrafı olmayan kitapların sırtı bu renkle üretilir.
final coverColorProvider = FutureProvider.family<Color?, String?>((
  ref,
  path,
) async {
  if (path == null) return null;
  final file = File(ref.read(appFilesProvider).resolve(path));
  if (!await file.exists()) return null;
  final codec = await ui.instantiateImageCodec(
    await file.readAsBytes(),
    targetWidth: 24,
  );
  final image = (await codec.getNextFrame()).image;
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  codec.dispose();
  if (data == null) return null;
  return averageColor(data.buffer.asUint8List());
});

/// Sırt eninin kitap boyuna oranı: sayfa sayısından tahmini kalınlık
/// (yaklaşık 0,06 mm/sayfa + kapak) ve 200 mm boy.
double spineWidthRatio(int? pages) =>
    (((pages ?? 250) * 0.06 + 2) / 200).clamp(0.06, 0.25).toDouble();

/// Kapağı olmayan kitaplar için kitap ciltlerini andıran renkler.
const _bookColors = [
  Color(0xFF7B2D26), // bordo
  Color(0xFF1F4E5F), // petrol
  Color(0xFF2E5E3A), // orman yeşili
  Color(0xFF283D6B), // lacivert
  Color(0xFFB08D3C), // hardal
  Color(0xFF5B3A6B), // mor
  Color(0xFFC9B79C), // keten
  Color(0xFF3A3A3A), // antrasit
];

Color fallbackBookColor(int id) => _bookColors[id % _bookColors.length];

/// RGBA baytlarının ortalama rengi.
Color averageColor(List<int> rgba) {
  var r = 0, g = 0, b = 0, n = 0;
  for (var i = 0; i + 3 < rgba.length; i += 4) {
    if (rgba[i + 3] < 128) continue;
    r += rgba[i];
    g += rgba[i + 1];
    b += rgba[i + 2];
    n++;
  }
  if (n == 0) return const Color(0xFF795548);
  return Color.fromARGB(255, r ~/ n, g ~/ n, b ~/ n);
}

/// Kitabın sırtı: fotoğrafı varsa o, yoksa kapak renginde, adı ve yazarı
/// yukarıdan aşağı yazılı üretilmiş bir sırt.
class BookSpine extends ConsumerWidget {
  const BookSpine({super.key, required this.book});

  final Book book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final generated = GeneratedSpine(
      title: book.title,
      author: book.author,
      color:
          ref.watch(coverColorProvider(book.coverPath)).value ??
          fallbackBookColor(book.id),
    );
    final path = book.spinePath;
    if (path == null) return generated;
    return SizedFileImage(
      File(ref.read(appFilesProvider).resolve(path)),
      fit: BoxFit.fill,
      errorBuilder: (_, _, _) => generated,
    );
  }
}

class GeneratedSpine extends StatelessWidget {
  const GeneratedSpine({
    super.key,
    required this.title,
    required this.author,
    required this.color,
  });

  final String title;
  final String author;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final light =
        ThemeData.estimateBrightnessForColor(color) == Brightness.dark;
    final ink = light ? Colors.white : Colors.black87;
    return DecoratedBox(
      decoration: BoxDecoration(
        // Sırtın yuvarlak görünmesi için kenarlara doğru koyulaşır.
        gradient: LinearGradient(
          colors: [
            Color.lerp(color, Colors.black, 0.25)!,
            color,
            Color.lerp(color, Colors.white, 0.08)!,
            color,
            Color.lerp(color, Colors.black, 0.3)!,
          ],
          stops: const [0, 0.2, 0.5, 0.8, 1],
        ),
      ),
      child: RotatedBox(
        quarterTurns: 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          child: Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    title.toUpperCase(),
                    maxLines: 1,
                    style: TextStyle(
                      color: ink,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),
              if (author.isNotEmpty) ...[
                const SizedBox(width: 12),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      author,
                      maxLines: 1,
                      style: TextStyle(color: ink.withAlpha(200)),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
