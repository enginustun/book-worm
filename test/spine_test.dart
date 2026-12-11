import 'package:bookworm/features/spine/corner_editor.dart';
import 'package:bookworm/widgets/book_spine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('ortalama renk saydam pikselleri saymaz', () {
    final c = averageColor([
      200, 0, 0, 255, //
      0, 0, 200, 255,
      255, 255, 255, 0,
    ]);
    expect(c, const Color.fromARGB(255, 100, 0, 100));
  });

  test('sırt oranı sayfa sayısıyla artar, sınırlı kalır', () {
    expect(spineWidthRatio(100), closeTo(0.06, 1e-9));
    expect(spineWidthRatio(300), closeTo(0.1, 1e-9));
    expect(spineWidthRatio(5000), 0.25);
    expect(spineWidthRatio(null), closeTo(0.085, 1e-9));
  });

  testWidgets('üretilen sırtta ad büyük harfle yazılır', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            width: 40,
            height: 300,
            child: GeneratedSpine(
              title: 'I, Robot',
              author: 'Isaac Asimov',
              color: Color(0xFF203040),
            ),
          ),
        ),
      ),
    );
    expect(find.text('I, ROBOT'), findsOneWidget);
    expect(find.text('Isaac Asimov'), findsOneWidget);
  });

  testWidgets('köşe sürüklenince güncellenir', (tester) async {
    var corners = const [
      Offset(0.25, 0.25),
      Offset(0.75, 0.25),
      Offset(0.75, 0.75),
      Offset(0.25, 0.75),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 400,
            height: 200,
            child: StatefulBuilder(
              builder: (context, setState) => CornerEditor(
                imagePath: '/yok.png',
                imageSize: const Size(4, 2),
                corners: corners,
                onChanged: (c) => setState(() => corners = c),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(CustomPaint), findsWidgets);
    // Görüntü 400x200 alanı tam kaplar; sol üst köşe (100, 50).
    final origin = tester.getTopLeft(find.byType(CornerEditor));
    final gesture = await tester.startGesture(origin + const Offset(100, 50));
    await gesture.moveBy(const Offset(20, 0));
    await gesture.moveBy(const Offset(20, 10));
    await gesture.up();
    await tester.pump();
    expect(corners[0].dx, greaterThan(0.29));
    expect(corners[0].dy, greaterThan(0.25));
    expect(corners[1], const Offset(0.75, 0.25));
  });
}
