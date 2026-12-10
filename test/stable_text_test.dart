import 'package:bookworm/features/ocr_demo/stable_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('tek karede görünen satır gösterilmez', () {
    final s = StableText();
    s.add(['ASIMOV', 'I, ROBOT']);
    expect(s.add(['ASIMOV', 'I, R0BOT', 'F8']), 'ASIMOV');
    expect(s.add(['ASIMOV', 'I, ROBOT']), 'ASIMOV\nI, ROBOT');
  });
}
