import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/dictionary/speech.dart';
import '../../core/languages/languages.dart';
import '../../core/providers.dart';
import '../../core/srs/sm2.dart';
import '../../l10n/app_localizations.dart';
import 'card_meaning_editor.dart';
import '../../widgets/empty_state.dart';

CardStatus cardStatus(VocabCard c) => statusOf(
  repetitions: c.repetitions,
  interval: c.interval,
  lastReviewedAt: c.lastReviewedAt,
);

/// Öğrenme durumunun rengi: yeni kırmızı, öğreniyor sarı, öğrendim mavi.
/// Okuma ekranında kaydedilen kelimenin altı bu renkle çizilir.
Color statusColor(CardStatus s, {bool dark = false}) => switch (s) {
  CardStatus.newCard =>
    dark ? const Color(0xFFEF9A9A) : const Color(0xFFD32F2F),
  CardStatus.learning =>
    dark ? const Color(0xFFFFE082) : const Color(0xFFF9A825),
  CardStatus.known => dark ? const Color(0xFF90CAF9) : const Color(0xFF1976D2),
};

String statusLabel(AppLocalizations l10n, CardStatus s) => switch (s) {
  CardStatus.newCard => l10n.statusNew,
  CardStatus.learning => l10n.statusLearning,
  CardStatus.known => l10n.statusKnown,
};

/// Cümlede kelimeyi kalın gösterir.
TextSpan sentenceWithWord(String sentence, String word, TextStyle? style) {
  final i = sentence.toLowerCase().indexOf(word.toLowerCase());
  if (i < 0) return TextSpan(text: sentence, style: style);
  return TextSpan(
    style: style,
    children: [
      TextSpan(text: sentence.substring(0, i)),
      TextSpan(
        text: sentence.substring(i, i + word.length),
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      TextSpan(text: sentence.substring(i + word.length)),
    ],
  );
}

/// Kaydedilen kelimeler listesi: arama ve durum süzgeci. [bookId] verilirse
/// yalnızca o kitabın kelimeleri (kitap süzgeci gizlenir). [onOpenPage]
/// verilirse "Sayfaya git" onu çağırır; yoksa okuma ekranı açılır.
class CardList extends ConsumerStatefulWidget {
  const CardList({
    super.key,
    this.bookId,
    this.onOpenPage,
    this.header,
    this.shrinkWrap = false,
  });

  final int? bookId;
  final void Function(int bookId, int pageId)? onOpenPage;
  final Widget? header;
  final bool shrinkWrap;

  @override
  ConsumerState<CardList> createState() => _CardListState();
}

class _CardListState extends ConsumerState<CardList> {
  String _query = '';
  CardStatus? _status;
  int? _book;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final all = ref.watch(cardsProvider).value ?? const [];
    final books = {
      for (final b in ref.watch(booksProvider).value ?? const <Book>[]) b.id: b,
    };
    final bookFilter = widget.bookId ?? _book;
    final mine = [
      for (final c in all)
        if (widget.bookId == null || c.bookId == widget.bookId) c,
    ];
    if (mine.isEmpty) {
      final empty = EmptyState(
        icon: Icons.style_outlined,
        title: l10n.cardsEmptyTitle,
        message: l10n.cardsEmptyMessage,
      );
      if (widget.header == null) return empty;
      return Column(
        children: [
          widget.header!,
          Expanded(child: empty),
        ],
      );
    }
    final q = _query.trim().toLowerCase();
    final items = [
      for (final c in mine)
        if ((bookFilter == null || c.bookId == bookFilter) &&
            (_status == null || cardStatus(c) == _status) &&
            (q.isEmpty ||
                c.lemma.toLowerCase().contains(q) ||
                c.surfaceForm.toLowerCase().contains(q) ||
                c.meaning.toLowerCase().contains(q)))
          c,
    ]..sort((a, b) => a.lemma.toLowerCase().compareTo(b.lemma.toLowerCase()));
    final bookIds = {
      for (final c in all)
        if (c.bookId != null && books.containsKey(c.bookId)) c.bookId!,
    };

    return ListView(
      shrinkWrap: widget.shrinkWrap,
      padding: EdgeInsets.only(
        bottom: 24 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        ?widget.header,
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: l10n.searchWords,
              isDense: true,
              border: const OutlineInputBorder(),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              if (widget.bookId == null && bookIds.length > 1) ...[
                PopupMenuButton<int?>(
                  initialValue: _book,
                  onSelected: (v) => setState(() => _book = v == -1 ? null : v),
                  itemBuilder: (_) => [
                    PopupMenuItem(value: -1, child: Text(l10n.allBooks)),
                    for (final id in bookIds)
                      PopupMenuItem(value: id, child: Text(books[id]!.title)),
                  ],
                  child: Chip(
                    avatar: const Icon(Icons.menu_book_outlined, size: 18),
                    label: Text(
                      _book == null ? l10n.allBooks : books[_book]!.title,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              for (final s in [null, ...CardStatus.values]) ...[
                ChoiceChip(
                  label: Text(
                    s == null ? l10n.statusAll : statusLabel(l10n, s),
                  ),
                  selected: _status == s,
                  onSelected: (_) => setState(() => _status = s),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
        for (final c in items)
          ListTile(
            title: Text(c.lemma, style: theme.textTheme.titleMedium),
            subtitle: Text(
              [
                c.meaning,
                if (widget.bookId == null && books[c.bookId] != null)
                  books[c.bookId]!.title,
              ].join(' · '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: _StatusDot(status: cardStatus(c)),
            onTap: () =>
                showCardDetail(context, c, onOpenPage: widget.onOpenPage),
          ),
      ],
    );
  }
}

class _StatusDot extends StatelessWidget {
  const _StatusDot({required this.status});

  final CardStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final color = statusColor(
      status,
      dark: Theme.of(context).brightness == Brightness.dark,
    );
    return Tooltip(
      message: statusLabel(l10n, status),
      child: Icon(Icons.circle, size: 12, color: color),
    );
  }
}

/// Kartın ayrıntısı: anlam, kitaptaki cümle, örnek, sayfaya git, sil.
Future<void> showCardDetail(
  BuildContext context,
  VocabCard initial, {
  void Function(int bookId, int pageId)? onOpenPage,
}) {
  var card = initial;
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheet) => StatefulBuilder(
      builder: (sheet, setSheet) => Consumer(
        builder: (sheet, ref, _) {
          final l10n = AppLocalizations.of(sheet);
          final theme = Theme.of(sheet);
          final speech = languageByCode(card.sourceLanguage).visionCode;
          final status = cardStatus(card);
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          card.lemma,
                          style: theme.textTheme.headlineMedium,
                        ),
                      ),
                      IconButton.filledTonal(
                        tooltip: l10n.pronounce,
                        icon: const Icon(Icons.volume_up),
                        onPressed: () =>
                            Speech.speak(card.lemma, language: speech),
                      ),
                    ],
                  ),
                  Text(
                    '${statusLabel(l10n, status)}'
                    '${card.dueAt == null ? '' : ' · ${l10n.nextReview(MaterialLocalizations.of(sheet).formatMediumDate(card.dueAt!))}'}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(card.meaning, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.tonalIcon(
                      key: const ValueKey('card_edit_meaning'),
                      icon: const Icon(Icons.translate),
                      label: Text(l10n.translateCard),
                      onPressed: () async {
                        final updated = await editCardMeaning(sheet, ref, card);
                        if (updated != null) setSheet(() => card = updated);
                      },
                    ),
                  ),
                  if (card.contextSentence != null) ...[
                    const SizedBox(height: 12),
                    Text.rich(
                      sentenceWithWord(
                        card.contextSentence!,
                        card.surfaceForm,
                        theme.textTheme.bodyMedium?.copyWith(
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                  if (card.exampleSource != null) ...[
                    const SizedBox(height: 12),
                    Text(card.exampleSource!),
                    if (card.exampleTarget != null)
                      Text(
                        card.exampleTarget!,
                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.delete_outline),
                        label: Text(l10n.delete),
                        onPressed: () {
                          Navigator.pop(sheet);
                          ref.read(databaseProvider).deleteCard(card.id);
                        },
                      ),
                      const Spacer(),
                      if (card.bookId != null && card.pageId != null)
                        FilledButton.tonalIcon(
                          icon: const Icon(Icons.menu_book_outlined),
                          label: Text(l10n.goToPage),
                          onPressed: () {
                            Navigator.pop(sheet);
                            if (onOpenPage != null) {
                              onOpenPage(card.bookId!, card.pageId!);
                            } else {
                              context.push(
                                '/read/${card.bookId}?page=${card.pageId}',
                              );
                            }
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}
