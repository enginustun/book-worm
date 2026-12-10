import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/dictionary/dictionary.dart';
import '../../core/dictionary/online_translate.dart';
import '../../core/files/system_files.dart';
import '../../core/dictionary/speech.dart';
import '../../core/languages/languages.dart';
import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';
import 'sentence_sheet.dart';

/// Kelimeye dokununca açılan anlam penceresi: kök, sözcük türü, telaffuz,
/// anlamlar ve örnek cümleler. Anlamlara ve bir örneğe dokunup seçerek
/// kelimeye kaydedilir; kayıt öğrenme kartıdır ve kitapta aynı kökten
/// bütün kullanımların altı çizilir.
Future<void> showMeaningSheet(
  BuildContext context, {
  required String word,
  String? contextSentence,
  int? bookId,
  int? pageId,
  required String sourceLanguage,
  required String targetLanguage,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  // Odak almasın: okuma ekranındaki seçim kaybolmasın.
  requestFocus: false,
  builder: (_) => looksLikeSentence(word)
      ? SentenceSheet(
          text: word,
          sourceLanguage: sourceLanguage,
          targetLanguage: targetLanguage,
        )
      : MeaningSheet(
          word: word,
          contextSentence: contextSentence,
          bookId: bookId,
          pageId: pageId,
          sourceLanguage: sourceLanguage,
          targetLanguage: targetLanguage,
        ),
);

class MeaningSheet extends ConsumerStatefulWidget {
  const MeaningSheet({
    super.key,
    required this.word,
    this.contextSentence,
    this.bookId,
    this.pageId,
    required this.sourceLanguage,
    required this.targetLanguage,
  });

  final String word;
  final String? contextSentence;
  final int? bookId;
  final int? pageId;
  final String sourceLanguage;
  final String targetLanguage;

  @override
  ConsumerState<MeaningSheet> createState() => _MeaningSheetState();
}

class _MeaningSheetState extends ConsumerState<MeaningSheet> {
  /// Kelimeye kaydedilecek anlamlar ve örnek; dokunarak seçilir.
  final _meanings = <String>[];
  DictExample? _example;
  bool _touched = false;
  int? _loadedCardId;

  /// Gömülü sözlük şimdilik yalnızca bu çift için.
  bool get _supported =>
      widget.sourceLanguage == 'en' && widget.targetLanguage == 'tr';

  void _loadFrom(VocabCard? card, DictResult result) {
    if (card == null || card.id == _loadedCardId || _touched) return;
    _loadedCardId = card.id;
    _meanings
      ..clear()
      ..addAll(card.meaning.split('; ').where((m) => m.isNotEmpty));
    _example = card.exampleSource == null
        ? null
        : DictExample(card.exampleSource!, card.exampleTarget ?? '');
  }

  void _toggleMeaning(String m) => setState(() {
    _touched = true;
    _meanings.contains(m) ? _meanings.remove(m) : _meanings.add(m);
  });

  void _toggleExample(DictExample x) => setState(() {
    _touched = true;
    _example = _example?.source == x.source ? null : x;
  });

  Future<void> _save(DictResult result, VocabCard? card) async {
    final db = ref.read(databaseProvider);
    final meaning = _meanings.isEmpty
        ? cardMeaning(result)
        : _meanings.join('; ');
    if (card == null) {
      await db.addCard(
        CardsCompanion.insert(
          bookId: Value(widget.bookId),
          pageId: Value(widget.pageId),
          surfaceForm: widget.word,
          lemma: result.lemma,
          sourceLanguage: Value(widget.sourceLanguage),
          targetLanguage: Value(widget.targetLanguage),
          meaning: meaning,
          contextSentence: Value(widget.contextSentence),
          exampleSource: Value(_example?.source),
          exampleTarget: Value(_example?.target),
        ),
      );
    } else {
      await db.updateCard(
        card.id,
        CardsCompanion(
          meaning: Value(meaning),
          exampleSource: Value(_example?.source),
          exampleTarget: Value(_example?.target),
        ),
      );
    }
    if (mounted) setState(() => _touched = false);
  }

  /// Anlamı kullanıcı yazar (ya da çeviriden gelen öneriyi düzeltir) ve
  /// uygulamanın sözlüğüne eklenir. Boş bırakılırsa eklenen anlam silinir.
  Future<void> _addMeaning(
    String word,
    UserWord? existing, {
    String? suggestion,
  }) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController(
      text: suggestion ?? existing?.meaning ?? '',
    );
    final text = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(word),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 1,
          maxLines: 4,
          textCapitalization: TextCapitalization.none,
          decoration: InputDecoration(
            labelText: l10n.meaningLabel,
            helperText: l10n.meaningHelper,
            helperMaxLines: 2,
          ),
        ),
        actions: [
          // Daha çok anlam için sözlük sitesi, uygulama içinde.
          TextButton(
            onPressed: () => SystemFiles.openUrl(_webDictionary(word)),
            child: Text(l10n.searchWeb),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, controller.text),
            child: Text(l10n.addToDictionary),
          ),
        ],
      ),
    );
    if (text == null) return;
    final db = ref.read(databaseProvider);
    final meaning = text
        .split(RegExp(r'[;,\n]'))
        .map((m) => m.trim())
        .where((m) => m.isNotEmpty)
        .join('; ');
    if (meaning.isEmpty) {
      if (existing != null) await db.deleteUserWord(existing.id);
      return;
    }
    await db.saveUserWord(
      word,
      meaning,
      source: widget.sourceLanguage,
      target: widget.targetLanguage,
    );
  }

  Uri _webDictionary(String word) =>
      widget.sourceLanguage == 'en' && widget.targetLanguage == 'tr'
      ? Uri.https('tureng.com', '/tr/turkce-ingilizce/$word')
      : Uri.https('translate.google.com', '/', {
          'sl': widget.sourceLanguage,
          'tl': widget.targetLanguage,
          'text': word,
        });

  /// İnternetten çeviri önerisi alır; kullanıcı düzeltip ekler.
  Future<void> _onlineAndAdd(String word) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(SnackBar(content: Text(l10n.searchingOnline)));
    List<String> found;
    try {
      found = await OnlineTranslator().translate(
        word,
        source: widget.sourceLanguage,
        target: widget.targetLanguage,
      );
    } catch (_) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.onlineFailed)));
      return;
    }
    messenger.hideCurrentSnackBar();
    if (!mounted) return;
    if (found.isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.onlineNothing)));
    }
    await _addMeaning(
      word,
      null,
      suggestion: found.isEmpty ? null : found.join(', '),
    );
  }

  /// Apple Çeviri ile (cihazda) anlam önerisi alır; kullanıcı düzeltip ekler.
  Future<void> _translateAndAdd(String word) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final source = widget.sourceLanguage;
    final target = widget.targetLanguage;
    String? translated;
    try {
      translated = await Speech.translate(word, source: source, target: target);
    } on PlatformException catch (e) {
      if (e.code == 'notInstalled') {
        // Dil paketi indirilmemiş: sistem izin penceresini açar.
        final ok = await Speech.prepareTranslation(
          source: source,
          target: target,
        );
        if (ok) {
          try {
            translated = await Speech.translate(
              word,
              source: source,
              target: target,
            );
          } on PlatformException {
            translated = null;
          }
        }
        if (translated == null) {
          messenger.showSnackBar(
            SnackBar(content: Text(l10n.translationNeedsDownload)),
          );
          return;
        }
      } else {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.translationUnavailable)),
        );
        return;
      }
    }
    if (!mounted) return;
    await _addMeaning(word, null, suggestion: translated);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final dict = _supported ? ref.watch(dictionaryProvider) : null;
    final looked = dict?.value?.lookup(widget.word);
    final dictFound = looked != null && !looked.isEmpty;
    final speechCode = languageByCode(widget.sourceLanguage).visionCode;
    // Kullanıcının eklediği anlam, sözlüktekilerin önünde.
    final userWords = ref.watch(userWordsProvider).value ?? const {};
    String key(String w) =>
        '${widget.sourceLanguage}>${widget.targetLanguage}:${w.toLowerCase()}';
    final userWord =
        (dictFound ? userWords[key(looked.lemma)] : null) ??
        userWords[key(widget.word)];
    final DictResult? result = userWord == null
        ? looked
        : DictResult(
            query: widget.word,
            lemma: dictFound ? looked.lemma : userWord.word,
            entries: [
              DictEntry(
                word: dictFound ? looked.lemma : userWord.word,
                pos: userPos,
                meanings: userWord.meaning
                    .split('; ')
                    .where((m) => m.isNotEmpty)
                    .toList(),
              ),
              ...?looked?.entries,
            ],
            examples: looked?.examples ?? const [],
          );
    final found = result != null && !result.isEmpty;
    final card = found
        ? ref
              .watch(
                cardForProvider((
                  lemma: result.lemma,
                  source: widget.sourceLanguage,
                  target: widget.targetLanguage,
                )),
              )
              .value
        : null;
    if (found) _loadFrom(card, result);

    Widget body;
    if (dict != null && dict.isLoading) {
      body = const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    } else if (!found) {
      body = _NotFound(
        word: widget.word,
        unsupported: !_supported,
        onAddMeaning: () => _addMeaning(widget.word.toLowerCase(), null),
        onTranslate: () => _translateAndAdd(widget.word.toLowerCase()),
        onOnline: () => _onlineAndAdd(widget.word.toLowerCase()),
      );
    } else {
      body = _ResultView(
        result: result,
        speechCode: speechCode,
        selectedMeanings: _meanings,
        selectedExample: _example,
        onMeaning: _toggleMeaning,
        onExample: _toggleExample,
        footer: Wrap(
          spacing: 8,
          children: [
            TextButton.icon(
              icon: const Icon(Icons.edit_note),
              label: Text(
                userWord == null ? l10n.addOwnMeaning : l10n.editOwnMeaning,
              ),
              onPressed: () => _addMeaning(result.lemma, userWord),
            ),
            if (userWord == null && _supported)
              TextButton.icon(
                icon: const Icon(Icons.translate),
                label: Text(l10n.appleTranslate),
                onPressed: () => _translateAndAdd(result.lemma),
              ),
            if (userWord == null)
              TextButton.icon(
                icon: const Icon(Icons.public),
                label: Text(l10n.onlineTranslate),
                onPressed: () => _onlineAndAdd(result.lemma),
              ),
          ],
        ),
      );
    }

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      minChildSize: 0.3,
      maxChildSize: 0.92,
      builder: (context, scroll) => Column(
        children: [
          Expanded(
            child: ListView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        result?.lemma ?? widget.word,
                        style: theme.textTheme.headlineMedium,
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: l10n.pronounce,
                      icon: const Icon(Icons.volume_up),
                      onPressed: () => Speech.speak(
                        result?.lemma ?? widget.word,
                        language: speechCode,
                      ),
                    ),
                  ],
                ),
                if (found &&
                    result.lemma.toLowerCase() != widget.word.toLowerCase())
                  Text(
                    l10n.formOf(widget.word, result.lemma),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                if (widget.contextSentence?.isNotEmpty ?? false)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      widget.contextSentence!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                if (card != null)
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.savedMeaning,
                          style: theme.textTheme.labelMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(card.meaning, style: theme.textTheme.titleMedium),
                        if (card.exampleSource != null) ...[
                          const SizedBox(height: 6),
                          Text(card.exampleSource!),
                          if (card.exampleTarget != null)
                            Text(
                              card.exampleTarget!,
                              style: theme.textTheme.bodySmall,
                            ),
                        ],
                      ],
                    ),
                  ),
                if (found)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      l10n.pickMeaningHint,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ),
                body,
              ],
            ),
          ),
          if (found)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: Row(
                  children: [
                    if (card != null)
                      Flexible(
                        child: TextButton(
                          onPressed: () async {
                            await ref
                                .read(databaseProvider)
                                .deleteCard(card.id);
                            setState(() {
                              _loadedCardId = null;
                              _touched = false;
                            });
                          },
                          child: Text(
                            l10n.removeSaved,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: card == null
                            ? FilledButton.icon(
                                icon: const Icon(Icons.bookmark_add_outlined),
                                label: Text(
                                  l10n.saveWord,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                onPressed: () => _save(result, null),
                              )
                            : _touched
                            ? FilledButton.icon(
                                icon: const Icon(Icons.save_outlined),
                                label: Text(
                                  l10n.updateSaved,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                onPressed: () => _save(result, card),
                              )
                            : FilledButton.tonalIcon(
                                onPressed: null,
                                icon: const Icon(Icons.check),
                                label: Text(
                                  l10n.inYourCards,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ResultView extends StatelessWidget {
  const _ResultView({
    required this.result,
    required this.speechCode,
    required this.selectedMeanings,
    required this.selectedExample,
    required this.onMeaning,
    required this.onExample,
    this.footer,
  });

  final Widget? footer;
  final DictResult result;
  final String speechCode;
  final List<String> selectedMeanings;
  final DictExample? selectedExample;
  final ValueChanged<String> onMeaning;
  final ValueChanged<DictExample> onExample;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.outline,
    );
    Widget check(bool on) => Icon(
      on ? Icons.check_circle : Icons.radio_button_unchecked,
      size: 20,
      color: on ? theme.colorScheme.primary : theme.colorScheme.outlineVariant,
    );
    final children = <Widget>[];
    String? lastWord;
    for (final e in result.entries) {
      if (e.word.toLowerCase() != result.lemma.toLowerCase() &&
          e.word != lastWord) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(e.word, style: theme.textTheme.titleLarge),
          ),
        );
      }
      lastWord = e.word;
      children.add(
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  posLabel(l10n, e.pos),
                  style: theme.textTheme.labelMedium,
                ),
              ),
              if (e.ipa != null) ...[
                const SizedBox(width: 8),
                Text('/${e.ipa}/', style: muted),
              ],
            ],
          ),
        ),
      );
      for (final m in e.meanings) {
        children.add(
          InkWell(
            onTap: () => onMeaning(m),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  check(selectedMeanings.contains(m)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(m, style: theme.textTheme.bodyLarge)),
                ],
              ),
            ),
          ),
        );
      }
      if (e.glosses.isNotEmpty) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(e.glosses.join(' · '), style: muted),
          ),
        );
      }
    }
    if (result.examples.isNotEmpty) {
      children
        ..add(const SizedBox(height: 16))
        ..add(Text(l10n.examples, style: theme.textTheme.titleSmall));
      for (final x in result.examples) {
        children.add(
          InkWell(
            onTap: () => onExample(x),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  check(selectedExample?.source == x.source),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(x.source, style: theme.textTheme.bodyMedium),
                        Text(x.target, style: muted),
                      ],
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: l10n.pronounce,
                    icon: const Icon(Icons.volume_up_outlined, size: 20),
                    onPressed: () =>
                        Speech.speak(x.source, language: speechCode),
                  ),
                ],
              ),
            ),
          ),
        );
      }
    }
    if (footer != null) {
      children
        ..add(const SizedBox(height: 8))
        ..add(footer!);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }
}

class _NotFound extends StatelessWidget {
  const _NotFound({
    required this.word,
    required this.unsupported,
    required this.onAddMeaning,
    required this.onTranslate,
    required this.onOnline,
  });

  final String word;
  final bool unsupported;
  final VoidCallback onAddMeaning;
  final VoidCallback onTranslate;
  final VoidCallback onOnline;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(unsupported ? l10n.dictionaryPairMissing : l10n.wordNotFound),
        const SizedBox(height: 12),
        if (!unsupported) ...[
          FilledButton.tonalIcon(
            icon: const Icon(Icons.translate),
            label: Text(l10n.appleTranslate),
            onPressed: onTranslate,
          ),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            icon: const Icon(Icons.public),
            label: Text(l10n.onlineTranslate),
            onPressed: onOnline,
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.edit_note),
            label: Text(l10n.addOwnMeaning),
            onPressed: onAddMeaning,
          ),
          const SizedBox(height: 8),
        ],
        OutlinedButton.icon(
          icon: const Icon(Icons.menu_book_outlined),
          label: Text(l10n.openSystemDictionary),
          onPressed: () => Speech.showSystemDictionary(word),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.systemDictionaryHint,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.outline),
        ),
      ],
    );
  }
}

/// Kartın arka yüzündeki kısa anlam: ilk kayıtların ilk anlamları.
String cardMeaning(DictResult result) {
  final parts = <String>[];
  for (final e in result.entries) {
    for (final m in e.meanings.isNotEmpty ? e.meanings : e.glosses) {
      if (parts.length >= 4) break;
      if (!parts.contains(m)) parts.add(m);
    }
  }
  return parts.join('; ');
}

/// Kullanıcının eklediği anlamın sözcük türü yerine geçen etiketi.
const userPos = 'user';

String posLabel(AppLocalizations l10n, String pos) => switch (pos) {
  userPos => l10n.posUser,
  'noun' => l10n.posNoun,
  'verb' => l10n.posVerb,
  'adj' => l10n.posAdj,
  'adv' => l10n.posAdv,
  'pron' => l10n.posPron,
  'prep' => l10n.posPrep,
  'conj' => l10n.posConj,
  'intj' => l10n.posIntj,
  'det' || 'article' => l10n.posDet,
  'num' => l10n.posNum,
  'name' => l10n.posName,
  'phrase' || 'prep_phrase' => l10n.posPhrase,
  _ => pos,
};
