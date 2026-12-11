import 'package:bookworm/core/srs/sm2.dart';
import 'package:bookworm/features/cards/study_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('kombo bildimle artar, zorlandım bozmaz, bilemedim sıfırlar', () {
    final s = StudySession();
    expect(s.record(ReviewGrade.good), isFalse);
    expect(s.record(ReviewGrade.good), isFalse);
    expect(s.record(ReviewGrade.good), isTrue); // ×3
    s.record(ReviewGrade.hard);
    expect(s.combo, 3);
    s.record(ReviewGrade.good, learnedWord: 'reluctant');
    expect(s.combo, 4);
    s.record(ReviewGrade.again);
    expect(s.combo, 0);
    expect(s.bestCombo, 4);
    expect((s.good, s.hard, s.again), (4, 1, 1));
    expect(s.learned, ['reluctant']);
  });

  test('geri alma her şeyi eski haline getirir', () {
    final s = StudySession();
    s.record(ReviewGrade.good);
    s.record(ReviewGrade.good, learnedWord: 'a');
    s.record(ReviewGrade.again);
    s.undo();
    expect((s.combo, s.bestCombo, s.again), (2, 2, 0));
    s.undo();
    expect((s.combo, s.bestCombo, s.good), (1, 1, 1));
    expect(s.learned, isEmpty);
  });

  test('kombo eşikleri', () {
    expect(
      [
        for (var i = 1; i <= 30; i++)
          if (isComboMilestone(i)) i,
      ],
      [3, 5, 10, 20, 30],
    );
  });
}
