import 'dart:math' as math;

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/dictionary/speech.dart';
import '../../core/languages/languages.dart';
import '../../core/providers.dart';
import '../../core/srs/sm2.dart';
import '../pronunciation/pronunciation_sheet.dart';
import '../../core/theme/app_mood.dart';
import '../../l10n/app_localizations.dart';
import '../../core/settings/app_settings.dart';
import '../../core/srs/card_type.dart';
import '../../core/dictionary/meanings.dart';
import 'card_answer.dart';
import 'card_list.dart';
import 'card_meaning_editor.dart';
import 'study_session.dart';
import 'swipe_deck.dart';
import '../../widgets/confetti.dart';
import '../../widgets/goal_ring.dart';
import '../../core/stats/streak.dart';

/// Kart çalışma: üst üste duran bir deste. Ön yüzde kelime ve kitaptaki
/// cümle; dokununca (ya da "Cevabı göster") kart döner, arka yüzde anlam ve
/// örnek. Kart sağa atılınca bildim, sola bilemedim, yukarı zorlandım (cevap
/// görülmeden de atılabilir; düğmeler de var). SM-2 bir sonraki tekrarı
/// belirler; bilinemeyen kart oturumun sonunda yeniden sorulur. Son cevap
/// geri alınabilir.
class StudyScreen extends ConsumerStatefulWidget {
  const StudyScreen({super.key, this.bookId});

  final int? bookId;

  @override
  ConsumerState<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends ConsumerState<StudyScreen> {
  List<VocabCard>? _queue;
  bool _revealed = false;
  int _done = 0;

  /// Kombo, oturum özeti için sayılar.
  final _session = StudySession();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final cards = await ref
        .read(databaseProvider)
        .dueCards(bookId: widget.bookId);
    if (mounted) setState(() => _queue = cards);
  }

  /// Her kart yeni bir atılabilir kart: anahtar karttan karta yenilenir.
  var _swipeKey = GlobalKey<SwipeCardState>();
  final _flipKey = GlobalKey<FlipCardState>();

  /// Geri almak için verilen cevaplar: kartın önceki hali ve cevap.
  final _history = <(VocabCard, ReviewGrade)>[];

  void _reveal() {
    if (_revealed) return;
    final flip = _flipKey.currentState;
    if (flip == null) {
      setState(() => _revealed = true);
    } else {
      flip.flip(() => setState(() => _revealed = true));
    }
  }

  /// Düğmeyle cevap: kart o yöne uçar, sonra [_answer].
  void _grade(ReviewGrade grade) {
    final swipe = _swipeKey.currentState;
    if (swipe == null) {
      _answer(grade);
    } else {
      swipe.swipe(SwipeDirection.of(grade));
    }
  }

  /// Son cevabı geri alır: kartın SM-2 durumu, günün sayacı ve sıra eski
  /// haline döner.
  Future<void> _undo() async {
    if (_history.isEmpty) return;
    final (card, grade) = _history.removeLast();
    final db = ref.read(databaseProvider);
    await db.updateCard(
      card.id,
      CardsCompanion(
        ease: Value(card.ease),
        interval: Value(card.interval),
        repetitions: Value(card.repetitions),
        lapses: Value(card.lapses),
        dueAt: Value(card.dueAt),
        lastReviewedAt: Value(card.lastReviewedAt),
        status: Value(card.status),
      ),
    );
    await db.addActivity(DateTime.now(), cards: -1);
    if (!mounted) return;
    setState(() {
      _session.undo();
      final queue = _queue!;
      if (grade == ReviewGrade.again) {
        final i = queue.lastIndexWhere((c) => c.id == card.id);
        if (i >= 0) queue.removeAt(i);
      } else {
        _done--;
      }
      queue.insert(0, card);
      _revealed = false;
      _shown++;
      _swipeKey = GlobalKey<SwipeCardState>();
    });
  }

  Future<void> _answer(ReviewGrade grade) async {
    final queue = _queue!;
    final card = queue.first;
    _history.add((card, grade));
    await ref.read(databaseProvider).reviewCard(card, grade);
    if (!mounted) return;
    // Bu cevapla "öğrendim"e geçtiyse özet için.
    final after = review(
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
              repetitions: after.repetitions,
              interval: after.interval,
              lastReviewedAt: DateTime.now(),
            ) ==
            CardStatus.known;
    final milestone = _session.record(
      grade,
      learnedWord: learned ? card.lemma : null,
    );
    if (milestone) HapticFeedback.heavyImpact();
    ref.read(settingsProvider.notifier).recordCombo(_session.combo);
    setState(() {
      queue.removeAt(0);
      if (grade == ReviewGrade.again) {
        // Kısa süre sonra yeniden sorulsun: sıranın sonuna.
        final next = review(
          SrsState(
            ease: card.ease,
            interval: card.interval,
            repetitions: card.repetitions,
            lapses: card.lapses,
          ),
          grade,
        );
        queue.add(
          card.copyWith(
            ease: next.ease,
            repetitions: next.repetitions,
            interval: next.interval,
            lapses: next.lapses,
            lastReviewedAt: Value(DateTime.now()),
          ),
        );
      } else {
        _done++;
      }
      _revealed = false;
      _shown++;
      _swipeKey = GlobalKey<SwipeCardState>();
    });
  }

  String _intervalLabel(AppLocalizations l10n, VocabCard c, ReviewGrade g) {
    final next = review(
      SrsState(
        ease: c.ease,
        interval: c.interval,
        repetitions: c.repetitions,
        lapses: c.lapses,
      ),
      g,
    );
    return next.interval == 0 ? l10n.againSoon : l10n.inDays(next.interval);
  }

  Future<void> _editMeaning(VocabCard card) async {
    final updated = await editCardMeaning(context, ref, card);
    if (updated == null || !mounted) return;
    setState(() {
      final queue = _queue!;
      final i = queue.indexWhere((c) => c.id == card.id);
      if (i >= 0) queue[i] = updated;
    });
  }

  /// Kartın gövdesi: ön yüz türe göre değişir; cevap gösterilince kelime,
  /// kitaptaki cümle, anlam ve örnek hep birlikte görünür.
  List<Widget> _cardBody(
    AppLocalizations l10n,
    ThemeData theme,
    VocabCard card,
  ) {
    final type = pickCardType(
      card,
      ref.watch(settingsProvider.select((s) => s.studyCardTypes)),
    );
    final speech = languageByCode(card.sourceLanguage).visionCode;
    void speak() =>
        Speech.speak(card.lemma, language: speech).catchError((_) {});
    if (type == StudyCardType.listening && _spokenFor != (card.id, _shown)) {
      _spokenFor = (card.id, _shown);
      WidgetsBinding.instance.addPostFrameCallback((_) => speak());
    }

    final lemma = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            card.lemma,
            textAlign: TextAlign.center,
            style: theme.textTheme.displaySmall,
          ),
        ),
        IconButton(
          tooltip: l10n.pronounce,
          icon: const Icon(Icons.volume_up),
          onPressed: speak,
        ),
        IconButton(
          key: const ValueKey('practice_card'),
          tooltip: l10n.practicePronunciation,
          icon: const Icon(Icons.mic_none),
          onPressed: () => showPronunciationSheet(
            context,
            text: card.lemma,
            language: card.sourceLanguage,
          ),
        ),
      ],
    );
    final sentenceStyle = theme.textTheme.titleMedium?.copyWith(
      fontStyle: FontStyle.italic,
    );
    final sentence = card.contextSentence == null
        ? null
        : Text.rich(
            sentenceWithWord(
              card.contextSentence!,
              card.surfaceForm,
              sentenceStyle,
            ),
            textAlign: TextAlign.center,
          );
    final meanings = splitMeanings(card.meaning);
    // Cevap bütün türlerde aynı sırada (bkz. CardAnswer).
    List<Widget> answer({bool showMeaning = true}) => [
      CardAnswer(card: card, centered: true, showMeaning: showMeaning),
      // Anlamı eksik ya da yalnızca İngilizce açıklamaysa buradan çeviri
      // eklenir.
      const SizedBox(height: 20),
      Center(
        child: FilledButton.tonalIcon(
          key: const ValueKey('study_translate'),
          icon: const Icon(Icons.translate),
          label: Text(l10n.translateCard),
          onPressed: () => _editMeaning(card),
        ),
      ),
    ];
    const divider = [SizedBox(height: 24), Divider(), SizedBox(height: 16)];

    final prompt = switch (type) {
      StudyCardType.classic => null,
      StudyCardType.reverse => l10n.promptReverse,
      StudyCardType.cloze => l10n.promptCloze,
      StudyCardType.listening => l10n.promptListening,
    };
    return [
      if (prompt != null) ...[
        const SizedBox(height: 8),
        Center(
          child: Chip(
            key: ValueKey('card_type_${type.name}'),
            avatar: Icon(switch (type) {
              StudyCardType.reverse => Icons.swap_horiz,
              StudyCardType.cloze => Icons.short_text,
              _ => Icons.hearing,
            }, size: 18),
            label: Text(prompt),
          ),
        ),
      ],
      const SizedBox(height: 24),
      ...switch (type) {
        StudyCardType.classic => [
          lemma,
          if (_revealed) ...[
            ...divider,
            ...answer(),
          ] else if (sentence != null) ...[
            const SizedBox(height: 16),
            sentence,
          ],
        ],
        StudyCardType.reverse => [
          if (meanings.isNotEmpty)
            Text(
              meanings.first,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
          if (meanings.length > 1) ...[
            const SizedBox(height: 12),
            OtherMeanings(meanings: meanings.skip(1), centered: true),
          ],
          if (_revealed) ...[
            ...divider,
            lemma,
            const SizedBox(height: 16),
            ...answer(showMeaning: false),
          ],
        ],
        StudyCardType.cloze => [
          if (!_revealed)
            Text.rich(
              _clozeSpan(card, sentenceStyle, theme),
              textAlign: TextAlign.center,
            )
          else ...[
            lemma,
            ...divider,
            ...answer(),
          ],
        ],
        StudyCardType.listening => [
          if (!_revealed)
            Center(
              child: IconButton.filledTonal(
                key: const ValueKey('listen_again'),
                iconSize: 56,
                padding: const EdgeInsets.all(24),
                tooltip: l10n.listenAgain,
                icon: const Icon(Icons.volume_up),
                onPressed: speak,
              ),
            )
          else ...[
            lemma,
            ...divider,
            ...answer(),
          ],
        ],
      },
      if (!_revealed && (card.hint?.isNotEmpty ?? false))
        HintReveal(key: ValueKey('hint_${card.id}_$_shown'), hint: card.hint!),
    ];
  }

  /// Kitaptaki cümle, kelimenin yerinde ilk harfi ve çizgilerle.
  InlineSpan _clozeSpan(VocabCard card, TextStyle? style, ThemeData theme) {
    final text = card.contextSentence!;
    final (start, end) = findWordIn(text, card.surfaceForm)!;
    return TextSpan(
      style: style,
      children: [
        TextSpan(text: text.substring(0, start)),
        TextSpan(
          text: clozeHint(text.substring(start, end)),
          style: TextStyle(
            fontStyle: FontStyle.normal,
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.primary,
            letterSpacing: 2,
          ),
        ),
        TextSpan(text: text.substring(end)),
      ],
    );
  }

  /// Dinleme kartında kelime her gösterimde bir kez kendiliğinden okunur.
  (int, int)? _spokenFor;

  /// Kaçıncı gösterim: aynı kart yeniden sorulunca yine okunsun.
  int _shown = 0;

  /// Bu oturumda günlük hedefe ulaşıldı (kutlama bir kez).
  bool _goalCelebrated = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final queue = _queue;
    final goal = ref.watch(settingsProvider.select((s) => s.dailyGoal));
    final today = cardsOn(
      ref.watch(activityProvider).value ?? const {},
      DateTime.now(),
    );
    // Hedef bu oturumda dolunca: titreşim ve kısa bir not.
    ref.listen(activityProvider, (prev, next) {
      if (goal <= 0 || _goalCelebrated || _session.answered == 0) return;
      final before = cardsOn(prev?.value ?? const {}, DateTime.now());
      final after = cardsOn(next.value ?? const {}, DateTime.now());
      if (before < goal && after >= goal) {
        _goalCelebrated = true;
        HapticFeedback.mediumImpact();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            key: const ValueKey('goal_reached'),
            content: Row(
              children: [
                const Icon(Icons.emoji_events, color: Color(0xFFFFB300)),
                const SizedBox(width: 12),
                Text(l10n.goalReached),
              ],
            ),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    });
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.study),
        actions: [
          if (goal > 0)
            Tooltip(
              message: l10n.goalProgress(today, goal),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: GoalRing(
                  key: const ValueKey('study_goal_ring'),
                  progress: today / goal,
                  size: 32,
                  child: Text(
                    '$today',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          IconButton(
            key: const ValueKey('study_undo'),
            tooltip: l10n.undo,
            onPressed: _history.isEmpty ? null : _undo,
            icon: const Icon(Icons.undo),
          ),
        ],
        bottom: queue == null || queue.isEmpty
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(4),
                child: LinearProgressIndicator(
                  value: _done / (_done + queue.length),
                ),
              ),
      ),
      body: queue == null
          ? const Center(child: CircularProgressIndicator())
          : queue.isEmpty
          ? _Finished(session: _session, goal: goal, today: today)
          : _buildCard(context, l10n, theme, queue.first),
    );
  }

  Widget _buildCard(
    BuildContext context,
    AppLocalizations l10n,
    ThemeData theme,
    VocabCard card,
  ) {
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    '${l10n.cardsLeft(_queue!.length)} · ${l10n.swipeHint}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                ),
                // Art arda bilinen kartlar.
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  child: _session.combo >= 2
                      ? Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: ComboBadge(combo: _session.combo),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Destenin arkadaki kartları.
                  // Destenin arkadaki kartları: hafif açılarla üst üste
                  // duran bir yığın gibi.
                  for (var k = math.min(3, _queue!.length - 1); k >= 1; k--)
                    Transform.translate(
                      offset: Offset(0, 6.0 * k),
                      child: Transform.rotate(
                        angle: const [0.0, -0.045, 0.055, -0.025][k],
                        child: Transform.scale(
                          scale: 1 - 0.02 * k,
                          child: _surface(
                            theme,
                            ColoredBox(
                              color: Colors.black.withValues(alpha: 0.025 * k),
                              child: const SizedBox.expand(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  SwipeCard(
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
                      child: _surface(
                        theme,
                        NotificationListener<ScrollNotification>(
                          // İçerik kayıyorsa kenara dayanınca sürükleme
                          // karta geçer (bkz. SwipeCardState.scrollBridge).
                          onNotification: (n) =>
                              _swipeKey.currentState?.onScroll(n) ?? false,
                          child: SingleChildScrollView(
                            key: ValueKey('study_card_${card.id}_$_shown'),
                            // İçerik sığıyorsa kaydırma sürüklemeyi almasın.
                            physics: const ClampingScrollPhysics(),
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: _cardBody(l10n, theme, card),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: !_revealed
                ? FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    onPressed: _reveal,
                    child: Text(l10n.showAnswer),
                  )
                : Row(
                    children: [
                      for (final (grade, label, color) in [
                        (ReviewGrade.again, l10n.gradeAgain, Colors.red),
                        (ReviewGrade.hard, l10n.gradeHard, Colors.orange),
                        (ReviewGrade.good, l10n.gradeGood, Colors.green),
                      ]) ...[
                        if (grade != ReviewGrade.again)
                          const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton.tonal(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(60),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              backgroundColor: color.withAlpha(40),
                              foregroundColor: color.shade800,
                            ),
                            onPressed: () => _grade(grade),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(label),
                                Text(
                                  _intervalLabel(l10n, card, grade),
                                  style: theme.textTheme.labelSmall,
                                ),
                              ],
                            ),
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

Widget _surface(ThemeData theme, Widget child) => Material(
  color: theme.colorScheme.surfaceContainerLow,
  elevation: 3,
  shadowColor: Colors.black45,
  borderRadius: BorderRadius.circular(24),
  clipBehavior: Clip.antiAlias,
  child: child,
);

/// Kombo rozeti: sayı her arttığında hafifçe zıplar, eşiklerde (3, 5,
/// 10...) daha büyük.
class ComboBadge extends StatelessWidget {
  const ComboBadge({super.key, required this.combo});

  final int combo;

  @override
  Widget build(BuildContext context) {
    final big = isComboMilestone(combo);
    final color = accentOrange(context);
    return TweenAnimationBuilder<double>(
      key: ValueKey(combo),
      tween: Tween(begin: big ? 1.6 : 1.25, end: 1),
      duration: const Duration(milliseconds: 450),
      curve: Curves.elasticOut,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Container(
        key: const ValueKey('combo_badge'),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.local_fire_department, size: 16, color: color),
            Text(
              '×$combo',
              style: TextStyle(color: color, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

/// Oturum sonu: cevap sayıları, en uzun kombo, süre, öğrenilen kelimeler;
/// kart çalışıldıysa konfeti.
class _Finished extends StatelessWidget {
  const _Finished({
    required this.session,
    required this.goal,
    required this.today,
  });

  final StudySession session;

  /// Günlük kart hedefi (0 kapalı) ve bugün çalışılan kart.
  final int goal;
  final int today;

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
              Text(l10n.nothingDue, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.ok),
              ),
            ],
          ),
        ),
      );
    }
    final elapsed = DateTime.now().difference(s.startedAt);
    final time =
        '${elapsed.inMinutes}:${(elapsed.inSeconds % 60).toString().padLeft(2, '0')}';
    Widget stat(String label, int value, Color color) => Expanded(
      child: Column(
        children: [
          Text(
            '$value',
            style: theme.textTheme.headlineMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(label, style: theme.textTheme.bodySmall),
        ],
      ),
    );
    return Stack(
      children: [
        Center(
          child: SingleChildScrollView(
            key: const ValueKey('study_summary'),
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.celebration_outlined,
                  size: 56,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.studyDone,
                  style: theme.textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    stat(
                      l10n.gradeGood,
                      s.good,
                      swipeColor(SwipeDirection.right),
                    ),
                    stat(l10n.gradeHard, s.hard, swipeColor(SwipeDirection.up)),
                    stat(
                      l10n.gradeAgain,
                      s.again,
                      swipeColor(SwipeDirection.left),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 20,
                  runSpacing: 8,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.local_fire_department,
                          color: accentOrange(context),
                        ),
                        const SizedBox(width: 4),
                        Text(l10n.bestCombo(s.bestCombo)),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.timer_outlined,
                          color: theme.colorScheme.outline,
                        ),
                        const SizedBox(width: 4),
                        Text(time),
                      ],
                    ),
                  ],
                ),
                if (goal > 0) ...[
                  const SizedBox(height: 20),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GoalRing(
                        progress: today / goal,
                        size: 40,
                        stroke: 4,
                        child: today >= goal
                            ? Icon(
                                Icons.check,
                                size: 20,
                                color: successColor(context),
                              )
                            : Text(
                                '$today',
                                style: theme.textTheme.labelMedium,
                              ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        today >= goal
                            ? l10n.goalDoneToday
                            : l10n.goalCardsLeft(goal - today),
                        key: const ValueKey('summary_goal'),
                      ),
                    ],
                  ),
                ],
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
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.ok),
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
