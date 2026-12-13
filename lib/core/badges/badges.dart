import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../db/database.dart';
import '../providers.dart';
import '../settings/app_settings.dart';
import '../srs/sm2.dart';
import '../stats/streak.dart';

/// Rozetler. Hepsi var olan verilerden hesaplanır; yalnız kazanılma günü
/// ayarlarda saklanır (`badges_earned`).
enum BadgeId {
  streak7(7),
  streak30(30),
  learned100(100),
  learned500(500),
  goal7(7),
  read10h(600),
  bookFinished(1),
  bookMastered(100),
  combo20(20),
  shelfScan(1);

  const BadgeId(this.target);

  /// Kazanmak için ulaşılacak değer.
  final int target;
}

/// Rozetlerin bugünkü değerleri.
class BadgeStats {
  const BadgeStats({
    this.bestStreak = 0,
    this.knownCards = 0,
    this.goalDays = 0,
    this.readingMinutes = 0,
    this.finishedBooks = 0,
    this.masteredPercent = 0,
    this.bestCombo = 0,
    this.shelfScanned = false,
  });

  final int bestStreak;
  final int knownCards;

  /// Günlük kart hedefinin tuttuğu gün sayısı.
  final int goalDays;
  final int readingMinutes;

  /// Sonuna kadar okunan kitap sayısı.
  final int finishedBooks;

  /// En az 10 kartı olan kitaplar içinde kartları en çok öğrenilmiş
  /// kitabın yüzdesi.
  final int masteredPercent;
  final int bestCombo;
  final bool shelfScanned;

  int valueOf(BadgeId id) => switch (id) {
    BadgeId.streak7 || BadgeId.streak30 => bestStreak,
    BadgeId.learned100 || BadgeId.learned500 => knownCards,
    BadgeId.goal7 => goalDays,
    BadgeId.read10h => readingMinutes,
    BadgeId.bookFinished => finishedBooks,
    BadgeId.bookMastered => masteredPercent,
    BadgeId.combo20 => bestCombo,
    BadgeId.shelfScan => shelfScanned ? 1 : 0,
  };

  bool earned(BadgeId id) => valueOf(id) >= id.target;

  /// 0-1 arası ilerleme.
  double progress(BadgeId id) =>
      (valueOf(id) / id.target).clamp(0, 1).toDouble();

  Set<BadgeId> get earnedSet => {
    for (final id in BadgeId.values)
      if (earned(id)) id,
  };
}

/// Bir kitap bitmiş sayılır: sayfalarının bu kadarı gerçekten okunduysa
/// (bkz. `watchReadingProgress`). Birkaç sayfayı atlamak bitirmeyi
/// engellemesin.
const finishedAt = 0.95;

/// Bir kitabın kartları "bitti" sayılması için en az kart sayısı.
const masteredMinCards = 10;

BadgeStats computeBadgeStats({
  required Map<String, ActivityDay> days,
  required List<VocabCard> cards,
  required Map<int, double> progress,
  required AppSettings settings,
}) {
  final known = cards.where(isKnown).length;
  final byBook = <int, List<VocabCard>>{};
  for (final c in cards) {
    if (c.bookId != null) byBook.putIfAbsent(c.bookId!, () => []).add(c);
  }
  var mastered = 0;
  for (final list in byBook.values) {
    if (list.length < masteredMinCards) continue;
    final pct = list.where(isKnown).length * 100 ~/ list.length;
    if (pct > mastered) mastered = pct;
  }
  final goal = settings.dailyGoal;
  return BadgeStats(
    bestStreak: bestStreak(days),
    knownCards: known,
    goalDays: goal <= 0 ? 0 : days.values.where((d) => goalMet(d, goal)).length,
    readingMinutes: days.values.fold(0, (s, d) => s + d.readSeconds) ~/ 60,
    finishedBooks: progress.values.where((p) => p >= finishedAt).length,
    masteredPercent: mastered,
    bestCombo: settings.bestCombo,
    shelfScanned: settings.shelfScanned,
  );
}

bool isKnown(VocabCard c) =>
    statusOf(
      repetitions: c.repetitions,
      interval: c.interval,
      lastReviewedAt: c.lastReviewedAt,
    ) ==
    CardStatus.known;

/// Rozet değerleri; veriler yüklenene kadar null.
final badgeStatsProvider = Provider<BadgeStats?>((ref) {
  final days = ref.watch(activityProvider).value;
  final cards = ref.watch(cardsProvider).value;
  final progress = ref.watch(readingProgressProvider).value;
  final settings = ref.watch(settingsProvider);
  if (days == null || cards == null || progress == null) return null;
  return computeBadgeStats(
    days: days,
    cards: cards,
    progress: progress,
    settings: settings,
  );
});
