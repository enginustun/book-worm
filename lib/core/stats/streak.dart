import '../db/database.dart';

/// Bir gün "etkin" sayılır: en az bir dakika okunduysa ya da kart
/// çalışıldıysa.
bool isActiveDay(ActivityDay? a) =>
    a != null && (a.readSeconds >= 60 || a.cardsReviewed > 0);

/// Aralıksız etkin gün sayısı. Bugün henüz etkin değilse seri dünden
/// sayılır (gün bitmeden seri bozulmuş görünmesin).
int currentStreak(Map<String, ActivityDay> days, DateTime now) {
  var d = DateTime(now.year, now.month, now.day);
  if (!isActiveDay(days[AppDatabase.dayKey(d)])) {
    d = DateTime(d.year, d.month, d.day - 1);
  }
  var count = 0;
  while (isActiveDay(days[AppDatabase.dayKey(d)])) {
    count++;
    d = DateTime(d.year, d.month, d.day - 1);
  }
  return count;
}

/// En uzun seri.
int bestStreak(Map<String, ActivityDay> days) {
  final active = days.values.where(isActiveDay).map((a) {
    final p = a.day.split('-').map(int.parse).toList();
    return DateTime(p[0], p[1], p[2]);
  }).toList()..sort();
  var best = 0, run = 0;
  DateTime? prev;
  for (final d in active) {
    run = prev != null && DateTime(prev.year, prev.month, prev.day + 1) == d
        ? run + 1
        : 1;
    if (run > best) best = run;
    prev = d;
  }
  return best;
}

/// Son 7 gün (en eskiden bugüne): gün, okuma saniyesi, kart sayısı.
List<(DateTime, int, int)> lastWeek(
  Map<String, ActivityDay> days,
  DateTime now,
) => [
  for (var i = 6; i >= 0; i--)
    () {
      final d = DateTime(now.year, now.month, now.day - i);
      final a = days[AppDatabase.dayKey(d)];
      return (d, a?.readSeconds ?? 0, a?.cardsReviewed ?? 0);
    }(),
];

String todayKey() => AppDatabase.dayKey(DateTime.now());

/// O gün çalışılan kart sayısı (tekrarlar dahil).
int cardsOn(Map<String, ActivityDay> days, DateTime d) =>
    days[AppDatabase.dayKey(d)]?.cardsReviewed ?? 0;

/// Günlük kart hedefine ulaşıldı mı.
bool goalMet(ActivityDay? a, int goal) =>
    goal > 0 && a != null && a.cardsReviewed >= goal;
