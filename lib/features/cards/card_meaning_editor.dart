import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/dictionary/meanings.dart';
import '../../core/dictionary/online_translate.dart';
import '../../core/files/system_files.dart';
import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/internet_only.dart';
import '../dictionary/translate_flow.dart';

/// Kartın anlamını düzenleme: cihazda çeviri (Apple, yedek ML Kit),
/// internetten öneri ya da web sözlüğü. Önerilere dokununca anlamın başına
/// eklenir. Kaydedilince kart güncellenir; seçilen çeviriler istenirse
/// kullanıcı sözlüğüne de eklenir (okurken de görünsün diye).
/// Kaydedilen kart döner; vazgeçilirse null.
Future<VocabCard?> editCardMeaning(
  BuildContext context,
  WidgetRef ref,
  VocabCard card,
) async {
  final result =
      await showModalBottomSheet<(String, String, List<String>, bool)>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (sheet) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheet).bottom,
          ),
          child: _CardMeaningEditor(card: card),
        ),
      );
  if (result == null) return null;
  final (text, hintText, picked, addToDictionary) = result;
  final meaning = text.trim();
  if (meaning.isEmpty) return null;
  final hint = hintText.trim().isEmpty ? null : hintText.trim();
  final db = ref.read(databaseProvider);
  await db.updateCard(
    card.id,
    CardsCompanion(meaning: Value(meaning), hint: Value(hint)),
  );
  if (addToDictionary && picked.isNotEmpty) {
    await db.addUserMeanings(
      card.lemma,
      picked,
      source: card.sourceLanguage,
      target: card.targetLanguage,
    );
  }
  return card.copyWith(meaning: meaning, hint: Value(hint));
}

class _CardMeaningEditor extends StatefulWidget {
  const _CardMeaningEditor({required this.card});

  final VocabCard card;

  @override
  State<_CardMeaningEditor> createState() => _CardMeaningEditorState();
}

class _CardMeaningEditorState extends State<_CardMeaningEditor> {
  late final _controller = TextEditingController(text: widget.card.meaning);
  late final _hint = TextEditingController(text: widget.card.hint ?? '');
  final _suggestions = <String>[];
  final _picked = <String>[];
  bool _busy = false;
  bool _addToDictionary = true;

  VocabCard get card => widget.card;

  @override
  void dispose() {
    _controller.dispose();
    _hint.dispose();
    super.dispose();
  }

  void _addSuggestions(Iterable<String> found) => setState(() {
    for (final f in found) {
      // Virgülle bölünen çevirilerde de baş harf küçük.
      final c = lowercaseFirst(f.trim(), language: card.targetLanguage);
      if (c.isNotEmpty && !_suggestions.contains(c)) _suggestions.add(c);
    }
  });

  Future<void> _run(Future<void> Function() job) async {
    setState(() => _busy = true);
    try {
      await job();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _onDevice() => _run(() async {
    final t = await translateOnDevice(
      context,
      card.lemma,
      source: card.sourceLanguage,
      target: card.targetLanguage,
    );
    if (t != null) _addSuggestions(t.split(RegExp(r'[;,]')));
  });

  Future<void> _online() => _run(() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final found = await OnlineTranslator().translate(
        card.lemma,
        source: card.sourceLanguage,
        target: card.targetLanguage,
      );
      if (found.isEmpty) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.onlineNothing)));
      }
      _addSuggestions(found);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.onlineFailed)));
    }
  });

  /// Öneriyi anlamın başına ekler (zaten varsa dokunmaz).
  void _use(String s) {
    final parts = _controller.text
        .split(RegExp(r';\s*'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.contains(s)) return;
    setState(() {
      _picked.add(s);
      _controller.text = [s, ...parts].join('; ');
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(card.lemma, style: theme.textTheme.headlineSmall),
            Text(
              l10n.cardMeaningTitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  key: const ValueKey('card_translate_device'),
                  icon: const Icon(Icons.translate),
                  label: Text(l10n.translateOnDevice),
                  onPressed: _busy ? null : _onDevice,
                ),
                InternetOnly(
                  child: OutlinedButton.icon(
                    key: const ValueKey('card_translate_online'),
                    icon: const Icon(Icons.public),
                    label: Text(l10n.translateOnline),
                    onPressed: _busy ? null : _online,
                  ),
                ),
                InternetOnly(
                  child: TextButton.icon(
                    icon: const Icon(Icons.open_in_new),
                    label: Text(l10n.searchWeb),
                    onPressed: () => SystemFiles.openUrl(
                      webDictionaryUri(
                        card.lemma,
                        source: card.sourceLanguage,
                        target: card.targetLanguage,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (_busy) ...[
              const SizedBox(height: 8),
              const LinearProgressIndicator(),
            ],
            if (_suggestions.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final s in _suggestions)
                    ActionChip(
                      avatar: Icon(
                        _picked.contains(s) ? Icons.check : Icons.add,
                        size: 18,
                      ),
                      label: Text(s),
                      onPressed: () => _use(s),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(l10n.cardMeaningHelp, style: theme.textTheme.bodySmall),
            ],
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('card_meaning_field'),
              controller: _controller,
              minLines: 2,
              maxLines: 6,
              decoration: InputDecoration(
                labelText: l10n.meaningLabel,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('card_hint_field'),
              controller: _hint,
              minLines: 1,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: l10n.yourHint,
                helperText: l10n.hintHelper,
                helperMaxLines: 2,
                border: const OutlineInputBorder(),
              ),
            ),
            if (_picked.isNotEmpty)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _addToDictionary,
                title: Text(l10n.alsoAddToDictionary),
                onChanged: (v) => setState(() => _addToDictionary = v ?? true),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l10n.cancel),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  key: const ValueKey('card_meaning_save'),
                  onPressed: () => Navigator.pop(context, (
                    _controller.text,
                    _hint.text,
                    List<String>.of(_picked),
                    _addToDictionary,
                  )),
                  child: Text(l10n.save),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
