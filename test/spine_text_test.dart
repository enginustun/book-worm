import 'package:bookworm/features/shelf_scan/spine_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const words = {'i', 'robot', 'the', 'power', 'of', 'habit', 'life'};
  SpineGuess g(List<(String, double)> lines) => guessTitleAuthor([
    for (final (t, s) in lines) SpineLine(t, s),
  ], isWord: words.contains);

  test('tek satırda başlık ve yazar ayrılır', () {
    expect(
      g([('FAHRENHEIT 451 RAY BRADBURY', 34)]).toString(),
      'Fahrenheit 451 / Ray Bradbury',
    );
    expect(
      g([('MAX TEGMARK LIFE 3.0', 15)]).toString(),
      'Life 3.0 / Max Tegmark',
    );
    expect(
      g([('THE POWER OF HABIT Charles Duhigg', 40), ('RANDOM', 8)]).toString(),
      'The Power of Habit / Charles Duhigg',
    );
    expect(
      g([('THE MARTIAN ANDY WEIR O', 32)]).toString(),
      'The Martian / Andy Weir',
    );
    expect(
      g([('peter watts blindsight', 46), ('ESSENTIALS', 15)]).toString(),
      'Blindsight / Peter Watts',
    );
  });

  test('ayrı satırlar, yayınevi ve bölünmüş ad', () {
    expect(
      g([
        ('MASTERWORKS', 15),
        ('Flowers For Algernon', 18),
        ('DANIEL KEYES', 23),
      ]).toString(),
      'Flowers For Algernon / Daniel Keyes',
    );
    expect(
      g([('ERNEST', 12), ('CLINE', 12), ('READY PLAYER ONE', 38)]).toString(),
      'Ready Player One / Ernest Cline',
    );
  });

  test('ön ad yoksa sözlükte olmayan satır yazardır', () {
    expect(
      g([('1 SAAC ASIMOV', 34), ('I, ROBOT', 19)]).toString(),
      'I, Robot / Saac Asimov',
    );
  });

  test('aynı kitap toleransı', () {
    expect(sameTitle('The Martian', 'THE MARTIAN'), isTrue);
    expect(sameTitle('Fahrenheit 451', 'Fahrenhet 451'), isTrue);
    expect(sameTitle('Dune', 'Neuromancer'), isFalse);
  });

  test('sondaki başıboş noktalama atılır', () {
    final g = guessTitleAuthor([
      const SpineLine("THE HITCHHIKER'S GUIDE TO THE GALAXY", 30),
      const SpineLine('DOUGLAS ADAMS:', 30),
    ], isWord: (w) => !{'douglas', 'adams'}.contains(w.toLowerCase()));
    expect(g.author, 'Douglas Adams');
  });
}
