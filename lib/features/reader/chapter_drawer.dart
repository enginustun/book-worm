import 'package:material_ui/material_ui.dart';

import '../../core/ocr/chapters.dart';
import '../../l10n/app_localizations.dart';
import 'reader_theme.dart';

/// Şu anki sayfanın içinde bulunduğu bölüm (yoksa -1).
int currentChapter(List<Chapter> chapters, int pageIndex) {
  var result = -1;
  for (var i = 0; i < chapters.length; i++) {
    final p = chapters[i].pageIndex;
    if (p != null && p <= pageIndex) result = i;
  }
  return result;
}

/// Sağdan açılan bölüm çekmecesi; şu anki bölüm işaretli.
class ChapterDrawer extends StatelessWidget {
  const ChapterDrawer({
    super.key,
    required this.chapters,
    required this.current,
    required this.colors,
    required this.onSelect,
    this.onWords,
  });

  final List<Chapter> chapters;
  final ValueNotifier<int> current;
  final ReaderColors colors;
  final ValueChanged<int> onSelect;

  /// Bölümün yeni kelimeleri (bölüm sırası).
  final ValueChanged<int>? onWords;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Drawer(
      backgroundColor: colors.bar,
      child: SafeArea(
        child: ValueListenableBuilder(
          valueListenable: current,
          builder: (context, page, _) {
            final active = currentChapter(chapters, page);
            return ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Text(
                    l10n.tabContents,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(color: colors.text),
                  ),
                ),
                for (var i = 0; i < chapters.length; i++)
                  ListTile(
                    enabled: chapters[i].pageIndex != null,
                    selected: i == active,
                    selectedTileColor: colors.muted.withAlpha(40),
                    selectedColor: colors.text,
                    textColor: colors.text,
                    leading: i == active
                        ? const Icon(Icons.play_arrow, size: 18)
                        : const SizedBox(width: 18),
                    minLeadingWidth: 18,
                    title: Text(
                      chapters[i].title,
                      style: TextStyle(
                        fontWeight: i == active ? FontWeight.w700 : null,
                      ),
                    ),
                    subtitle: chapters[i].pageIndex == null
                        ? Text(
                            l10n.notScanned,
                            style: TextStyle(color: colors.muted),
                          )
                        : null,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (chapters[i].pageNo != null)
                          Text(
                            '${chapters[i].pageNo}',
                            style: TextStyle(color: colors.muted),
                          ),
                        if (onWords != null && chapters[i].pageIndex != null)
                          IconButton(
                            tooltip: l10n.chapterWords,
                            color: colors.muted,
                            icon: const Icon(Icons.school_outlined),
                            onPressed: () {
                              Navigator.pop(context);
                              onWords!(i);
                            },
                          ),
                      ],
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      onSelect(chapters[i].pageIndex!);
                    },
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Sağ kenarda ince şerit: bölüm başları çentik, okunan yer nokta olarak
/// görünür. Dokununca çekmece açılır.
class ChapterStrip extends StatelessWidget {
  const ChapterStrip({
    super.key,
    required this.chapters,
    required this.pageCount,
    required this.current,
    required this.colors,
    required this.onOpen,
  });

  final List<Chapter> chapters;
  final int pageCount;
  final ValueNotifier<int> current;
  final ReaderColors colors;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return Positioned(
      right: 0,
      top: padding.top + 72,
      bottom: padding.bottom + 72,
      width: 18,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onOpen,
        onHorizontalDragEnd: (d) {
          if ((d.primaryVelocity ?? 0) < 0) onOpen();
        },
        child: ValueListenableBuilder(
          valueListenable: current,
          builder: (context, page, _) => CustomPaint(
            painter: _StripPainter(
              ticks: [
                for (final c in chapters)
                  if (c.pageIndex != null) _fraction(c.pageIndex!),
              ],
              position: _fraction(page),
              color: colors.muted,
            ),
          ),
        ),
      ),
    );
  }

  double _fraction(int index) => pageCount <= 1 ? 0 : index / (pageCount - 1);
}

class _StripPainter extends CustomPainter {
  _StripPainter({
    required this.ticks,
    required this.position,
    required this.color,
  });

  final List<double> ticks;
  final double position;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width - 6;
    final line = Paint()
      ..color = color.withAlpha(90)
      ..strokeWidth = 2;
    canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    final tick = Paint()
      ..color = color.withAlpha(200)
      ..strokeWidth = 2;
    for (final t in ticks) {
      final y = t * size.height;
      canvas.drawLine(Offset(x - 5, y), Offset(x, y), tick);
    }
    canvas.drawCircle(
      Offset(x, position * size.height),
      3.5,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_StripPainter old) =>
      old.position != position || old.ticks.length != ticks.length;
}
