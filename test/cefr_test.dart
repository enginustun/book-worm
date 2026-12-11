import 'package:bookworm/core/dictionary/dictionary.dart';
import 'package:bookworm/core/levels/cefr.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Dictionary dict;
  setUpAll(() => dict = Dictionary.file('assets/dict/en_tr.sqlite'));
  tearDownAll(() => dict.close());

  test('kelime seviyesi, çekimde kökünki', () {
    expect(dict.levelOf('house'), 1);
    expect(dict.levelOf('went'), 1);
    expect(dict.levelOf('Reluctant'), 4);
    expect(dict.levelOf('reluctantly'), 5);
    expect(dict.levelOf('zzqx'), isNull);
  });

  test('kitap seviyesi %95 kapsamayla', () {
    const easy = 'The cat is on the table. I like my house and my dog. ';
    final level = bookLevelOf([easy * 10], dict)!;
    expect(level.level, 1);
    expect(level.shares.reduce((a, b) => a + b), closeTo(1, 1e-9));
    // Zor kelimeler çoğalınca seviye yükselir; özel adlar sayılmaz.
    const hard = 'Paul was reluctant and stern; the gleam faded. ';
    final mixed = bookLevelOf([easy * 5 + hard * 5], dict)!;
    expect(mixed.level, greaterThan(level.level));
    expect(bookLevelOf(['Too short.'], dict), isNull);
  });
}
