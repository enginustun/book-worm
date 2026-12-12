import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../core/srs/sm2.dart';
import '../../core/theme/app_mood.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/confetti.dart';
import 'card_answer.dart';
import 'card_list.dart';
import 'study_screen.dart' show ComboBadge;
import 'study_session.dart';
import 'swipe_deck.dart';

/// Hızlı tur süresi.
const quickRoundLength = Duration(seconds: 60);

/// Hızlı tur: 60 saniyede olabildiğince çok kart. Yalnız tekrarı gelmiş
/// kartlar sorulur ve her cevap SM-2 ile kaydedilir (çalışma ekranındaki
/// gibi), böylece takvim bozulmaz. Bilinemeyen kart sıranın sonuna gider.
/// Üstte geri sayım halkası; süre bitince ya da kartlar tükenince skor
/// (kart, en uzun kombo, isabet) ve "Tekrar".
class QuickRoundScreen extends ConsumerStatefulWidget {
  const QuickRoundScreen({super.key, this.bookId});

  final int? bookId;

  @override
  ConsumerState<QuickRoundScreen> createState() => _QuickRoundScreenState();
}

class _QuickRoundScreenState extends ConsumerState<QuickRoundScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock =
      AnimationController(vsync: this, duration: quickRoundLength)
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) _finish();
        });

  List<VocabCard>? _queue;
  var _session = StudySession();
  bool _revealed = false;
  bool _finished = false;

  /// Kaçıncı gösterim: aynı kart yeniden sorulunca yeni bir kart sayılsın.
  int _shown = 0;
  var _swipeKey = GlobalKey<SwipeCardState>();
  final _flipKey = GlobalKey<FlipCardState>();

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final cards = await ref
        .read(databaseProvider)
        .dueCards(bookId: widget.bookId);
    if (!mounted) return;
    setState(() {
      _queue = cards;
      _session = StudySession();
      _revealed = false;
      _finished = cards.isEmpty;
      _shown++;
      _swipeKey = GlobalKey<SwipeCardState>();
    });
    _clock.value = 0;
    if (cards.isNotEmpty) _clock.forward();
  }

  void _finish() {
    if (_finished || !mounted) return;
    _clock.stop();
    HapticFeedback.mediumImpact();
    setState(() => _finished = true);
  }

  void _reveal() {
    if (_revealed || _finished) return;
    final flip = _flipKey.currentState;
    if (flip == null) {
      setState(() => _revealed = true);
    } else {
      flip.flip(() => setState(() => _revealed = true));
    }
  }

  void _grade(ReviewGrade grade) {
    final swipe = _swipeKey.currentState;
    if (swipe == null) {
      _answer(grade);
    } else {
      swipe.swipe(SwipeDirection.of(grade));
    }
  }

  /// Çalışma ekranındaki cevapla aynı: SM-2 ile kaydedilir; bilinemeyen
  /// kart güncel durumuyla sıranın sonuna eklenir.
  Future<void> _answer(ReviewGrade grade) async {
    if (_finished) return;
    final queue = _queue!;
    final card = queue.first;
    // Süre bu arada bitse de cevap sayılır: kart zaten atıldı.
    await ref.read(databaseProvider).reviewCard(card, grade);
    if (!mounted) return;
    final next = review(
      SrsState(
        ease: card.ease,
        interval: card.interval,
        repetitions: card.repetitions,
        lapses: card.lapses,
      ),
      grade,
    );
    final learned =
        card.status != CardStatus.known.name &&
        statusOf(
              repetitions: next.repetitions,
              interval: next.interval,
              lastReviewedAt: DateTime.now(),
            ) ==
            CardStatus.known;
    if (_session.record(grade, learnedWord: learned ? card.lemma : null)) {
      HapticFeedback.heavyImpact();
    }
    setState(() {
      queue.removeAt(0);
      if (grade == ReviewGrade.again) {
        queue.add(
          card.copyWith(
            ease: next.ease,
            repetitions: next.repetitions,
            interval: next.interval,
            lapses: next.lapses,
            lastReviewedAt: Value(DateTime.now()),
          ),
        );
      }
      _revealed = false;
      _shown++;
      _swipeKey = GlobalKey<SwipeCardState>();
    });
    if (queue.isEmpty) _finish();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final queue = _queue;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.quickRound),
        actions: [
          if (queue != null && !_finished)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: _CountdownRing(clock: _clock),
            ),
        ],
      ),
      body: queue == null
          ? const Center(child: CircularProgressIndicator())
          : _finished
          ? _Score(
              session: _session,
              onAgain: _start,
              onClose: () => Navigator.of(context).pop(),
            )
          : _buildCard(l10n, theme, queue.first),
    );
  }

  Widget _buildCard(AppLocalizations l10n, ThemeData theme, VocabCard card) {
    final sentenceStyle = theme.textTheme.titleMedium?.copyWith(
      fontStyle: FontStyle.italic,
    );
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 32,
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.quickRoundCount(_session.answered),
                    key: const ValueKey('quick_count'),
                    style: theme.textTheme.titleSmall,
                  ),
                  if (_session.combo >= 2) ...[
                    const SizedBox(width: 8),
                    ComboBadge(combo: _session.combo),
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: SwipeCard(
                key: _swipeKey,
                onTap: _reveal,
                labelFor: (d) => switch (d) {
                  SwipeDirection.right => l10n.gradeGood,
                  SwipeDirection.left => l10n.gradeAgain,
                  SwipeDirection.up => l10n.gradeHard,
                },
                onSwiped: (d) => _answer(d.grade),
                child: FlipCard(
                  key: _flipKey,
                  child: Material(
                    color: theme.colorScheme.surfaceContainerLow,
                    elevation: 3,
                    shadowColor: Colors.black45,
                    borderRadius: BorderRadius.circular(24),
                    clipBehavior: Clip.antiAlias,
                    child: Center(
                      child: SingleChildScrollView(
                        key: ValueKey('quick_card_${card.id}_$_shown'),
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              card.lemma,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.displaySmall,
                            ),
                            if (!_revealed && card.contextSentence != null) ...[
                              const SizedBox(height: 16),
                              Text.rich(
                                sentenceWithWord(
                                  card.contextSentence!,
                                  card.surfaceForm,
                                  sentenceStyle,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                            if (_revealed) ...[
                              const SizedBox(height: 24),
                              const Divider(),
                              const SizedBox(height: 16),
                              CardAnswer(
                                key: const ValueKey('quick_meaning'),
                                card: card,
                                centered: true,
                              ),
                            ] else if (card.hint?.isNotEmpty ?? false)
                              HintReveal(
                                key: ValueKey('hint_${card.id}_$_shown'),
                                hint: card.hint!,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Row(
              children: [
                for (final (grade, label) in [
                  (ReviewGrade.again, l10n.gradeAgain),
                  (ReviewGrade.hard, l10n.gradeHard),
                  (ReviewGrade.good, l10n.gradeGood),
                ]) ...[
                  if (grade != ReviewGrade.again) const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonal(
                      key: ValueKey('quick_${grade.name}'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        backgroundColor: swipeColor(SwipeDirection.of(grade))
                            .withAlpha(40),
                        foregroundColor: swipeColor(SwipeDirection.of(grade)),
                      ),
                      onPressed: () => _grade(grade),
                      child: Text(label),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Kalan süre halkası: ortasında saniye, son 10 saniyede kırmızı.
class _CountdownRing extends StatelessWidget {
  const _CountdownRing({required this.clock});

  final Animation<double> clock;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: clock,
      builder: (context, _) {
        final total = quickRoundLength.inMilliseconds;
        final leftMs = (total * (1 - clock.value)).round();
        final seconds = (leftMs / 1000).ceil();
        final color = seconds <= 10
            ? theme.colorScheme.error
            : theme.colorScheme.primary;
        return SizedBox(
          key: const ValueKey('quick_timer'),
          width: 40,
          height: 40,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CircularProgressIndicator(
                value: 1 - clock.value,
                strokeWidth: 4,
                color: color,
                backgroundColor: color.withValues(alpha: 0.15),
              ),
              Center(
                child: Text(
                  '$seconds',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Tur sonu: kart sayısı, en uzun kombo ve isabet (bildim + zorlandım).
class _Score extends StatelessWidget {
  const _Score({
    required this.session,
    required this.onAgain,
    required this.onClose,
  });

  final StudySession session;
  final VoidCallback onAgain;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final s = session;
    if (s.answered == 0) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.check_circle_outline,
                size: 64,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                l10n.nothingDue,
                key: const ValueKey('quick_empty'),
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 24),
              FilledButton(onPressed: onClose, child: Text(l10n.ok)),
            ],
          ),
        ),
      );
    }
    final accuracy = quickRoundAccuracy(s);
    Widget stat(String label, String value, Color color) => Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: theme.textTheme.headlineMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
    return Stack(
      children: [
        Center(
          child: SingleChildScrollView(
            key: const ValueKey('quick_score'),
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.bolt, size: 56, color: accentOrange(context)),
                const SizedBox(height: 12),
                Text(
                  l10n.quickRoundOver,
                  style: theme.textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    stat(
                      l10n.quickRoundCards,
                      '${s.answered}',
                      theme.colorScheme.primary,
                    ),
                    stat(
                      l10n.quickRoundCombo,
                      '×${s.bestCombo}',
                      accentOrange(context),
                    ),
                    stat(
                      l10n.quickRoundAccuracy,
                      '%$accuracy',
                      successColor(context),
                    ),
                  ],
                ),
                if (s.learned.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Text(
                    l10n.learnedThisSession(s.learned.length),
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [for (final w in s.learned) Chip(label: Text(w))],
                  ),
                ],
                const SizedBox(height: 28),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OutlinedButton(onPressed: onClose, child: Text(l10n.ok)),
                    const SizedBox(width: 12),
                    FilledButton.icon(
                      key: const ValueKey('quick_restart'),
                      icon: const Icon(Icons.replay),
                      label: Text(l10n.quickRoundAgain),
                      onPressed: onAgain,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const Positioned.fill(child: ConfettiBurst()),
      ],
    );
  }
}

/// İsabet yüzdesi: bildim ve zorlandım doğru sayılır.
int quickRoundAccuracy(StudySession s) =>
    s.answered == 0 ? 0 : ((s.good + s.hard) * 100 / s.answered).round();
