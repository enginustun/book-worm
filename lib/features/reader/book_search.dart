import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../highlights/highlight_ranges.dart';
import 'reader_content.dart';

/// Arama sonucu: sayfa sırası, sayfa metnindeki yeri ve çevresi.
class SearchHit {
  const SearchHit(this.pageIndex, this.offset, this.snippet, this.matchStart);

  final int pageIndex;
  final int offset;

  /// Bulunan yerin çevresi; eşleşme [matchStart]'ta başlar.
  final String snippet;
  final int matchStart;
}

String _fold(String s) => s.toLowerCase().replaceAll('’', "'");

/// Kitabın sayfalarında arar (büyük/küçük harf ayırmadan). Sayfa metni
/// küçük olduğu için doğrudan taranır; en çok [limit] sonuç.
List<SearchHit> searchPages(
  List<ReaderPage> pages,
  String query, {
  int limit = 300,
}) {
  final q = _fold(query.trim());
  if (q.length < 2) return const [];
  final hits = <SearchHit>[];
  for (var i = 0; i < pages.length && hits.length < limit; i++) {
    final text = pageString(pages[i].paragraphs);
    final folded = _fold(text);
    var from = 0;
    while (hits.length < limit) {
      final at = folded.indexOf(q, from);
      if (at < 0) break;
      var start = (at - 50).clamp(0, text.length);
      var end = (at + q.length + 70).clamp(0, text.length);
      // Kelime ortasından başlamasın.
      if (start > 0) {
        final space = text.indexOf(' ', start);
        if (space >= 0 && space < at) start = space + 1;
      }
      if (end < text.length) {
        final space = text.lastIndexOf(' ', end);
        if (space > at + q.length) end = space;
      }
      final snippet = text
          .substring(start, end)
          .replaceAll(paragraphSeparator, ' ');
      hits.add(
        SearchHit(
          i,
          at,
          '${start > 0 ? '…' : ''}$snippet${end < text.length ? '…' : ''}',
          at - start + (start > 0 ? 1 : 0),
        ),
      );
      from = at + q.length;
    }
  }
  return hits;
}

/// Kitapta arama penceresi. Sonuca dokununca [onSelect] o sayfayla ve
/// aranan sözle çağrılır.
Future<void> showBookSearch(
  BuildContext context, {
  required List<ReaderPage> pages,
  required String Function(int index) titleOf,
  required void Function(int index, String query) onSelect,
  String initialQuery = '',
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (sheet) => Container(
    height: MediaQuery.sizeOf(sheet).height * 0.85,
    // Liste klavyenin arkasında kalmasın: klavye açıkken alt boşluk.
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheet).bottom),
    child: _BookSearch(
      pages: pages,
      titleOf: titleOf,
      initialQuery: initialQuery,
      onSelect: (i, q) {
        Navigator.pop(sheet);
        onSelect(i, q);
      },
    ),
  ),
);

class _BookSearch extends StatefulWidget {
  const _BookSearch({
    required this.pages,
    required this.titleOf,
    required this.onSelect,
    required this.initialQuery,
  });

  final List<ReaderPage> pages;
  final String Function(int index) titleOf;
  final void Function(int index, String query) onSelect;
  final String initialQuery;

  @override
  State<_BookSearch> createState() => _BookSearchState();
}

class _BookSearchState extends State<_BookSearch> {
  late final _controller = TextEditingController(text: widget.initialQuery);
  late List<SearchHit> _hits = searchPages(widget.pages, widget.initialQuery);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final query = _controller.text.trim();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            controller: _controller,
            autofocus: true,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: l10n.searchInBook,
              border: const OutlineInputBorder(),
              isDense: true,
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(() {
                        _controller.clear();
                        _hits = const [];
                      }),
                    ),
            ),
            // "Ara" ile klavye kapanır, sonuçların hepsi görünür.
            onSubmitted: (_) => FocusScope.of(context).unfocus(),
            onChanged: (v) =>
                setState(() => _hits = searchPages(widget.pages, v)),
          ),
        ),
        if (query.length >= 2)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _hits.isEmpty
                    ? l10n.noSearchResults
                    : l10n.searchResults(_hits.length),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
            ),
          ),
        Expanded(
          child: ListView.separated(
            // Listeyi kaydırınca klavye kapanır.
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            itemCount: _hits.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final h = _hits[i];
              final end = (h.matchStart + query.length).clamp(
                0,
                h.snippet.length,
              );
              return ListTile(
                title: Text(
                  widget.titleOf(h.pageIndex),
                  style: theme.textTheme.labelMedium,
                ),
                subtitle: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: h.snippet.substring(0, h.matchStart)),
                      TextSpan(
                        text: h.snippet.substring(h.matchStart, end),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          backgroundColor: searchMatchColor.withAlpha(120),
                        ),
                      ),
                      TextSpan(text: h.snippet.substring(end)),
                    ],
                  ),
                ),
                onTap: () => widget.onSelect(h.pageIndex, query),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Bulunan yerin işaret rengi (vurgu yeşilinden ayrı).
const searchMatchColor = Color(0xFFFFB300);
