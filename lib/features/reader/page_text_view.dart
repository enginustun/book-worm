import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/dictionary/lemmatizer.dart';
import '../../l10n/app_localizations.dart';
import '../highlights/highlight_ranges.dart';
import '../highlights/highlights_ui.dart';

/// Seçimden yeni vurgu isteği.
class HighlightRequest {
  const HighlightRequest({
    required this.content,
    required this.start,
    required this.color,
  });

  final String content;
  final int start;
  final int color;
}

/// Sayfanın paragrafları, tek seçilebilir metin olarak.
/// - Vurgular arka plan rengiyle çizilir; dokununca [onTapHighlight].
/// - Kaydedilen kelimelerin (aynı kökten bütün biçimleri) altı çizilir.
/// - Kelimeye dokununca [onTapWord], boşluğa dokununca [onTapBlank].
/// - Metin seçilince menüde renkler, Sözlük ve Kopyala çıkar.
class PageTextView extends StatefulWidget {
  const PageTextView({
    super.key,
    required this.paragraphs,
    required this.style,
    required this.paragraphGap,
    required this.ranges,
    required this.colorOf,
    required this.dark,
    required this.onHighlight,
    required this.onTapHighlight,
    required this.onTapWord,
    required this.onTapBlank,
    this.savedWords = const {},
    this.savedColor,
    this.onSelectionActive,
  });

  final List<String> paragraphs;
  final TextStyle style;
  final double paragraphGap;
  final List<HighlightRange> ranges;

  /// Vurgu kimliğinden renk sırası.
  final int Function(int id) colorOf;
  final bool dark;
  final ValueChanged<HighlightRequest> onHighlight;

  /// Vurgu kimliği ve dokunulan kelime (varsa).
  final void Function(int id, String? word, int offset) onTapHighlight;

  /// Dokunulan kelime ve sayfa metnindeki konumu.
  final void Function(String word, int offset, Offset global) onTapWord;
  final GestureTapUpCallback onTapBlank;

  /// Altı çizilecek kelime biçimleri (küçük harf).
  final Set<String> savedWords;
  final Color? savedColor;
  final ValueChanged<bool>? onSelectionActive;

  @override
  State<PageTextView> createState() => _PageTextViewState();
}

class _PageTextViewState extends State<PageTextView> {
  final _textKey = GlobalKey();
  String _selected = '';

  String get _text => pageString(widget.paragraphs);

  void _request(SelectableRegionState region, int color) {
    final content = _selected.trim();
    region.hideToolbar();
    region.clearSelection();
    if (content.isEmpty) return;
    final start = _text.indexOf(content);
    widget.onHighlight(
      HighlightRequest(
        content: content,
        start: start < 0 ? 0 : start,
        color: color,
      ),
    );
  }

  /// Text, seçim alanında RichText'i MouseRegion içine koyar; asıl
  /// paragrafı aşağıda arar.
  RenderParagraph? _paragraph() {
    RenderParagraph? found;
    void visit(RenderObject o) {
      if (found != null) return;
      if (o is RenderParagraph) {
        found = o;
        return;
      }
      o.visitChildren(visit);
    }

    final root = _textKey.currentContext?.findRenderObject();
    if (root != null) visit(root);
    return found;
  }

  void _onTapUp(TapUpDetails d) {
    if (_selected.isNotEmpty) return; // Dokunuş seçimi kaldırır.
    final paragraph = _paragraph();
    if (paragraph == null) return widget.onTapBlank(d);
    final local = paragraph.globalToLocal(d.globalPosition);
    final offset = paragraph.getPositionForOffset(local).offset;
    final text = _text;
    final hit = wordAt(text, offset) ?? wordAt(text, offset - 1);
    final onGlyph =
        hit != null &&
        paragraph
            .getBoxesForSelection(
              TextSelection(baseOffset: hit.start, extentOffset: hit.end),
            )
            .any((b) => b.toRect().inflate(6).contains(local));
    final word = onGlyph ? hit : null;
    for (final r in widget.ranges) {
      if (word != null && word.start >= r.start && word.end <= r.end) {
        return widget.onTapHighlight(r.id, word.word, word.start);
      }
    }
    if (word == null) return widget.onTapBlank(d);
    widget.onTapWord(word.word, word.start, d.globalPosition);
  }

  void _lookUp(SelectableRegionState region) {
    final text = _text;
    final selected = _selected.trim();
    region.hideToolbar();
    region.clearSelection();
    final match = wordPattern.firstMatch(selected);
    if (match == null) return;
    final at = text.indexOf(selected);
    widget.onTapWord(
      match.group(0)!,
      at < 0 ? 0 : at + match.start,
      Offset.zero,
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = _text;
    final gapStyle = TextStyle(fontSize: widget.paragraphGap, height: 1);

    // Kaydedilen kelimelerin yerleri.
    final saved = <(int, int)>[];
    if (widget.savedWords.isNotEmpty) {
      for (final m in wordPattern.allMatches(text)) {
        if (widget.savedWords.contains(m.group(0)!.toLowerCase())) {
          saved.add((m.start, m.end));
        }
      }
    }
    final ranges = [
      for (final r in widget.ranges)
        if (r.start >= 0 && r.end <= text.length && r.start < r.end) r,
    ];

    // Bütün sınırlarda böl; her parçanın biçimi kendisini kapsayan vurgu ve
    // kayıtlı kelimeye göre.
    final points = <int>{0, text.length};
    for (final r in ranges) {
      points
        ..add(r.start)
        ..add(r.end);
    }
    for (final (a, b) in saved) {
      points
        ..add(a)
        ..add(b);
    }
    final sorted = points.toList()..sort();
    final underline =
        widget.savedColor ?? Theme.of(context).colorScheme.primary;
    final spans = <InlineSpan>[];
    for (var k = 0; k + 1 < sorted.length; k++) {
      final a = sorted[k], b = sorted[k + 1];
      if (a >= b) continue;
      HighlightRange? hl;
      for (final r in ranges) {
        if (r.start <= a && b <= r.end) {
          hl = r;
          break;
        }
      }
      final isSaved = saved.any((s) => s.$1 <= a && b <= s.$2);
      final style = TextStyle(
        backgroundColor: hl == null
            ? null
            : highlightBackground(widget.colorOf(hl.id), dark: widget.dark),
        decoration: isSaved ? TextDecoration.underline : null,
        decorationColor: isSaved ? underline : null,
        decorationThickness: isSaved ? 2 : null,
        decorationStyle: isSaved ? TextDecorationStyle.dotted : null,
      );
      final pieces = text.substring(a, b).split(paragraphSeparator);
      for (var p = 0; p < pieces.length; p++) {
        if (p > 0) {
          // Ayraç: ilk satır sonu normal, ikincisi küçük punto (paragraf arası).
          spans
            ..add(const TextSpan(text: '\n'))
            ..add(TextSpan(text: '\n', style: gapStyle));
        }
        if (pieces[p].isNotEmpty) {
          spans.add(TextSpan(text: pieces[p], style: style));
        }
      }
    }

    return SelectionArea(
      onSelectionChanged: (content) {
        _selected = content?.plainText ?? '';
        widget.onSelectionActive?.call(_selected.isNotEmpty);
      },
      contextMenuBuilder: (context, region) {
        final l10n = AppLocalizations.of(context);
        final anchors = region.contextMenuAnchors;
        final theme = Theme.of(context);
        // Platform menüsü yerine kendi küçük menümüz: renkler ve
        // Kopyala. Seçimin üstünde, yer yoksa altında durur.
        return CustomSingleChildLayout(
          delegate: TextSelectionToolbarLayoutDelegate(
            anchorAbove: anchors.primaryAnchor - const Offset(0, 8),
            anchorBelow:
                (anchors.secondaryAnchor ?? anchors.primaryAnchor) +
                const Offset(0, 24),
          ),
          child: Material(
            elevation: 6,
            color: theme.colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < highlightColors.length; i++)
                    ColorDot(
                      key: ValueKey('hl_color_$i'),
                      color: highlightColors[i],
                      size: 22,
                      onTap: () => _request(region, i),
                    ),
                  TextButton(
                    onPressed: () => _lookUp(region),
                    child: Text(l10n.lookUp),
                  ),
                  TextButton(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: _selected));
                      region.hideToolbar();
                      region.clearSelection();
                    },
                    child: Text(l10n.copy),
                  ),
                ],
              ),
            ),
          ),
        );
      },
      child: GestureDetector(
        onTapUp: _onTapUp,
        child: Text.rich(
          key: _textKey,
          TextSpan(style: widget.style, children: spans),
        ),
      ),
    );
  }
}
