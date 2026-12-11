import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/features/book3d/book3d.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('kitap kendiliğinden döner, tutunca durur, sonra sürer', (
    tester,
  ) async {
    final book = Book(
      id: 1,
      title: 'Dune',
      author: '',
      language: 'en',
      scanStatus: ScanStatus.none,
      createdAt: DateTime(2026),
    );
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: SpinningBook(book: book, height: 200, autoSpin: true),
          ),
        ),
      ),
    );
    double yaw() => tester.widget<Book3D>(find.byType(Book3D)).yaw;
    Future<void> run(int ms) async {
      for (var t = 0; t < ms; t += 50) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    final start = yaw();
    await run(2000);
    expect(yaw(), isNot(closeTo(start, 0.05)));
    // Tutulunca durur.
    final g = await tester.startGesture(tester.getCenter(find.byType(Book3D)));
    await run(500);
    final held = yaw();
    await run(1000);
    expect(yaw(), closeTo(held, 0.001));
    await g.up();
    // Bırakınca 2,5 saniye bekler.
    final released = yaw();
    await run(2000);
    expect(yaw(), closeTo(released, 0.001));
    await run(2000);
    expect(yaw(), isNot(closeTo(released, 0.05)));
    await tester.pumpWidget(const SizedBox());
  });
}
