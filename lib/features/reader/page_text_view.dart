import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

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

/// Sayfanın paragrafları, tek seçilebilir metin olarak. Vurgular arka plan
/// rengiyle çizilir, dokununca [onTapHighlight] çağrılır. Metin seçilince
/// menüde renkler ve Kopyala çıkar.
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
  final ValueChanged<int> onTapHighlight;
  final ValueChanged<bool>? onSelectionActive;

  @override
  State<PageTextView> createState() => _PageTextViewState();
}

class _PageTextViewState extends State<PageTextView> {
  final _recognizers = <TapGestureRecognizer>[];
  String _selected = '';

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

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

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();
    final text = _text;
    final spans = <InlineSpan>[];
    final gapStyle = TextStyle(fontSize: widget.paragraphGap, height: 1);

    // Vurgu aralıkları ve paragraf ayraçlarına göre parçalara böl.
    var pos = 0;
    void addPlain(int from, int to) {
      if (from >= to) return;
      final part = text.substring(from, to);
      // Ayraç: ilk satır sonu normal, ikincisi küçük punto (paragraf arası).
      var i = 0;
      while (i < part.length) {
        final sep = part.indexOf(paragraphSeparator, i);
        if (sep < 0) {
          spans.add(TextSpan(text: part.substring(i)));
          break;
        }
        if (sep > i) spans.add(TextSpan(text: part.substring(i, sep)));
        spans
          ..add(const TextSpan(text: '\n'))
          ..add(TextSpan(text: '\n', style: gapStyle));
        i = sep + paragraphSeparator.length;
      }
    }

    for (final r in widget.ranges) {
      if (r.start < pos || r.end > text.length) continue; // Çakışan atlanır.
      addPlain(pos, r.start);
      final recognizer = TapGestureRecognizer()
        ..onTap = () => widget.onTapHighlight(r.id);
      _recognizers.add(recognizer);
      final background = highlightBackground(
        widget.colorOf(r.id),
        dark: widget.dark,
      );
      // Vurgu paragraf ayracını aşarsa her parça ayrı boyanır.
      final part = text.substring(r.start, r.end);
      final pieces = part.split(paragraphSeparator);
      for (var k = 0; k < pieces.length; k++) {
        if (k > 0) {
          spans
            ..add(const TextSpan(text: '\n'))
            ..add(TextSpan(text: '\n', style: gapStyle));
        }
        spans.add(
          TextSpan(
            text: pieces[k],
            style: TextStyle(backgroundColor: background),
            recognizer: recognizer,
          ),
        );
      }
      pos = r.end;
    }
    addPlain(pos, text.length);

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
      child: Text.rich(TextSpan(style: widget.style, children: spans)),
    );
  }
}
