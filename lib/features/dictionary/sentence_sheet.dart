import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/dictionary/online_translate.dart';
import '../../core/dictionary/speech.dart';
import '../../core/languages/languages.dart';
import '../pronunciation/pronunciation_sheet.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/internet_only.dart';

/// Seçim bir cümle gibi mi (sözlükte aranacak kelime ya da deyim değil)?
bool looksLikeSentence(String text) =>
    text.trim().split(RegExp(r'\s+')).length >= 5 ||
    RegExp(r'[.!?;:]\s').hasMatch(text.trim());

/// Seçilen cümlenin çevirisi. Önce cihazdaki Apple Çeviri denenir;
/// "İnternetten çevir" yalnızca kullanıcı isteyince çalışır.
class SentenceSheet extends StatefulWidget {
  const SentenceSheet({
    super.key,
    required this.text,
    required this.sourceLanguage,
    required this.targetLanguage,
  });

  final String text;
  final String sourceLanguage;
  final String targetLanguage;

  @override
  State<SentenceSheet> createState() => _SentenceSheetState();
}

enum _Status { working, done, needsDownload, unavailable, failed }

class _SentenceSheetState extends State<SentenceSheet> {
  String? _translation;
  _Status _status = _Status.working;
  bool _online = false;

  @override
  void initState() {
    super.initState();
    _apple();
  }

  Future<void> _apple() async {
    setState(() => _status = _Status.working);
    try {
      final t = await Speech.translate(
        widget.text,
        source: widget.sourceLanguage,
        target: widget.targetLanguage,
      );
      _set(t, online: false);
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(
        () => _status = e.code == 'notInstalled'
            ? _Status.needsDownload
            : _Status.unavailable,
      );
    } on MissingPluginException {
      if (mounted) setState(() => _status = _Status.unavailable);
    }
  }

  Future<void> _download() async {
    final ok = await Speech.prepareTranslation(
      source: widget.sourceLanguage,
      target: widget.targetLanguage,
    );
    if (ok) await _apple();
  }

  Future<void> _fromInternet() async {
    setState(() => _status = _Status.working);
    try {
      final t = await OnlineTranslator().translateText(
        widget.text,
        source: widget.sourceLanguage,
        target: widget.targetLanguage,
      );
      _set(t, online: true);
    } catch (_) {
      if (mounted) setState(() => _status = _Status.failed);
    }
  }

  void _set(String? t, {required bool online}) {
    if (!mounted) return;
    setState(() {
      _translation = t;
      _online = online;
      _status = t == null ? _Status.failed : _Status.done;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.outline,
    );
    final speech = languageByCode(widget.sourceLanguage).visionCode;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    widget.text,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: l10n.pronounce,
                  icon: const Icon(Icons.volume_up),
                  onPressed: () => Speech.speak(widget.text, language: speech),
                ),
                IconButton(
                  key: const ValueKey('practice_sentence'),
                  tooltip: l10n.practicePronunciation,
                  icon: const Icon(Icons.mic_none),
                  onPressed: () => showPronunciationSheet(
                    context,
                    text: widget.text,
                    language: widget.sourceLanguage,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(l10n.translation, style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            switch (_status) {
              _Status.working => const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              ),
              _Status.done => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SelectableText(
                    _translation!,
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _online ? l10n.translatedOnline : l10n.translatedOnDevice,
                    style: muted,
                  ),
                ],
              ),
              _Status.needsDownload => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.translationNeedsDownloadShort),
                  TextButton.icon(
                    icon: const Icon(Icons.download),
                    label: Text(l10n.downloadLanguage),
                    onPressed: _download,
                  ),
                ],
              ),
              _Status.unavailable => Text(l10n.translationUnavailable),
              _Status.failed => Text(l10n.onlineFailed),
            },
            const SizedBox(height: 16),
            Row(
              children: [
                if (_status == _Status.done)
                  TextButton.icon(
                    icon: const Icon(Icons.copy),
                    label: Text(l10n.copy),
                    onPressed: () =>
                        Clipboard.setData(ClipboardData(text: _translation!)),
                  ),
                const Spacer(),
                if (!_online && _status != _Status.working)
                  InternetOnly(
                    child: FilledButton.tonalIcon(
                      icon: const Icon(Icons.public),
                      label: Text(l10n.translateOnline),
                      onPressed: _fromInternet,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
