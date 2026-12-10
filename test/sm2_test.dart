import 'package:bookworm/core/srs/sm2.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Bildim: 1 gün, 3 gün, sonra katlanarak', () {
    var s = const SrsState();
    s = review(s, ReviewGrade.good);
    expect(s.interval, 1);
    s = review(s, ReviewGrade.good);
    expect(s.interval, 3);
    s = review(s, ReviewGrade.good);
    expect(s.interval, greaterThanOrEqualTo(7));
    expect(s.repetitions, 3);
  });

  test('Bilemedim baştan başlatır, kolaylık düşer', () {
    var s = const SrsState(interval: 10, repetitions: 4);
    s = review(s, ReviewGrade.again);
    expect(s.interval, 0);
    expect(s.repetitions, 0);
    expect(s.lapses, 1);
    expect(s.ease, lessThan(2.5));
  });

  test('Zorlandım aralığı yavaş büyütür', () {
    final good = review(
      const SrsState(interval: 10, repetitions: 3),
      ReviewGrade.good,
    );
    final hard = review(
      const SrsState(interval: 10, repetitions: 3),
      ReviewGrade.hard,
    );
    expect(hard.interval, lessThan(good.interval));
    expect(hard.interval, greaterThan(10));
  });

  test('kolaylık 1,3 altına inmez', () {
    var s = const SrsState();
    for (var i = 0; i < 20; i++) {
      s = review(s, ReviewGrade.again);
    }
    expect(s.ease, 1.3);
  });

  test('durum', () {
    expect(statusOf(repetitions: 0, interval: 0), CardStatus.newCard);
    expect(
      statusOf(repetitions: 1, interval: 1, lastReviewedAt: DateTime(2026)),
      CardStatus.learning,
    );
    expect(
      statusOf(repetitions: 5, interval: 30, lastReviewedAt: DateTime(2026)),
      CardStatus.known,
    );
  });
}
