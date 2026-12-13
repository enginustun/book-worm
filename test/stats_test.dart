import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/core/srs/sm2.dart';
import 'package:bookworm/core/stats/page_dwell.dart';
import 'package:bookworm/core/stats/reading_timer.dart';
import 'package:bookworm/core/stats/streak.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

ActivityDay day(DateTime d, {int s = 0, int c = 0}) =>
    ActivityDay(day: AppDatabase.dayKey(d), readSeconds: s, cardsReviewed: c);

void main() {
  final now = DateTime(2026, 12, 11, 15);
  DateTime ago(int n) => DateTime(2026, 12, 11 - n);

  test('seri: bugün etkin değilse dünden sayılır, boşlukta biter', () {
    final days = {
      for (final a in [
        day(ago(1), s: 120),
        day(ago(2), c: 3),
        day(ago(3), s: 30), // bir dakikadan az: sayılmaz
        day(ago(4), s: 600),
        day(ago(5), s: 600),
        day(ago(6), s: 600),
      ])
        a.day: a,
    };
    expect(currentStreak(days, now), 2);
    days[AppDatabase.dayKey(now)] = day(now, c: 1);
    expect(currentStreak(days, now), 3);
    expect(bestStreak(days), 3);
    final week = lastWeek(days, now);
    expect(week.length, 7);
    expect(week.last.$3, 1);
    expect(week.first.$2, 600);
  });

  test('okuma sayacı: boşta kalınca saymaz, dakikada bir kaydeder', () {
    var t = DateTime(2026);
    final flushed = <int>[];
    final timer = ReadingTimer(onFlush: flushed.add, clock: () => t);
    for (var i = 0; i < 4; i++) {
      t = t.add(const Duration(seconds: 15));
      timer.tickNow();
    }
    expect(flushed, [60]);
    // 4 dakika dokunulmadı: sayılmaz.
    t = t.add(const Duration(minutes: 4));
    timer.tickNow();
    timer.touch();
    t = t.add(const Duration(seconds: 15));
    timer.tickNow();
    timer.setActive(false);
    timer.tickNow();
    timer.dispose();
    expect(flushed, [60, 15]);
  });

  test('etkinlik ve okuma ilerlemesi veritabanında', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final t = DateTime.now();
    await db.addActivity(t, seconds: 90);
    await db.addActivity(t, seconds: 30);
    final card = await db.addCard(
      CardsCompanion.insert(
        surfaceForm: 'run',
        lemma: 'run',
        meaning: 'koşmak',
      ),
    );
    final c = (await db.watchCards().first).firstWhere((c) => c.id == card);
    await db.reviewCard(c, ReviewGrade.good);
    final days = await db.watchActivity().first;
    final today = days[AppDatabase.dayKey(t)]!;
    expect(today.readSeconds, 120);
    expect(today.cardsReviewed, 1);

    final book = await db.addBook(BooksCompanion.insert(title: 'B'));
    final ids = <int>[];
    for (var i = 0; i < 4; i++) {
      ids.add(await db.addPage(book, 'p$i.jpg'));
    }
    expect((await db.watchReadingProgress().first)[book], isNull);
    // Sona kaydırmak ilerleme saymaz.
    await db.saveReadingPosition(book, ids[3]);
    expect((await db.watchReadingProgress().first)[book], 0.0);
    // Yalnız yeterince durulan sayfalar okunmuş sayılır; süre birikir.
    await db.addPageReadTime(book, ids[0], 5, needed: 10, seenAll: true);
    expect((await db.watchReadingProgress().first)[book], 0.0);
    await db.addPageReadTime(book, ids[0], 5, needed: 10, seenAll: true);
    await db.addPageReadTime(book, ids[1], 12, needed: 10, seenAll: true);
    await db.addPageReadTime(book, ids[2], 1, needed: 10, seenAll: true);
    // Süre doldu ama sonu görülmedi: sayılmaz; sonu görülünce sayılır.
    await db.addPageReadTime(book, ids[3], 20, needed: 10, seenAll: false);
    expect(await db.readPageIds(book), {ids[0], ids[1]});
    await db.addPageReadTime(book, ids[3], 0, needed: 10, seenAll: true);
    expect(await db.readPageIds(book), {ids[0], ids[1], ids[3]});
    await db.markPageUnread(ids[3]);
    expect((await db.watchReadingProgress().first)[book], 0.5);
    expect(await db.readPageIds(book), {ids[0], ids[1]});
    await db.updateBook(book, const BooksCompanion(totalPages: Value(10)));
    expect((await db.watchReadingProgress().first)[book], 0.2);
  });

  test('okuma için gereken süre kelime sayısından', () {
    expect(wordCount('Hello, world — it’s 2026!'), 5);
    expect(requiredReadSeconds(0), 2);
    expect(requiredReadSeconds(19), 2);
    expect(requiredReadSeconds(20), 6);
    expect(requiredReadSeconds(250), 75);
    expect(requiredReadSeconds(1000), 120);
  });

  test(
    'sayfa süresi: sayfa değişince kaydeder, boşta ve arka planda saymaz',
    () {
      var t = DateTime(2026);
      var listening = false;
      final flushed = <(int, int)>[];
      final dwell = PageDwell(
        onFlush: (p, s) => flushed.add((p, s)),
        listening: () => listening,
        clock: () => t,
        startTimer: false,
      );
      void seconds(int n) {
        for (var i = 0; i < n; i++) {
          t = t.add(const Duration(seconds: 1));
          dwell.tick();
        }
      }

      seconds(3); // sayfa yok
      dwell.page = 1;
      seconds(2);
      dwell.page = 2; // hızlı geçiş: 2 sn
      seconds(7); // 5 sn'de bir kaydeder
      expect(flushed, [(1, 2), (2, 5)]);
      // 3 dakikadan uzun dokunulmazsa saymaz, sesli okumada sayar.
      t = t.add(const Duration(minutes: 4));
      seconds(3);
      listening = true;
      seconds(1);
      dwell.setActive(false);
      seconds(4);
      dwell.setActive(true);
      seconds(1);
      dwell.dispose();
      expect(flushed, [(1, 2), (2, 5), (2, 3), (2, 1)]);
    },
  );
}
