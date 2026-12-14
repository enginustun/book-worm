import 'dart:io';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Belgeler klasöründeki bir fotoğrafı ekrandaki boyuna göre küçülterek
/// açar. Kapak ve sırt fotoğrafları uzun kenarda 2000 px'tir; tam boy
/// açılınca her biri ~10 MB bellek tutar, kitaplıkta görüntü önbelleği
/// taşar ve kaydırırken takılma olur.
class SizedFileImage extends StatelessWidget {
  const SizedFileImage(this.file, {super.key, this.fit, this.errorBuilder});

  final File file;
  final BoxFit? fit;
  final ImageErrorWidgetBuilder? errorBuilder;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final side = decodeSide(
        constraints.biggest,
        MediaQuery.devicePixelRatioOf(context),
      );
      final ImageProvider provider = FileImage(file);
      return Image(
        image: side == null
            ? provider
            : ResizeImage(
                provider,
                width: side,
                height: side,
                policy: ResizeImagePolicy.fit,
              ),
        fit: fit,
        // Boy değişince (kitap büyürken) yenisi açılana dek eskisi kalsın.
        gaplessPlayback: true,
        errorBuilder: errorBuilder,
      );
    },
  );
}

/// Görüntünün sığdırılacağı karenin kenarı (piksel); boyut belli değilse
/// null (tam boy). Kapak dikey olduğundan ([minAspect] en/boy) geniş bir
/// kutuyu da doldurabilmesi için en hesaba katılır. 128 px'lik basamaklar
/// küçük boy değişimlerinde aynı önbellek kaydının kullanılmasını sağlar.
int? decodeSide(Size box, double pixelRatio, {double minAspect = 0.6}) {
  final width = box.width.isFinite ? box.width : 0.0;
  final height = box.height.isFinite ? box.height : 0.0;
  final longest = math.max(height, width / minAspect);
  if (longest <= 0) return null;
  return (longest * pixelRatio / 128).ceil() * 128;
}
