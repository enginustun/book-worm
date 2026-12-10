import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:bookworm/app/app.dart';

void main() {
  testWidgets('Uygulama açılır', (tester) async {
    await tester.pumpWidget(const BookWormApp());
    await tester.pump();
    expect(find.byType(Scaffold), findsOneWidget);
  });
}
