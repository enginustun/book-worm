import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/dictionary/meanings.dart';
import '../../l10n/app_localizations.dart';
import 'card_list.dart' show sentenceWithWord;

/// Kartın cevabı, her yerde aynı sırayla: asıl anlam, kitaptaki cümle,
/// seçilen diğer anlamlar (alt alta), örnek cümle ve kullanıcının ipucu.
/// Aralarında boşluk vardır; olmayan bölüm atlanır.
class CardAnswer extends StatelessWidget {
  const CardAnswer({
    super.key,
    required this.card,
    this.centered = false,
    this.showMeaning = true,
  });

  final VocabCard card;

  /// Çalışma kartındaki gibi ortalı ve büyük.
  final bool centered;

  /// Anlamdan kelime sorulurken anlamlar zaten soruda görünür.
  final bool showMeaning;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final align = centered ? TextAlign.center : TextAlign.start;
    final meanings = splitMeanings(card.meaning);
    final sections = <Widget>[
      if (showMeaning && meanings.isNotEmpty)
        Text(
          meanings.first,
          key: const ValueKey('answer_main'),
          textAlign: align,
          style: centered ? text.headlineSmall : text.titleMedium,
        ),
      if (card.contextSentence?.isNotEmpty ?? false)
        Text.rich(
          sentenceWithWord(
            card.contextSentence!,
            card.surfaceForm,
            (centered ? text.titleMedium : text.bodyMedium)?.copyWith(
              fontStyle: FontStyle.italic,
            ),
          ),
          key: const ValueKey('answer_sentence'),
          textAlign: align,
        ),
      if (showMeaning && meanings.length > 1)
        OtherMeanings(meanings: meanings.skip(1), centered: centered),
      if (card.exampleSource != null)
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              card.exampleSource!,
              textAlign: align,
              style: centered ? text.bodyLarge : text.bodyMedium,
            ),
            if (card.exampleTarget != null)
              Text(
                card.exampleTarget!,
                textAlign: align,
                style: text.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      if (card.hint?.isNotEmpty ?? false)
        CardHint(hint: card.hint!, centered: centered),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < sections.length; i++) ...[
          if (i > 0) SizedBox(height: centered ? 20 : 12),
          sections[i],
        ],
      ],
    );
  }
}

/// Asıl anlamın dışındakiler, her biri kendi satırında.
class OtherMeanings extends StatelessWidget {
  const OtherMeanings({
    super.key,
    required this.meanings,
    this.centered = false,
  });

  final Iterable<String> meanings;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final m in meanings)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Text(
              m,
              textAlign: centered ? TextAlign.center : TextAlign.start,
              style: centered ? text.titleMedium : text.bodyLarge,
            ),
          ),
      ],
    );
  }
}

/// Kullanıcının kendi ipucu, ampul simgesiyle.
class CardHint extends StatelessWidget {
  const CardHint({super.key, required this.hint, this.centered = false});

  final String hint;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: centered
          ? MainAxisAlignment.center
          : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.lightbulb_outline,
          size: 20,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(width: 8),
        Flexible(child: Text(hint, style: theme.textTheme.bodyMedium)),
      ],
    );
  }
}

/// Sorudayken ipucu: önce düğme, dokununca yazı. Kart değişince yeniden
/// gizlenmesi için [key] karta göre verilir.
class HintReveal extends StatefulWidget {
  const HintReveal({super.key, required this.hint});

  final String hint;

  @override
  State<HintReveal> createState() => _HintRevealState();
}

class _HintRevealState extends State<HintReveal> {
  bool _open = false;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20),
    child: _open
        ? CardHint(hint: widget.hint, centered: true)
        : Center(
            child: TextButton.icon(
              key: const ValueKey('show_hint'),
              icon: const Icon(Icons.lightbulb_outline),
              label: Text(AppLocalizations.of(context).showHint),
              onPressed: () => setState(() => _open = true),
            ),
          ),
  );
}
