import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/dictionary/speech.dart';
import '../../core/languages/languages.dart';
import '../../core/providers.dart';
import '../../core/settings/app_settings.dart';
import '../../l10n/app_localizations.dart';
import '../highlights/highlight_ranges.dart';
import '../reader/reader_content.dart';
import 'chapter_words.dart';

/// Bölüme başlamadan önce: bölümde sık geçen, kartlarında olmayan
/// kelimeler. Seçilenler tek dokunuşla kartlara eklenir.
Future<void> openChapterWords(
  BuildContext context, {
  required int bookId,
  required int chapterIndex,
}) => Navigator.of(context, rootNavigator: true).push(
  MaterialPageRoute<void>(
    builder: (_) =>
        ChapterWordsScreen(bookId: bookId, chapterIndex: chapterIndex),
  ),
);

class ChapterWordsScreen extends ConsumerStatefulWidget {
  const ChapterWordsScreen({
    super.key,
    required this.bookId,
    required this.chapterIndex,
  });

  final int bookId;
  final int chapterIndex;

  @override
  ConsumerState<ChapterWordsScreen> createState() => _ChapterWordsScreenState();
}

class _ChapterWordsScreenState extends ConsumerState<ChapterWordsScreen> {
  List<ChapterWord>? _words;
  List<BookPage> _pages = const [];
  final _selected = <String>{};
  bool _saving = false;

  /// Bölümün sayfa aralığı [start, end).
  (int, int)? _range(List<BookPage> pages) {
    final chapters = ref.read(chaptersProvider(widget.bookId));
    if (widget.chapterIndex >= chapters.length) return null;
    final start = chapters[widget.chapterIndex].pageIndex;
    if (start == null) return null;
    var end = pages.length;
    for (final c in chapters.skip(widget.chapterIndex + 1)) {
      final i = c.pageIndex;
      if (i != null && i > start) {
        end = i;
        break;
      }
    }
    return (start, end);
  }

  void _compute() {
    if (_words != null) return;
    final dict = ref.read(dictionaryProvider).value;
    final pages = ref.read(pagesProvider(widget.bookId)).value;
    final cards = ref.read(cardsProvider).value;
    if (dict == null || pages == null || cards == null) return;
    final range = _range(pages);
    if (range == null) {
      _words = const [];
      return;
    }
    _pages = pages.sublist(range.$1, range.$2);
    final texts = [
      for (final p in buildReaderPages(_pages)) pageString(p.paragraphs),
    ];
    _words = chapterWords(
      dict,
      texts,
      known: {
        for (final c in cards)
          if (c.sourceLanguage == 'en') c.lemma,
      },
    );
  }

  Future<void> _addSelected(Book book) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final target = ref.read(settingsProvider).targetLanguage;
    setState(() => _saving = true);
    final db = ref.read(databaseProvider);
    final chosen = _words!.where((w) => _selected.contains(w.lemma)).toList();
    for (final w in chosen) {
      await db.addCard(
        CardsCompanion.insert(
          bookId: Value(book.id),
          pageId: Value(_pages[w.pageIndex].id),
          surfaceForm: w.surface,
          lemma: w.lemma,
          sourceLanguage: Value(book.language),
          targetLanguage: Value(target),
          meaning: w.meaning,
          contextSentence: Value(w.sentence),
        ),
      );
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _words = _words!.where((w) => !_selected.contains(w.lemma)).toList();
      _selected.clear();
    });
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.wordsAddedToCards(chosen.length))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final book = ref.watch(bookProvider(widget.bookId)).value;
    // Sözlük, sayfalar ve kartlar gelince bir kez hesaplanır.
    ref.watch(dictionaryProvider);
    ref.watch(pagesProvider(widget.bookId));
    ref.watch(cardsProvider);
    final chapters = ref.watch(chaptersProvider(widget.bookId));
    final title = widget.chapterIndex < chapters.length
        ? chapters[widget.chapterIndex].title
        : '';
    final supported = book == null || book.language == 'en';
    if (supported) _compute();
    final words = _words;
    final speech = languageByCode(book?.language ?? 'en').visionCode;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.chapterWords),
            Text(
              title,
              style: theme.textTheme.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          if (words != null && words.isNotEmpty)
            TextButton(
              onPressed: () => setState(() {
                if (_selected.length == words.length) {
                  _selected.clear();
                } else {
                  _selected.addAll(words.map((w) => w.lemma));
                }
              }),
              child: Text(
                _selected.length == words.length
                    ? l10n.selectNone
                    : l10n.selectAll,
              ),
            ),
        ],
      ),
      body: !supported
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(l10n.dictionaryPairMissing),
              ),
            )
          : words == null
          ? const Center(child: CircularProgressIndicator())
          : words.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  l10n.chapterWordsEmpty,
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.only(bottom: 96),
              itemCount: words.length + 1,
              itemBuilder: (context, i) {
                if (i == 0) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: Text(
                      l10n.chapterWordsHelp(words.length),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  );
                }
                final w = words[i - 1];
                return CheckboxListTile(
                  key: ValueKey('chapter_word_${w.lemma}'),
                  value: _selected.contains(w.lemma),
                  onChanged: (on) => setState(() {
                    on == true
                        ? _selected.add(w.lemma)
                        : _selected.remove(w.lemma);
                  }),
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: w.lemma,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        TextSpan(
                          text: '  ×${w.count}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.outline,
                          ),
                        ),
                      ],
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        w.meaning,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        w.sentence,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontStyle: FontStyle.italic),
                      ),
                    ],
                  ),
                  secondary: IconButton(
                    tooltip: l10n.pronounce,
                    icon: const Icon(Icons.volume_up_outlined),
                    onPressed: () => Speech.speak(
                      w.lemma,
                      language: speech,
                    ).catchError((_) {}),
                  ),
                  isThreeLine: true,
                );
              },
            ),
      bottomNavigationBar: words == null || words.isEmpty || book == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: FilledButton.icon(
                  key: const ValueKey('chapter_words_add'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  icon: const Icon(Icons.library_add_outlined),
                  label: Text(l10n.addSelectedToCards(_selected.length)),
                  onPressed: _selected.isEmpty || _saving
                      ? null
                      : () => _addSelected(book),
                ),
              ),
            ),
    );
  }
}
