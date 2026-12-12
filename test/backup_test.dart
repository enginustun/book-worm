import 'dart:io';

import 'package:bookworm/core/backup/backup.dart';
import 'package:bookworm/core/backup/card_export.dart';
import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/core/files/app_files.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  test('yedek alınır, açılışta geri yüklenir', () async {
    final tmp = await Directory.systemTemp.createTemp('lw_backup');
    addTearDown(() => tmp.delete(recursive: true));
    final root = p.join(tmp.path, 'docs');
    final files = AppFiles.at(root);
    final img = File(files.resolve('books/1/pages/a.jpg'));
    await img.create(recursive: true);
    await img.writeAsString('resim');
    final db = AppDatabase(
      NativeDatabase(File(p.join(root, 'bookworm.sqlite'))),
    );
    final id = await db.addBook(BooksCompanion.insert(title: 'I, Robot'));
    await db.addCard(
      CardsCompanion.insert(
        bookId: Value(id),
        surfaceForm: 'robots',
        lemma: 'robot',
        meaning: 'robot',
      ),
    );
    final zip = await createBackup(db, files, tempDir: tmp.path);
    expect(File(zip).existsSync(), isTrue);

    // Veriler değişir, sonra yedek geri yüklenir.
    await db.deleteBook(id);
    await img.delete();
    await db.close();
    await stageRestore(zip, files);
    await applyPendingRestore(root);

    final restored = AppDatabase(
      NativeDatabase(File(p.join(root, 'bookworm.sqlite'))),
    );
    addTearDown(restored.close);
    expect((await restored.watchBooks().first).single.title, 'I, Robot');
    expect((await restored.watchCards().first).single.lemma, 'robot');
    expect(await img.readAsString(), 'resim');
    expect(Directory(p.join(root, 'restore_pending')).existsSync(), isFalse);
  });

  test('yedek olmayan dosya reddedilir', () async {
    final tmp = await Directory.systemTemp.createTemp('lw_backup');
    addTearDown(() => tmp.delete(recursive: true));
    final bad = File(p.join(tmp.path, 'x.zip'))..writeAsStringSync('nope');
    expect(
      () => stageRestore(bad.path, AppFiles.at(tmp.path)),
      throwsFormatException,
    );
  });

  final card = VocabCard(
    id: 1,
    surfaceForm: 'running',
    lemma: 'run',
    sourceLanguage: 'en',
    targetLanguage: 'tr',
    meaning: 'koşmak; çalıştırmak',
    contextSentence: 'He was running, "fast".',
    exampleSource: 'I run.',
    exampleTarget: 'Koşarım.',
    status: 'new',
    createdAt: DateTime(2026),
    ease: 2.5,
    interval: 0,
    repetitions: 0,
    lapses: 0,
    bookId: 3,
  );

  test('CSV', () {
    final csv = cardsToCsv([card], {3: 'I, Robot'});
    expect(csv.startsWith('﻿word,form,meaning'), isTrue);
    expect(
      csv,
      contains(
        'run,running,koşmak; çalıştırmak,"He was running, ""fast"".",'
        'I run.,Koşarım.,"I, Robot",new,',
      ),
    );
  });

  test('Anki', () {
    final txt = cardsToAnki([card]);
    expect(txt, startsWith('#separator:tab\n#html:true\n'));
    expect(
      txt,
      contains(
        '<b>run</b><br><br><i>He was <b>running</b>, "fast".</i>\t'
        'koşmak<br><br>çalıştırmak<br><br>I run.<br><small>Koşarım.</small>\tLingoWorm',
      ),
    );
  });
}
