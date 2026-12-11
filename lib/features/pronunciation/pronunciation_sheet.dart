import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/dictionary/speech.dart';
import '../../core/languages/languages.dart';
import '../../core/pronunciation/pronunciation.dart';
import '../../l10n/app_localizations.dart';

/// Telaffuz alıştırması: metni sesli okursun, konuşma tanıma söyleneni
/// metinle karşılaştırır. Doğru okunan kelimeler yeşil, okunmayan ya da
/// yanlış anlaşılanlar kırmızı olur; kırmızı kelimeye dokununca doğru
/// okunuşu dinlenir.
Future<void> showPronunciationSheet(
  BuildContext context, {
  required String text,
  required String language,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => PronunciationSheet(text: text, language: language),
);

enum _State { idle, listening, done }

class PronunciationSheet extends StatefulWidget {
  const PronunciationSheet({
    super.key,
    required this.text,
    required this.language,
  });

  final String text;

  /// Kitap dili kodu (en, tr...).
  final String language;

  @override
  State<PronunciationSheet> createState() => _PronunciationSheetState();
}

class _PronunciationSheetState extends State<PronunciationSheet> {
  var _state = _State.idle;
  String _heard = '';
  String? _error;
  Timer? _silence;
  final _taps = <TapGestureRecognizer>[];

  late final String _speechCode = languageByCode(widget.language).visionCode;
  late List<SpokenWord> _words = compareSpeech(widget.text, '');

  @override
  void initState() {
    super.initState();
    Pronunciation.onPartial = (t) {
      if (!mounted || _state != _State.listening) return;
      setState(() {
        _heard = t;
        _words = compareSpeech(widget.text, t);
      });
      // Bir süre yeni söz gelmezse dinleme kendiliğinden biter.
      _silence?.cancel();
      _silence = Timer(const Duration(milliseconds: 1800), _stop);
    };
    Pronunciation.onFinal = (t) {
      if (!mounted || _state != _State.listening) return;
      _silence?.cancel();
      setState(() {
        if (t.isNotEmpty) _heard = t;
        _words = compareSpeech(widget.text, _heard);
        _state = _State.done;
      });
    };
  }

  @override
  void dispose() {
    _silence?.cancel();
    for (final t in _taps) {
      t.dispose();
    }
    Pronunciation.onPartial = null;
    Pronunciation.onFinal = null;
    if (_state == _State.listening) Pronunciation.cancel().catchError((_) {});
    super.dispose();
  }

  Future<void> _start() async {
    setState(() {
      _state = _State.listening;
      _heard = '';
      _error = null;
      _words = compareSpeech(widget.text, '');
    });
    _silence?.cancel();
    // Hiç konuşulmazsa da bir süre sonra biter.
    _silence = Timer(const Duration(seconds: 6), _stop);
    try {
      await Pronunciation.start(
        language: _speechCode,
        hints: {for (final w in _words) w.text}.toList(),
      );
    } on PlatformException catch (e) {
      _silence?.cancel();
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      setState(() {
        _state = _State.idle;
        _error = e.code == 'speechDenied' || e.code == 'micDenied'
            ? l10n.micPermissionNeeded
            : l10n.recognitionUnavailable;
      });
    }
  }

  void _stop() {
    _silence?.cancel();
    if (_state != _State.listening) return;
    Pronunciation.stop().catchError((_) {});
  }

  void _speak(String text) =>
      Speech.speak(text, language: _speechCode).catchError((_) {});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final good = dark ? Colors.green.shade300 : Colors.green.shade700;
    final bad = theme.colorScheme.error;
    final done = _state == _State.done;
    final score = speechScore(_words);

    for (final t in _taps) {
      t.dispose();
    }
    _taps.clear();
    final spans = <InlineSpan>[];
    var at = 0;
    for (final w in _words) {
      if (w.start > at) {
        spans.add(TextSpan(text: widget.text.substring(at, w.start)));
      }
      final missed = done && !w.matched;
      final tap = missed
          ? (TapGestureRecognizer()..onTap = () => _speak(w.text))
          : null;
      if (tap != null) _taps.add(tap);
      spans.add(
        TextSpan(
          text: w.text,
          recognizer: tap,
          style: TextStyle(
            color: w.matched ? good : (missed ? bad : null),
            fontWeight: w.matched || missed ? FontWeight.w600 : null,
            decoration: missed ? TextDecoration.underline : null,
            decorationColor: bad,
          ),
        ),
      );
      at = w.end;
    }
    if (at < widget.text.length) {
      spans.add(TextSpan(text: widget.text.substring(at)));
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.pronunciationPractice, style: theme.textTheme.titleLarge),
            const SizedBox(height: 16),
            Text.rich(
              TextSpan(children: spans),
              key: const ValueKey('practice_text'),
              style: theme.textTheme.titleLarge?.copyWith(height: 1.4),
            ),
            const SizedBox(height: 12),
            if (_heard.isNotEmpty)
              Text(
                l10n.heardText(_heard),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontStyle: FontStyle.italic,
                ),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error!, style: TextStyle(color: bad)),
              ),
            if (done) ...[
              const SizedBox(height: 12),
              Text(
                l10n.scoreCorrect((score * 100).round()),
                key: const ValueKey('practice_score'),
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: score >= 0.9 ? good : null,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                score >= 0.9
                    ? l10n.scoreGreat
                    : score >= 0.6
                    ? l10n.scoreGood
                    : l10n.scoreRetry,
                style: theme.textTheme.bodyMedium,
              ),
            ],
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: _state == _State.listening
                      ? null
                      : () => _speak(widget.text),
                  icon: const Icon(Icons.volume_up),
                  label: Text(l10n.listen),
                ),
                const SizedBox(width: 16),
                FilledButton.icon(
                  key: const ValueKey('practice_mic'),
                  style: _state == _State.listening
                      ? FilledButton.styleFrom(backgroundColor: bad)
                      : null,
                  onPressed: _state == _State.listening ? _stop : _start,
                  icon: Icon(
                    _state == _State.listening ? Icons.stop : Icons.mic,
                  ),
                  label: Text(
                    _state == _State.listening
                        ? l10n.listeningNow
                        : done
                        ? l10n.tryAgain
                        : l10n.speakNow,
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
