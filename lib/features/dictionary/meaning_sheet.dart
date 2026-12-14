import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/dictionary/dictionary.dart';
import '../../core/dictionary/meanings.dart';
import '../../core/dictionary/online_translate.dart';
import '../../core/files/system_files.dart';
import '../../core/dictionary/speech.dart';
import '../../core/languages/languages.dart';
import '../../core/providers.dart';
import '../../core/settings/app_settings.dart';
import '../cards/card_answer.dart';
import '../pronunciation/pronunciation_sheet.dart';
import '../../l10n/app_localizations.dart';
import 'sentence_sheet.dart';
import 'translate_flow.dart';

/// Kelimeye dokununca açılan anlam penceresi: kök, sözcük türü, telaffuz,
/// anlamlar ve örnek cümleler. Anlamlara ve bir örneğe dokunup seçerek
/// kelimeye kaydedilir; kayıt öğrenme kartıdır ve kitapta aynı kökten
/// bütün kullanımların altı çizilir. Kullanıcı istediği kadar anlam ekler
/// (yazarak, cihazda ya da internetten çevirerek), düzenler ve siler.
Future<void> showMeaningSheet(
  BuildContext context, {
  required String word,
  String? contextSentence,
  int? bookId,
  int? pageId,
  required String sourceLanguage,
  required String targetLanguage,
  VoidCallback? onCorrect,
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
          onCorrect: onCorrect,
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
    this.onCorrect,
  });

  final String word;
  final String? contextSentence;
  final int? bookId;
  final int? pageId;
  final String sourceLanguage;
  final String targetLanguage;

  /// Kelime sayfada yanlışsa: pencere kapanır, yerinde düzeltilir.
  final VoidCallback? onCorrect;

  @override
  ConsumerState<MeaningSheet> createState() => _MeaningSheetState();
}

class _MeaningSheetState extends ConsumerState<MeaningSheet> {
  /// Kelimeye kaydedilecek anlamlar ve örnek; dokunarak seçilir.
  final _meanings = <String>[];
  DictExample? _example;
  bool _touched = false;
  int? _loadedCardId;

  /// Kartın ipucu (kullanıcı yazar).
  String? _hint;

  /// Kullanıcının eklediği anlamlar ve hangi kelimeye yazıldıkları.
  List<String> _own = const [];
  String _ownWord = '';

  /// Çeviri aranıyor; sonucu ya da hatası pencerenin içinde gösterilir
  /// (alttaki bildirim çubuğu pencerenin arkasında kalır).
  bool _busy = false;
  String? _notice;

  /// Son silinen anlam, geri almak için (kalan liste, seçili miydi).
  (String, List<String>, bool)? _removed;
  ScrollController? _scroll;

  /// Gömülü sözlük şimdilik yalnızca bu çift için.
  bool get _supported =>
      widget.sourceLanguage == 'en' && widget.targetLanguage == 'tr';

  void _loadFrom(VocabCard? card) {
    if (card == null || card.id == _loadedCardId || _touched) return;
    _loadedCardId = card.id;
    _meanings
      ..clear()
      ..addAll(splitMeanings(card.meaning));
    _example = card.exampleSource == null
        ? null
        : DictExample(card.exampleSource!, card.exampleTarget ?? '');
    _hint = card.hint;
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
    // Kartta önce kullanıcının ekledikleri, sonra seçtiği diğer anlamlar.
    final meaning = _meanings.isEmpty
        ? cardMeaning(result)
        : [
            ..._own.where(_meanings.contains),
            ..._meanings.where((m) => !_own.contains(m)),
          ].join('; ');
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
          hint: Value(_hint),
        ),
      );
    } else {
      // Cümlesi olmayan eski karta bu sayfadaki cümle eklenir.
      final addSentence = _missingSentence(card);
      await db.updateCard(
        card.id,
        CardsCompanion(
          meaning: Value(meaning),
          exampleSource: Value(_example?.source),
          exampleTarget: Value(_example?.target),
          hint: Value(_hint),
          contextSentence: addSentence
              ? Value(widget.contextSentence)
              : const Value.absent(),
          surfaceForm: addSentence ? Value(widget.word) : const Value.absent(),
          bookId: addSentence ? Value(widget.bookId) : const Value.absent(),
          pageId: addSentence ? Value(widget.pageId) : const Value.absent(),
        ),
      );
    }
    if (mounted) setState(() => _touched = false);
  }

  bool _missingSentence(VocabCard card) =>
      (card.contextSentence ?? '').isEmpty &&
      (widget.contextSentence ?? '').isNotEmpty;

  Future<String?> _askText({
    required String title,
    required String label,
    required String action,
    String text = '',
    String? helper,
    String? webWord,
  }) {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController(text: text);
    return showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 1,
          maxLines: 4,
          textCapitalization: TextCapitalization.none,
          decoration: InputDecoration(
            labelText: label,
            helperText: helper,
            helperMaxLines: 3,
          ),
        ),
        actions: [
          // Daha çok anlam için sözlük sitesi, uygulama içinde.
          if (webWord != null && ref.read(settingsProvider).internetFeatures)
            TextButton(
              onPressed: () => SystemFiles.openUrl(_webDictionary(webWord)),
              child: Text(l10n.searchWeb),
            ),
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, controller.text),
            child: Text(action),
          ),
        ],
      ),
    );
  }

  Future<void> _storeOwn(List<String> meanings) => ref
      .read(databaseProvider)
      .setUserMeanings(
        _ownWord,
        meanings,
        source: widget.sourceLanguage,
        target: widget.targetLanguage,
      );

  /// Anlamı kullanıcı yazar ya da çeviriden gelen öneriyi düzeltir.
  /// Öncekilerin yanına eklenir ve kart için seçili gelir. Sözlükte zaten
  /// varsa ikinci kez eklenmez, o seçilir.
  Future<void> _addMeaning(
    List<String> dictionaryMeanings, {
    String suggestion = '',
  }) async {
    final l10n = AppLocalizations.of(context);
    final text = await _askText(
      title: _ownWord,
      label: l10n.meaningLabel,
      helper: l10n.meaningHelper,
      action: l10n.addToDictionary,
      text: suggestion,
      webWord: _ownWord,
    );
    if (text == null || !mounted) return;
    final typed = parseTypedMeanings(text);
    if (typed.isEmpty) return;
    final known = {
      for (final m in [..._own, ...dictionaryMeanings]) meaningKey(m): m,
    };
    final fresh = mergeMeanings(const [], [
      for (final m in typed)
        if (!known.containsKey(meaningKey(m))) m,
    ]);
    if (fresh.isNotEmpty) await _storeOwn([..._own, ...fresh]);
    if (!mounted) return;
    setState(() {
      _touched = true;
      _removed = null;
      for (final m in typed) {
        final shown = known[meaningKey(m)] ?? m;
        if (!_meanings.contains(shown)) _meanings.add(shown);
      }
    });
    // Eklenenler en üstte: görünsün.
    final scroll = _scroll;
    if (fresh.isNotEmpty && scroll != null && scroll.hasClients) {
      await scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _editMeaning(String old) async {
    final l10n = AppLocalizations.of(context);
    final text = await _askText(
      title: _ownWord,
      label: l10n.meaningLabel,
      helper: l10n.meaningHelper,
      action: l10n.save,
      text: old,
      webWord: _ownWord,
    );
    if (text == null || !mounted) return;
    final typed = parseTypedMeanings(text);
    if (typed.isEmpty) return _removeMeaning(old);
    final at = _own.indexOf(old);
    if (at < 0 || (typed.length == 1 && typed.single == old)) return;
    await _storeOwn(
      mergeMeanings(const [], [
        ..._own.take(at),
        ...typed,
        ..._own.skip(at + 1),
      ]),
    );
    if (!mounted) return;
    setState(() {
      _removed = null;
      final i = _meanings.indexOf(old);
      if (i < 0) return;
      _touched = true;
      _meanings
        ..removeAt(i)
        ..insertAll(i, typed.where((m) => !_meanings.contains(m)).toList());
    });
  }

  Future<void> _removeMeaning(String m) async {
    final before = _own;
    final selected = _meanings.contains(m);
    await _storeOwn([..._own]..remove(m));
    if (!mounted) return;
    setState(() {
      _removed = (m, before, selected);
      _notice = null;
      if (selected) {
        _touched = true;
        _meanings.remove(m);
      }
    });
  }

  Future<void> _undoRemove() async {
    final (m, before, selected) = _removed!;
    await _storeOwn(before);
    if (!mounted) return;
    setState(() {
      _removed = null;
      if (selected && !_meanings.contains(m)) _meanings.add(m);
    });
  }

  Future<void> _editHint(String word) async {
    final l10n = AppLocalizations.of(context);
    final text = await _askText(
      title: word,
      label: l10n.yourHint,
      helper: l10n.hintHelper,
      action: l10n.save,
      text: _hint ?? '',
    );
    if (text == null || !mounted) return;
    setState(() {
      _touched = true;
      _hint = text.trim().isEmpty ? null : text.trim();
    });
  }

  Uri _webDictionary(String word) => webDictionaryUri(
    word,
    source: widget.sourceLanguage,
    target: widget.targetLanguage,
  );

  /// İnternetten çeviri önerisi alır; kullanıcı düzeltip ekler.
  Future<void> _onlineAndAdd(List<String> dictionaryMeanings) async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _notice = null;
      _removed = null;
    });
    List<String> found = const [];
    String? notice;
    try {
      found = await OnlineTranslator().translate(
        _ownWord,
        source: widget.sourceLanguage,
        target: widget.targetLanguage,
      );
      if (found.isEmpty) notice = l10n.onlineNothing;
    } catch (_) {
      notice = l10n.onlineFailed;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _notice = notice;
    });
    if (found.isEmpty) return;
    await _addMeaning(dictionaryMeanings, suggestion: found.join(', '));
  }

  /// Cihazda (Apple Çeviri, olmazsa ML Kit) anlam önerisi alır; kullanıcı
  /// düzeltip ekler.
  Future<void> _translateAndAdd(List<String> dictionaryMeanings) async {
    setState(() {
      _busy = true;
      _notice = null;
      _removed = null;
    });
    String? translated;
    try {
      translated = await translateOnDevice(
        context,
        _ownWord,
        source: widget.sourceLanguage,
        target: widget.targetLanguage,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted || translated == null) return;
    await _addMeaning(dictionaryMeanings, suggestion: translated);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final online = ref.watch(
      settingsProvider.select((s) => s.internetFeatures),
    );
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
    _own = splitMeanings(userWord?.meaning ?? '');
    _ownWord =
        userWord?.word ??
        (dictFound ? looked.lemma : widget.word).toLowerCase();
    final dictMeanings = [...?looked?.entries.expand((e) => e.meanings)];
    final DictResult? result = userWord == null
        ? looked
        : DictResult(
            query: widget.word,
            lemma: dictFound ? looked.lemma : userWord.word,
            entries: [
              DictEntry(
                word: dictFound ? looked.lemma : userWord.word,
                pos: userPos,
                meanings: _own,
              ),
              ...?looked?.entries,
            ],
            examples: looked?.examples ?? const [],
          );
    final found = result != null && !result.isEmpty;
    final card = ref
        .watch(
          cardForProvider((
            lemma: found ? result.lemma : _ownWord,
            source: widget.sourceLanguage,
            target: widget.targetLanguage,
          )),
        )
        .value;
    _loadFrom(card);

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
        busy: _busy,
        onAddMeaning: () => _addMeaning(dictMeanings),
        onTranslate: () => _translateAndAdd(dictMeanings),
        onOnline: online ? () => _onlineAndAdd(dictMeanings) : null,
      );
    } else {
      body = _ResultView(
        result: result,
        speechCode: speechCode,
        selectedMeanings: _meanings,
        selectedExample: _example,
        onMeaning: _toggleMeaning,
        onExample: _toggleExample,
        onEditOwn: _busy ? null : _editMeaning,
        onRemoveOwn: _busy ? null : _removeMeaning,
        footer: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.addMeaning, style: theme.textTheme.titleSmall),
            // Hep açık: istendiği kadar anlam eklenir.
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  icon: const Icon(Icons.edit_note),
                  label: Text(l10n.addOwnMeaning),
                  onPressed: _busy ? null : () => _addMeaning(dictMeanings),
                ),
                if (_supported)
                  TextButton.icon(
                    icon: const Icon(Icons.translate),
                    label: Text(l10n.translateOnDevice),
                    onPressed: _busy
                        ? null
                        : () => _translateAndAdd(dictMeanings),
                  ),
                if (online)
                  TextButton.icon(
                    icon: const Icon(Icons.public),
                    label: Text(l10n.translateOnline),
                    onPressed: _busy ? null : () => _onlineAndAdd(dictMeanings),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(l10n.yourHint, style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            InkWell(
              key: const ValueKey('hint_row'),
              borderRadius: BorderRadius.circular(8),
              onTap: () => _editHint(result.lemma),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: CardHint(hint: _hint ?? l10n.addHint),
              ),
            ),
          ],
        ),
      );
    }
    final removed = _removed;
    // Çeviri durumu ve silineni geri alma: düğmelerin hemen üstünde, hep
    // görünen yerde.
    final status = _busy
        ? Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LinearProgressIndicator(),
                const SizedBox(height: 6),
                Text(l10n.translating, style: theme.textTheme.bodySmall),
              ],
            ),
          )
        : removed != null
        ? Row(
            children: [
              Expanded(
                child: Text(
                  l10n.meaningRemoved(removed.$1),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton(
                key: const ValueKey('undo_remove_meaning'),
                onPressed: _undoRemove,
                child: Text(l10n.undo),
              ),
            ],
          )
        : _notice != null
        ? Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(_notice!),
          )
        : null;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      minChildSize: 0.3,
      maxChildSize: 0.92,
      builder: (context, scroll) {
        _scroll = scroll;
        return Column(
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
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        key: const ValueKey('practice_word'),
                        tooltip: l10n.practicePronunciation,
                        icon: const Icon(Icons.mic_none),
                        onPressed: () => showPronunciationSheet(
                          context,
                          text: widget.word,
                          language: widget.sourceLanguage,
                        ),
                      ),
                      if (widget.onCorrect != null) ...[
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                          key: const ValueKey('correct_word'),
                          tooltip: l10n.correctText,
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () {
                            widget.onCorrect!();
                            Navigator.pop(context);
                          },
                        ),
                      ],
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
                          CardAnswer(card: card),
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
            if (status != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: status,
              ),
            if (found || card != null)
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
                          child: !found
                              ? const SizedBox.shrink()
                              : card == null
                              ? FilledButton.icon(
                                  icon: const Icon(Icons.library_add_outlined),
                                  label: Text(
                                    l10n.saveWord,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  onPressed: () => _save(result, null),
                                )
                              : _touched || _missingSentence(card)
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
        );
      },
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
    this.onEditOwn,
    this.onRemoveOwn,
    this.footer,
  });

  final Widget? footer;
  final DictResult result;
  final String speechCode;
  final List<String> selectedMeanings;
  final DictExample? selectedExample;
  final ValueChanged<String> onMeaning;
  final ValueChanged<DictExample> onExample;

  /// Kullanıcının eklediği anlamın yanındaki düzenle ve sil düğmeleri.
  final ValueChanged<String>? onEditOwn;
  final ValueChanged<String>? onRemoveOwn;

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
              padding: EdgeInsets.symmetric(vertical: e.pos == userPos ? 0 : 5),
              child: Row(
                crossAxisAlignment: e.pos == userPos
                    ? CrossAxisAlignment.center
                    : CrossAxisAlignment.start,
                children: [
                  check(selectedMeanings.contains(m)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(m, style: theme.textTheme.bodyLarge)),
                  if (e.pos == userPos) ...[
                    IconButton(
                      key: ValueKey('edit_own_$m'),
                      visualDensity: VisualDensity.compact,
                      style: IconButton.styleFrom(
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      tooltip: l10n.edit,
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      onPressed: onEditOwn == null ? null : () => onEditOwn!(m),
                    ),
                    IconButton(
                      key: ValueKey('remove_own_$m'),
                      visualDensity: VisualDensity.compact,
                      style: IconButton.styleFrom(
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      tooltip: l10n.delete,
                      icon: const Icon(Icons.delete_outline, size: 20),
                      onPressed: onRemoveOwn == null
                          ? null
                          : () => onRemoveOwn!(m),
                    ),
                  ],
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
    required this.busy,
    required this.onAddMeaning,
    required this.onTranslate,
    this.onOnline,
  });

  final String word;
  final bool unsupported;
  final bool busy;
  final VoidCallback onAddMeaning;
  final VoidCallback onTranslate;

  /// null: internet özellikleri kapalı, düğme gösterilmez.
  final VoidCallback? onOnline;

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
            label: Text(l10n.translateOnDevice),
            onPressed: busy ? null : onTranslate,
          ),
          const SizedBox(height: 8),
          if (onOnline != null) ...[
            FilledButton.tonalIcon(
              icon: const Icon(Icons.public),
              label: Text(l10n.translateOnline),
              onPressed: busy ? null : onOnline,
            ),
            const SizedBox(height: 8),
          ],
          OutlinedButton.icon(
            icon: const Icon(Icons.edit_note),
            label: Text(l10n.addOwnMeaning),
            onPressed: busy ? null : onAddMeaning,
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
