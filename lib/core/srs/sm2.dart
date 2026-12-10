/// Kartın tekrar cevabı.
enum ReviewGrade {
  /// Bilemedim
  again(1),

  /// Zorlandım
  hard(3),

  /// Bildim
  good(5);

  const ReviewGrade(this.quality);

  /// SM-2'deki 0-5 puan.
  final int quality;
}

/// Kartın tekrar durumu.
class SrsState {
  const SrsState({
    this.ease = 2.5,
    this.interval = 0,
    this.repetitions = 0,
    this.lapses = 0,
  });

  /// Kolaylık katsayısı (en az 1,3).
  final double ease;

  /// Bir sonraki tekrara kadar gün.
  final int interval;

  /// Art arda doğru cevap sayısı.
  final int repetitions;

  /// Bilinemeyen tekrar sayısı.
  final int lapses;
}

/// SM-2: doğru cevaplarda aralık 1 gün, 3 gün, sonra kolaylık katsayısıyla
/// büyür (ör. 8, 20 gün). "Bilemedim" baştan başlatır; kart aynı oturumda
/// yeniden sorulur.
SrsState review(SrsState s, ReviewGrade grade) {
  final q = grade.quality;
  final ease = (s.ease + 0.1 - (5 - q) * (0.08 + (5 - q) * 0.02)).clamp(
    1.3,
    3.0,
  );
  if (q < 3) {
    return SrsState(
      ease: ease,
      interval: 0,
      repetitions: 0,
      lapses: s.lapses + 1,
    );
  }
  final interval = switch (s.repetitions) {
    0 => 1,
    1 => grade == ReviewGrade.hard ? 2 : 3,
    _ => (s.interval * (grade == ReviewGrade.hard ? 1.2 : ease)).round().clamp(
      s.interval + 1,
      3650,
    ),
  };
  return SrsState(
    ease: ease,
    interval: interval,
    repetitions: s.repetitions + 1,
    lapses: s.lapses,
  );
}

/// Bir sonraki tekrar günü (günün başı). Aralık 0 ise bugün.
DateTime dueDate(DateTime now, int interval) =>
    DateTime(now.year, now.month, now.day).add(Duration(days: interval));

/// Kart durumu: yeni, öğreniyor, öğrendim (aralık 21 gün ve üstü).
enum CardStatus { newCard, learning, known }

CardStatus statusOf({
  required int repetitions,
  required int interval,
  DateTime? lastReviewedAt,
}) {
  if (lastReviewedAt == null) return CardStatus.newCard;
  if (interval >= 21) return CardStatus.known;
  return CardStatus.learning;
}
