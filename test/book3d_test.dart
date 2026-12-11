import 'dart:math' as math;

import 'package:bookworm/features/book3d/book_box.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const size = BookSize(130, 200, 30);

  test('yüzler dışarı bakar', () {
    final r = bookRotation(0, 0);
    final expected = {
      BookFace.front: (0.0, 0.0, -1.0),
      BookFace.back: (0.0, 0.0, 1.0),
      BookFace.spine: (-1.0, 0.0, 0.0),
      BookFace.foreEdge: (1.0, 0.0, 0.0),
      BookFace.top: (0.0, -1.0, 0.0),
      BookFace.bottom: (0.0, 1.0, 0.0),
    };
    for (final e in expected.entries) {
      final n = faceNormal(r.clone()..multiply(facePlacement(e.key, size)));
      expect(n.x, closeTo(e.value.$1, 1e-9), reason: '${e.key}');
      expect(n.y, closeTo(e.value.$2, 1e-9), reason: '${e.key}');
      expect(n.z, closeTo(e.value.$3, 1e-9), reason: '${e.key}');
    }
  });

  test('önden yalnız ön kapak görünür', () {
    expect(visibleFaces(size, 0, 0).map((f) => f.$1), [BookFace.front]);
  });

  test('sağa çevirince sırt, yukarıdan bakınca üst kenar görünür', () {
    final faces = visibleFaces(size, 0.6, -0.3).map((f) => f.$1).toSet();
    expect(faces.length, 3);
    expect(faces, contains(BookFace.front));
  });

  test('arkaya dönünce arka kapak görünür', () {
    expect(visibleFaces(size, math.pi, 0).map((f) => f.$1), [BookFace.back]);
  });

  test('yüz açıları o yüzü tam karşıdan gösterir', () {
    for (final f in BookFace.values) {
      final (yaw, pitch) = faceAngles(f);
      expect(visibleFaces(size, yaw, pitch).map((v) => v.$1), [
        f,
      ], reason: '$f');
    }
  });

  test('sola çevirince sırt, öne eğince üst kenar görünür', () {
    expect(visibleFaces(size, -0.4, 0.3).map((v) => v.$1).toSet(), {
      BookFace.front,
      BookFace.spine,
      BookFace.top,
    });
  });

  test('perspektifte göz hizasının üstündeki üst kenar görünmez', () {
    // Sırttan bakarken (yaw -1.2) hafif aşağı eğik: affine hesapta üst kenar
    // görünür sayılırdı, ama göz kitabın ortasında olduğu için görünmez.
    const tall = BookSize(260, 400, 40);
    const p = 1 / 600;
    final faces = visibleFaces(
      tall,
      -1.2,
      0.02,
      perspective: p,
    ).map((v) => v.$1).toSet();
    expect(faces, isNot(contains(BookFace.top)));
    expect(faces, containsAll([BookFace.front, BookFace.spine]));
    // Belirgin eğince üst kenar görünür.
    expect(
      visibleFaces(tall, -1.2, 0.5, perspective: p).map((v) => v.$1),
      contains(BookFace.top),
    );
  });
}
