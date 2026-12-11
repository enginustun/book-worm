import 'dart:math' as math;

import 'package:bookworm/features/bookshelf/shelf_physics.dart';
import 'package:flutter_test/flutter_test.dart';

ShelfItem book(int id, {double? x, double w = 20, double h = 200}) =>
    ShelfItem(id: id, width: w, height: h, x: x);

void main() {
  test('yeri olmayanlar yan yana dizilir, taşanlar içeri itilir', () {
    final xs = settlePositions([book(1), book(2), book(3, x: 390)], 400);
    expect(xs[0], packGap(1));
    expect(xs[1], xs[0] + 20 + packGap(2));
    expect(xs[2], 380); // sağ tahtaya dayanır
  });

  test('sağ tahtaya yakın bırakılan kitap tahtaya yaslanır', () {
    final items = [book(1, x: 0), book(2, x: 360)];
    final xs = settlePositions(items, 400);
    final poses = restPoses(items, xs, 400);
    // Sağda 20 px, solda 340 px boşluk: sağa (tahtaya) yaslanır.
    expect(poses[1].angle, closeTo(-math.asin(20 / 200), 1e-9));
    expect(poses[0].angle, 0); // sol tahtaya dayalı, dik
  });

  test('komşusuna yakın bırakılan kitap ona yaslanır', () {
    final items = [book(1, x: 0), book(2, x: 50)];
    final xs = settlePositions(items, 400);
    final poses = restPoses(items, xs, 400);
    expect(poses[1].angle, closeTo(math.asin(30 / 200), 1e-9));
  });

  test('dayanak çok uzaksa ve yer varsa yan yatar', () {
    final items = [book(1, x: 0, h: 60), book(2, x: 250, h: 200)];
    final xs = settlePositions(items, 520);
    final poses = restPoses(items, xs, 520);
    // Solda 230 px boşluk, komşu alçak (60): eğim çok, kitap sola yatar.
    expect(poses[1].flat, isTrue);
    expect(footprint(items[1], poses[1]), (50.0, 250.0));
  });

  test('boş yer bulunur, sığmayan yere bırakılamaz', () {
    final items = [book(1, x: 0), book(2, x: 25), book(3, x: 100)];
    final xs = settlePositions(items, 130);
    final poses = restPoses(items, xs, 130);
    // 45-100 arası boş: 60'a bırakılan 20'lik kitap oraya.
    expect(freeSpot(items, poses, 130, 20, 60), (60.0, 2));
    // 60'lık kitap hiçbir boşluğa sığmaz.
    expect(freeSpot(items, poses, 130, 60, 60), isNull);
    // Sürüklenen kitabın kendi yeri boş sayılır.
    expect(freeSpot(items, poses, 130, 20, 100, skip: 3)?.$1, 100);
  });

  test('dayanağı alınan yatık kitap aynı yana devrilmeyi sürdürür', () {
    // 3 sola yatık (2'ye yaslı), sağ tahtaya yakın. 2 alınınca sağa değil,
    // sola, 1'e doğru devrilir.
    final after = [book(1, x: 0), book(3, x: 270)];
    final xs = settlePositions(after, 330);
    final poses = restPoses(after, xs, 330, sides: {1: 0, 3: -1});
    expect(poses[1].angle, greaterThan(0)); // sola
    expect(
      poses[1].angle,
      closeTo(math.pi / 2, 1e-9),
    ); // boşluk boyundan geniş: yan yatar
  });

  test(
    'araya konan kitap, ondan uzağa yatan komşusuna değil öbür yana yatar',
    () {
      // 3 sağ tahtaya yaslı (sağa). 2 araya bırakılır: tabanı 3'e daha
      // yakın (60'a 80) ama 3 ondan uzağa yattığı için değeceği yer uzakta.
      final items = [book(1, x: 0), book(2, x: 100), book(3, x: 180)];
      final xs = settlePositions(items, 260);
      final poses = restPoses(items, xs, 260, sides: {1: 0, 3: 1});
      expect(xs[2] - xs[1] - 20, lessThan(xs[1] - 20));
      expect(poses[2].angle, lessThan(0)); // 3 sağda kalır
      expect(poses[1].angle, greaterThan(0)); // 2 sola, 1'e
    },
  );

  test('birbirine yatan gruplarda ağır basan hafifi iter', () {
    // 1 sağa yatık (hafif), 2 ve 3 sola yatık (ağır): 1 de sola yatar ve
    // ortada buluşma olmaz.
    final items = [book(1, x: 20), book(2, x: 80), book(3, x: 102)];
    final xs = settlePositions(items, 300);
    final poses = restPoses(items, xs, 300, sides: {1: 1, 2: -1, 3: -1});
    expect([for (final p in poses) p.side], [-1, -1, -1]);
    expect(poses.every((p) => p.angle >= 0), isTrue);
  });

  test('ağır kitap tek başına da iki hafif kitabı itebilir', () {
    final items = [
      book(1, x: 20),
      book(2, x: 42),
      const ShelfItem(id: 3, width: 60, height: 200, x: 100),
    ];
    final xs = settlePositions(items, 300);
    final poses = restPoses(items, xs, 300, sides: {1: 1, 2: 1, 3: -1});
    // 3 sola yatıyor ve daha ağır: ikisini de sola iter.
    expect([for (final p in poses) p.side], [-1, -1, -1]);
  });

  test('sıradaki kitap yatık komşusuna değecek kadar yatar', () {
    // 2 sağ tahtaya, 1 ona yaslanır: 1'in üst köşesi 2'nin yüzündedir.
    final items = [book(1, x: 200), book(2, x: 240)];
    final xs = settlePositions(items, 300);
    final poses = restPoses(items, xs, 300, sides: {1: 1, 2: 1});
    final a2 = -poses[1].angle, a1 = -poses[0].angle;
    expect(a1, greaterThan(a2));
    // 1'in sağ üst köşesi.
    final px = xs[0] + 20 + 200 * math.sin(a1);
    final py = 200 * math.cos(a1);
    // 2'nin sol yüzü: x = c + y·tan(a2).
    final c = xs[1] + 20 - 20 / math.cos(a2);
    expect(px, closeTo(c + py * math.tan(a2), 1e-6));
  });

  test('aradan kitap alınınca dik duranlar açılan boşluğa düşer', () {
    // 1 ile 3 dik, 2 aralarındaydı ve alındı: 3'ün solunda boşluk var,
    // sağı tahtaya uzak; sola, 1'e yatar.
    final items = [book(1, x: 0), book(3, x: 60)];
    final xs = settlePositions(items, 300);
    final poses = restPoses(items, xs, 300, sides: {1: 0, 3: 0});
    expect(poses[0].side, 0); // sol tahtaya bitişik, sağı uzak
    expect(poses[1].side, -1);
    expect(poses[1].angle, greaterThan(0));
  });

  test('ağır kitap dik duran hafif komşusunu boşluğa devirir', () {
    // 2 ince ve dik, solunda boşluk var; 3 kalın, sola 2'ye yaslanmış.
    final items = [
      book(1, x: 0),
      book(2, x: 80, w: 15),
      book(3, x: 140, w: 40),
    ];
    final xs = settlePositions(items, 300);
    final poses = restPoses(items, xs, 300, sides: {1: 0, 2: 0, 3: -1});
    expect(poses[1].side, -1);
    expect(poses[2].side, -1);
  });

  test('hafif kitap çok ağır dik komşusunu deviremez', () {
    final items = [
      book(1, x: 0),
      book(2, x: 50, w: 80),
      book(3, x: 160, w: 15),
    ];
    final xs = settlePositions(items, 300);
    final poses = restPoses(items, xs, 300, sides: {1: 0, 2: 0, 3: -1});
    expect(poses[1].side, 0);
    expect(poses[2].side, -1);
  });

  test('tabanı değdiği komşu ondan uzağa yatarsa dik kitap o yana düşer', () {
    // 2 sola yatık; 3'ün tabanı 2'ye bitişik, sağında geniş boşluk var.
    final items = [book(1, x: 0), book(2, x: 120), book(3, x: 140)];
    final xs = settlePositions(items, 330);
    final poses = restPoses(items, xs, 330, sides: {1: 0, 2: -1, 3: 0});
    expect(poses[2].side, isNot(0));
  });

  test('araya konan hafif kitabı, ona yaslanan ağır kitap iter', () {
    // 3 kalın, sola yatık; 2 ince ve 3'ün az önündeki boşluğa konuyor,
    // solunda 1'e kadar boşluk var: 3 onu sola, 1'e doğru yatırır.
    final items = [
      book(1, x: 0),
      book(2, x: 100, w: 18),
      const ShelfItem(id: 3, width: 32, height: 200, x: 128),
    ];
    final xs = settlePositions(items, 330);
    final poses = restPoses(items, xs, 330, sides: {1: 0, 3: -1});
    expect(poses[1].side, -1);
    expect(poses[2].side, -1);
  });

  test('yaslanan grup bitişik dik kitapları birlikte devirir', () {
    // 2, 3, 4 dik ve bitişik, 2'nin solunda boşluk; 5 ve 6 sola yatık.
    final items = [
      book(2, x: 40),
      book(3, x: 60),
      book(4, x: 80),
      book(5, x: 112),
      book(6, x: 140, w: 30),
    ];
    final xs = settlePositions(items, 330);
    final poses = restPoses(
      items,
      xs,
      330,
      sides: {2: 0, 3: 0, 4: 0, 5: -1, 6: -1},
    );
    expect([for (final p in poses) p.side], [-1, -1, -1, -1, -1]);
  });
}
