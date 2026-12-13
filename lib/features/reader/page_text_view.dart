import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/levels/cefr.dart';

import '../../core/dictionary/lemmatizer.dart';
import '../../l10n/app_localizations.dart';
import '../highlights/highlight_ranges.dart';
import '../highlights/highlights_ui.dart';
import 'book_search.dart' show searchMatchColor;
import 'reading_mark.dart';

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
/// Metnin içinde düzeltilen aralık ve yazı alanının denetleyicisi.
class InlineEdit {
  const InlineEdit({
    required this.start,
    required this.end,
    required this.controller,
    required this.onSubmitted,
  });

  final int start;
  final int end;
  final TextEditingController controller;
  final VoidCallback onSubmitted;
}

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
    this.onSelectionActive,
    this.clearSelection,
    this.onLookUpSelection,
    this.onReadFrom,
    this.onPractice,
    this.headingLength = 0,
    this.searchTerm,
    this.spokenRange,
    this.markedRange,
    this.wordLevel,
    this.minLevel = 0,
    this.onCorrect,
    this.editing,
    this.placeRange,
    this.pageColor,
    this.onMarkPlace,
    this.reveal = false,
    this.onRevealed,
  });

  /// "Burada kaldım" diye işaretlenen kelime: yazı ve sayfa renkleri yer
  /// değiştirir, satırın solunda bayrak durur.
  final (int, int)? placeRange;
  final Color? pageColor;

  /// Seçimin başındaki kelimeyi kalınan yer yapar (işaretliyse kaldırır).
  final void Function(String word, int offset)? onMarkPlace;

  /// Açılınca işaretli kelime görünür yere kaydırılır, sonra [onRevealed].
  final bool reveal;
  final VoidCallback? onRevealed;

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

  /// Altı çizilecek kelime biçimleri (küçük harf) ve çizgi rengi
  /// (öğrenme durumuna göre).
  final Map<String, Color> savedWords;
  final ValueChanged<bool>? onSelectionActive;

  /// Seçimi sözlükte arar; pencere kapanınca seçim ve menü geri gelir.
  final Future<void> Function(String text, int offset)? onLookUpSelection;

  /// Seçimin başından sesli okumaya başlar.
  final ValueChanged<int>? onReadFrom;

  /// Seçili metinle telaffuz alıştırması.
  final ValueChanged<String>? onPractice;

  /// Değişince seçim kaldırılır (sayfanın boş yerine dokunulunca).
  final Listenable? clearSelection;

  /// Sayfa metninin başındaki bölüm başlığının uzunluğu; büyük yazılır.
  final int headingLength;

  /// Kitapta aranan söz: geçtiği yerler işaretlenir.
  final String? searchTerm;

  /// Sesli okumada şu an okunan kelimenin aralığı.
  final (int, int)? spokenRange;

  /// Anlamına bakılan kelime: pencere kapanınca da okunan yer belli olsun.
  final (int, int)? markedRange;

  /// Kelime seviyesi (1 A1 … 6 C2) ve işaretlenecek en düşük seviye (0
  /// kapalı): seçilen ve üstündeki seviyelerin kelimeleri renklenir.
  final int? Function(String word)? wordLevel;
  final int minLevel;

  /// Seçilen yeri (sayfa metnindeki aralık) düzeltmeye başlar.
  final void Function(int start, int end)? onCorrect;

  /// Şu an düzeltilen yer: o aralığın yerinde, satırın içinde yazı alanı
  /// durur.
  final InlineEdit? editing;

  @override
  State<PageTextView> createState() => _PageTextViewState();
}

class _PageTextViewState extends State<PageTextView> {
  final _textKey = GlobalKey();
  final _flagKey = GlobalKey();
  final _areaKey = GlobalKey<SelectionAreaState>();

  /// Seçim alanının hemen içindeki öğe: oradan alanın seçim yöneticisine
  /// ulaşılır.
  final _regionChildKey = GlobalKey();
  late final _delegate = _ClampingSelectionDelegate(_textBounds);
  String _selected = '';

  @override
  void initState() {
    super.initState();
    widget.clearSelection?.addListener(_clearSelection);
    if (widget.reveal) _scheduleReveal();
  }

  void _scheduleReveal() =>
      WidgetsBinding.instance.addPostFrameCallback((_) => _revealPlace());

  /// İşaretli kelimeyi ekranın üst üçte birine getirir.
  void _revealPlace() {
    if (!mounted) return;
    widget.onRevealed?.call();
    final place = widget.placeRange;
    final at = place == null ? null : _inViewport(place);
    if (at == null) return;
    final (word, position, height) = at;
    position.jumpTo(
      (position.pixels + word.top - height * 0.3).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      ),
    );
  }

  @override
  void didUpdateWidget(PageTextView old) {
    super.didUpdateWidget(old);
    if (widget.reveal && !old.reveal) _scheduleReveal();
    final spoken = widget.spokenRange;
    if (spoken != null && spoken != old.spokenRange) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _revealSpoken());
    }
    if (widget.editing != null && old.editing == null) {
      // Düzeltirken seçim alanı yoktur.
      _selected = '';
      widget.onSelectionActive?.call(false);
    }
    if (old.clearSelection != widget.clearSelection) {
      old.clearSelection?.removeListener(_clearSelection);
      widget.clearSelection?.addListener(_clearSelection);
    }
  }

  @override
  void dispose() {
    widget.clearSelection?.removeListener(_clearSelection);
    _delegate.dispose();
    super.dispose();
  }

  /// Metnin ekrandaki kutusu.
  Rect? _textBounds() {
    final box = _textKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  /// Seçim varsa kaldırır (sayfanın boş yerine dokununca).
  void _clearSelection() {
    if (_selected.isEmpty) return;
    final region = _areaKey.currentState?.selectableRegion;
    region?.hideToolbar();
    region?.clearSelection();
  }

  String get _text => pageString(widget.paragraphs);

  /// Okunan kelime ekranın altından taşınca (ya da üstte kalınca) ekranın
  /// üst kısmına kaydırılır.
  void _revealSpoken() {
    final spoken = widget.spokenRange;
    if (!mounted || spoken == null) return;
    final at = _inViewport(spoken);
    if (at == null) return;
    final (word, position, height) = at;
    final padding = MediaQuery.paddingOf(context);
    // Altta sesli okuma düğmeleri var; o bölgeye giren kelime de taşmış
    // sayılır.
    final bottomLimit = height - padding.bottom - 110;
    final topLimit = padding.top + 8;
    if (word.top >= topLimit && word.bottom <= bottomLimit) return;
    final target = (position.pixels + word.top - padding.top - 48).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    position.animateTo(
      target,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
    );
  }

  /// Aralığın kaydırma alanındaki kutusu, kaydırma konumu ve alanın boyu.
  (Rect, ScrollPosition, double)? _inViewport((int, int) range) {
    final scrollable = Scrollable.maybeOf(context, axis: Axis.vertical);
    final viewport = scrollable?.context.findRenderObject() as RenderBox?;
    if (scrollable == null || viewport == null || !viewport.hasSize) {
      return null;
    }
    final word = _boxOf(range, viewport);
    return word == null
        ? null
        : (word, scrollable.position, viewport.size.height);
  }

  /// Aralığın ilk satırdaki kutusu, [ancestor]'a göre.
  Rect? _boxOf((int, int) range, RenderObject ancestor) {
    final paragraph = _paragraph();
    if (paragraph == null) return null;
    final boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: range.$1, extentOffset: range.$2),
    );
    if (boxes.isEmpty) return null;
    return MatrixUtils.transformRect(
      paragraph.getTransformTo(ancestor),
      boxes.first.toRect(),
    );
  }

  void _markPlace(SelectableRegionState region) {
    final range = _selectedRange();
    region.hideToolbar();
    region.clearSelection();
    if (range == null) return;
    // Kelimenin ortasından başlayan seçim de kelimenin tamamını işaretler.
    final text = _text;
    for (final m in wordPattern.allMatches(text)) {
      if (m.end <= range.$1) continue;
      widget.onMarkPlace?.call(m.group(0)!, m.start);
      return;
    }
  }

  /// Seçim işaretli kelimede mi (düğme o zaman işareti kaldırır).
  bool get _selectionOnPlace {
    final place = widget.placeRange, range = _selectedRange();
    return place != null &&
        range != null &&
        range.$1 < place.$2 &&
        range.$2 > place.$1;
  }

  /// Seçimin (baştaki boşluksuz) sayfa metnindeki yeri. Aynı kelime sayfada
  /// birden çok geçebilir: önce seçim alanının bildirdiği konuma bakılır.
  (int, int)? _selectedRange() {
    final content = _selected.trim();
    if (content.isEmpty) return null;
    final range = _delegate.getSelection();
    var at = -1;
    if (range != null) {
      final from = range.startOffset < range.endOffset
          ? range.startOffset
          : range.endOffset;
      at = _text.indexOf(content, from.clamp(0, _text.length));
      final lead = _selected.length - _selected.trimLeft().length;
      if (at != from + lead) at = -1;
    }
    if (at < 0) at = _text.indexOf(content);
    return at < 0 ? null : (at, at + content.length);
  }

  void _correct(SelectableRegionState region) {
    final range = _selectedRange();
    region.hideToolbar();
    region.clearSelection();
    if (range != null) widget.onCorrect?.call(range.$1, range.$2);
  }

  void _readFromSelection(SelectableRegionState region) {
    var start = _selectedRange()?.$1 ?? 0;
    region.hideToolbar();
    region.clearSelection();
    final text = _text;
    // Kelimenin ortasından başlamasın.
    while (start > 0 && wordPattern.hasMatch(text[start - 1])) {
      start--;
    }
    widget.onReadFrom?.call(start);
  }

  void _request(SelectableRegionState region) {
    final content = _selected.trim();
    final start = _selectedRange()?.$1 ?? -1;
    region.hideToolbar();
    region.clearSelection();
    if (content.isEmpty) return;
    widget.onHighlight(
      HighlightRequest(
        content: content,
        start: start < 0 ? 0 : start,
        color: 0,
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

  Future<void> _lookUp(SelectableRegionState region) async {
    final selected = _selected.trim();
    final lookUp = widget.onLookUpSelection;
    // Menü ve tutamaçlar en üst katmanda çizilir; pencerenin üstünde
    // kalmasınlar diye gizlenir. Seçimin kendisi yerinde kalır.
    region.hideToolbar();
    if (lookUp == null) region.clearSelection();
    // Tek kelime, deyim (give up) ya da cümle: seçimin tamamı aranır.
    final words = wordPattern.allMatches(selected).toList();
    if (words.isEmpty) return;
    final phrase = selected
        .substring(words.first.start, words.last.end)
        .replaceAll(RegExp(r'\s+'), ' ');
    final at = _selectedRange()?.$1 ?? -1;
    final offset = at < 0 ? 0 : at + words.first.start;
    if (lookUp == null) return widget.onTapWord(phrase, offset, Offset.zero);
    final saved = _selected;
    final start = at;
    await lookUp(phrase, offset);
    // Pencere kapanınca seçim, tutamaçlar ve menü geri gelir.
    if (!mounted || _selected.isEmpty || start < 0) return;
    _restoreSelection(region, start, start + selected.length, saved);
  }

  /// Seçimi [start, end) aralığına yeniden kurar ve menüyü gösterir.
  /// SelectableRegion'ın menüyü gösteren yöntemi açık değil: önce "tümünü
  /// seç" ile menü ve tutamaçlar açılır, sonra kenarlar aralığa çekilir.
  void _restoreSelection(
    SelectableRegionState region,
    int start,
    int end,
    String text,
  ) {
    final paragraph = _paragraph();
    final regionContext = _regionChildKey.currentContext;
    if (paragraph == null || regionContext == null) return;
    final boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: start, extentOffset: end),
    );
    if (boxes.isEmpty) return;
    final first = boxes.first, last = boxes.last;
    final startAt = paragraph.localToGlobal(
      Offset(first.left + 0.5, (first.top + first.bottom) / 2),
    );
    final endAt = paragraph.localToGlobal(
      Offset(last.right - 0.5, (last.top + last.bottom) / 2),
    );
    final registrar = SelectionContainer.maybeOf(regionContext);
    if (registrar is! SelectionHandler) return;
    final handler = registrar as SelectionHandler;
    region.selectAll(SelectionChangedCause.toolbar);
    handler
      ..dispatchSelectionEvent(
        SelectionEdgeUpdateEvent.forStart(globalPosition: startAt),
      )
      ..dispatchSelectionEvent(
        SelectionEdgeUpdateEvent.forEnd(globalPosition: endAt),
      );
    _selected = text;
    widget.onSelectionActive?.call(true);
  }

  @override
  Widget build(BuildContext context) {
    final text = _text;
    final gapStyle = TextStyle(fontSize: widget.paragraphGap, height: 1);

    // Kaydedilen kelimelerin yerleri ve renkleri.
    final saved = <(int, int, Color)>[];
    if (widget.savedWords.isNotEmpty) {
      for (final m in wordPattern.allMatches(text)) {
        final color = widget.savedWords[m.group(0)!.toLowerCase()];
        if (color != null) saved.add((m.start, m.end, color));
      }
    }
    // Seviyesi seçilen seviye ve üstünde olan kelimeler (kayıtlılar hariç:
    // onların zaten altı çizili).
    final leveled = <(int, int, int)>[];
    final wordLevel = widget.wordLevel;
    if (wordLevel != null && widget.minLevel > 0) {
      for (final m in wordPattern.allMatches(text)) {
        if (saved.any((s) => s.$1 == m.start)) continue;
        final level = wordLevel(m.group(0)!);
        if (level != null && level >= widget.minLevel) {
          leveled.add((m.start, m.end, level));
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
    // Aranan sözün geçtiği yerler.
    final found = <(int, int)>[];
    final term = widget.searchTerm?.trim().toLowerCase().replaceAll('’', "'");
    if (term != null && term.length >= 2) {
      final folded = text.toLowerCase().replaceAll('’', "'");
      for (
        var at = folded.indexOf(term);
        at >= 0;
        at = folded.indexOf(term, at + term.length)
      ) {
        found.add((at, at + term.length));
        points
          ..add(at)
          ..add(at + term.length);
      }
    }
    final spoken = widget.spokenRange;
    if (spoken != null && spoken.$2 <= text.length && spoken.$1 < spoken.$2) {
      points
        ..add(spoken.$1)
        ..add(spoken.$2);
    }
    final marked = widget.markedRange;
    if (marked != null && marked.$2 <= text.length && marked.$1 < marked.$2) {
      points
        ..add(marked.$1)
        ..add(marked.$2);
    }
    final place = switch (widget.placeRange) {
      (final a, final b) when a >= 0 && a < b && b <= text.length => (a, b),
      _ => null,
    };
    if (place != null) {
      points
        ..add(place.$1)
        ..add(place.$2);
    }
    final editing = widget.editing;
    if (editing != null) {
      points
        ..add(editing.start)
        ..add(editing.end);
    }
    final headingEnd = widget.headingLength.clamp(0, text.length);
    points.add(headingEnd);
    for (final (a, b, _) in saved) {
      points
        ..add(a)
        ..add(b);
    }
    for (final (a, b, _) in leveled) {
      points
        ..add(a)
        ..add(b);
    }
    final sorted = points.toList()..sort();
    final spans = <InlineSpan>[];
    for (var k = 0; k + 1 < sorted.length; k++) {
      final a = sorted[k], b = sorted[k + 1];
      if (a >= b) continue;
      if (editing != null && a >= editing.start && b <= editing.end) {
        if (a == editing.start) {
          spans.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: _InlineField(
                edit: editing,
                style: a < headingEnd
                    ? widget.style.copyWith(
                        fontSize: (widget.style.fontSize ?? 18) * 1.35,
                        fontWeight: FontWeight.w700,
                      )
                    : widget.style,
              ),
            ),
          );
        }
        continue;
      }
      HighlightRange? hl;
      for (final r in ranges) {
        if (r.start <= a && b <= r.end) {
          hl = r;
          break;
        }
      }
      final underline = saved
          .where((s) => s.$1 <= a && b <= s.$2)
          .firstOrNull
          ?.$3;
      final isSaved = underline != null;
      final heading = b <= headingEnd;
      final isFound = found.any((f) => f.$1 <= a && b <= f.$2);
      final isSpoken = spoken != null && spoken.$1 <= a && b <= spoken.$2;
      final isMarked = marked != null && marked.$1 <= a && b <= marked.$2;
      final isPlace = place != null && place.$1 <= a && b <= place.$2;
      // Aranan kelime işaretliyken seviye renkleri susar: turuncusu B2 ile
      // karışmasın.
      final level = found.isNotEmpty
          ? null
          : leveled.where((l) => l.$1 <= a && b <= l.$2).firstOrNull?.$3;
      final style = TextStyle(
        fontSize: heading ? (widget.style.fontSize ?? 18) * 1.35 : null,
        fontWeight: heading ? FontWeight.w700 : null,
        backgroundColor: isMarked
            ? lookedUpColor.withAlpha(widget.dark ? 210 : 235)
            : isSpoken
            ? spokenWordColor.withAlpha(widget.dark ? 150 : 110)
            : isPlace
            ? widget.style.color
            : isFound
            ? searchMatchColor.withAlpha(widget.dark ? 140 : 170)
            : hl != null
            ? highlightBackground(widget.colorOf(hl.id), dark: widget.dark)
            : level != null
            ? cefrColor(level, dark: widget.dark)
            : null,
        // Bakılan kelime koyu zemin üstünde beyaz: seviye renkleriyle
        // karışmaz, nerede kalındığı hemen görünür.
        color: isMarked
            ? Colors.white
            : isPlace && !isSpoken
            ? widget.pageColor ?? (widget.dark ? Colors.black : Colors.white)
            : null,
        decoration: isSaved ? TextDecoration.underline : null,
        decorationColor: isSaved ? underline : null,
        decorationThickness: isSaved ? 3 : null,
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

    if (editing != null) {
      return Text.rich(
        key: _textKey,
        TextSpan(style: widget.style, children: spans),
      );
    }

    return SelectionArea(
      key: _areaKey,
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
              // Dar ekranda taşmasın: gerekirse küçülür.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton.icon(
                      key: const ValueKey('hl_add'),
                      icon: Icon(
                        Icons.circle,
                        size: 16,
                        color: highlightColor(0),
                      ),
                      label: Text(l10n.highlightAction),
                      onPressed: () => _request(region),
                    ),
                    TextButton(
                      onPressed: () => _lookUp(region),
                      child: Text(l10n.lookUp),
                    ),
                    if (widget.onCorrect != null)
                      IconButton(
                        key: const ValueKey('correct_selection'),
                        tooltip: l10n.correctText,
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _correct(region),
                      ),
                    if (widget.onMarkPlace != null)
                      IconButton(
                        key: const ValueKey('mark_place'),
                        tooltip: _selectionOnPlace
                            ? l10n.removeReadingPlace
                            : l10n.markReadingPlace,
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          _selectionOnPlace ? Icons.flag : Icons.flag_outlined,
                        ),
                        onPressed: () => _markPlace(region),
                      ),
                    if (widget.onReadFrom != null)
                      IconButton(
                        key: const ValueKey('read_from_here'),
                        tooltip: l10n.readFromHere,
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.play_arrow),
                        onPressed: () => _readFromSelection(region),
                      ),
                    if (widget.onPractice != null)
                      IconButton(
                        key: const ValueKey('practice_selection'),
                        tooltip: l10n.practicePronunciation,
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.mic_none),
                        onPressed: () {
                          final text = _selected.trim();
                          region.hideToolbar();
                          region.clearSelection();
                          if (text.isNotEmpty) widget.onPractice!(text);
                        },
                      ),
                    TextButton(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: _selected));
                        region.hideToolbar();
                        region.clearSelection();
                      },
                      child: Text(l10n.copy),
                    ),
                    IconButton(
                      key: const ValueKey('selection_close'),
                      tooltip: l10n.close,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () {
                        region.hideToolbar();
                        region.clearSelection();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
      child: SelectionContainer(
        key: _regionChildKey,
        delegate: _delegate,
        child: GestureDetector(
          onTapUp: _onTapUp,
          child: CustomPaint(
            key: _flagKey,
            foregroundPainter: place == null
                ? null
                : ReadingMarkPainter(
                    color: widget.style.color ?? Colors.grey,
                    line: () {
                      final area = _flagKey.currentContext?.findRenderObject();
                      return area == null ? null : _boxOf(place, area);
                    },
                  ),
            child: Text.rich(
              key: _textKey,
              TextSpan(style: widget.style, children: spans),
            ),
          ),
        ),
      ),
    );
  }
}

/// Düzeltilen yerin yazı alanı: metinle aynı yazı biçiminde, yazdıkça
/// genişler; uzun seçimde satırlara bölünür.
class _InlineField extends StatelessWidget {
  const _InlineField({required this.edit, required this.style});

  final InlineEdit edit;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.primary.withAlpha(36),
        border: Border(bottom: BorderSide(color: scheme.primary, width: 2)),
      ),
      child: IntrinsicWidth(
        child: TextField(
          key: const ValueKey('inline_edit_field'),
          controller: edit.controller,
          autofocus: true,
          autocorrect: false,
          enableSuggestions: false,
          maxLines: null,
          textInputAction: TextInputAction.done,
          textCapitalization: TextCapitalization.none,
          style: style,
          cursorColor: scheme.primary,
          // Yazılan yer klavyenin ve alttaki düğmelerin üstünde kalsın.
          scrollPadding: const EdgeInsets.fromLTRB(20, 80, 20, 120),
          decoration: const InputDecoration.collapsed(hintText: null),
          onSubmitted: (_) => edit.onSubmitted(),
        ),
      ),
    );
  }
}

/// Sesli okumada okunan kelimenin rengi.
const spokenWordColor = Color(0xFF42A5F5);

/// Anlamına son bakılan kelimenin işareti (mor).
const lookedUpColor = Color(0xFF8E24AA);

/// Seçim tutamacı metnin soluna (ya da sağına) taşınınca Flutter seçimi
/// paragrafın en başına (sonuna) atlatır. Noktayı metin kutusunun içine
/// çekerek seçimin o satırın başında (sonunda) kalmasını sağlar.
class _ClampingSelectionDelegate extends StaticSelectionContainerDelegate {
  _ClampingSelectionDelegate(this.bounds);

  final Rect? Function() bounds;

  @override
  SelectionResult handleSelectionEdgeUpdate(SelectionEdgeUpdateEvent event) {
    final r = bounds();
    final p = event.globalPosition;
    if (r != null && p.dy > r.top && p.dy < r.bottom) {
      final x = p.dx.clamp(r.left + 1, r.right - 1);
      if (x != p.dx) {
        final moved = Offset(x, p.dy);
        event = event.type == SelectionEventType.startEdgeUpdate
            ? SelectionEdgeUpdateEvent.forStart(
                globalPosition: moved,
                granularity: event.granularity,
              )
            : SelectionEdgeUpdateEvent.forEnd(
                globalPosition: moved,
                granularity: event.granularity,
              );
      }
    }
    return super.handleSelectionEdgeUpdate(event);
  }
}
