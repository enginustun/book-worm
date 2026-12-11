import '../../core/srs/sm2.dart';

/// Bir çalışma oturumunun sayıları: cevaplar, kombo ve öğrenilen kelimeler.
/// Saf mantık; geri alma her cevabı tersine çevirir.
class StudySession {
  StudySession({DateTime? startedAt}) : startedAt = startedAt ?? DateTime.now();

  final DateTime startedAt;
  int good = 0;
  int hard = 0;
  int again = 0;

  /// Art arda "bildim" sayısı. "Zorlandım" komboyu bozmaz ama artırmaz,
  /// "bilemedim" sıfırlar.
  int combo = 0;
  int bestCombo = 0;

  /// Bu oturumda "öğrendim" durumuna geçen kelimeler (sırayla).
  final learned = <String>[];

  final _steps = <_Step>[];

  int get answered => good + hard + again;

  /// Cevabı yazar; kombo bir eşiğe ulaştıysa (3, 5, 10, 20...) true döner.
  bool record(ReviewGrade grade, {String? learnedWord}) {
    _steps.add(_Step(grade, combo, bestCombo, learnedWord));
    switch (grade) {
      case ReviewGrade.good:
        good++;
        combo++;
      case ReviewGrade.hard:
        hard++;
      case ReviewGrade.again:
        again++;
        combo = 0;
    }
    if (combo > bestCombo) bestCombo = combo;
    if (learnedWord != null) learned.add(learnedWord);
    return grade == ReviewGrade.good && isComboMilestone(combo);
  }

  void undo() {
    if (_steps.isEmpty) return;
    final s = _steps.removeLast();
    switch (s.grade) {
      case ReviewGrade.good:
        good--;
      case ReviewGrade.hard:
        hard--;
      case ReviewGrade.again:
        again--;
    }
    combo = s.comboBefore;
    bestCombo = s.bestBefore;
    if (s.learnedWord != null) learned.removeLast();
  }
}

bool isComboMilestone(int combo) =>
    combo == 3 || combo == 5 || (combo >= 10 && combo % 10 == 0);

class _Step {
  const _Step(this.grade, this.comboBefore, this.bestBefore, this.learnedWord);

  final ReviewGrade grade;
  final int comboBefore;
  final int bestBefore;
  final String? learnedWord;
}
