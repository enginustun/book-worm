import 'dart:async';

import 'package:bookworm/features/room/outside_painter.dart';

/// Odanın dış manzarası testlerde durağan çizilir (sürekli kare istemez).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  roomOutsideAnimated = false;
  await testMain();
}
