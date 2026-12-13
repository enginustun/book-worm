import 'dart:io';

import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/core/files/app_files.dart';
import 'package:bookworm/core/ocr/page_image_compressor.dart';
import 'package:bookworm/core/providers.dart';
import 'package:bookworm/features/settings/storage_section.dart';
import 'package:bookworm/features/settings/tidy_existing.dart';
import 'package:bookworm/l10n/app_localizations.dart';
import 'package:bookworm/widgets/file_size.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory root;
  late AppFiles files;

  setUp(() {
    root = Directory.systemTemp.createTempSync('storage_test');
    files = AppFiles.at(p.join(root.path, 'docs'));
  });
  tearDown(() => root.deleteSync(recursive: true));

  File at(String relative) => File(files.resolve(relative));

  Future<String> addPage(String content, {int bookId = 1}) {
    final temp = File(p.join(root.path, 'tmp.jpg'))..writeAsStringSync(content);
    return files.savePageImage(temp.path, bookId: bookId);
  }

  /// Küçük kopya yerine "küçük" yazar.
  Future<bool> shrink(String path, String output) async {
    await File(output).writeAsString('small');
    return true;
  }

  test('boyut okunur yazılır', () {
    expect(fileSizeLabel(0, 'tr'), '0 KB');
    expect(fileSizeLabel(300, 'tr'), '1 KB');
    expect(fileSizeLabel(640000, 'tr'), '640 KB');
    expect(fileSizeLabel(999600, 'tr'), '1 MB');
    expect(fileSizeLabel(3440000, 'tr'), '3,4 MB');
    expect(fileSizeLabel(3440000, 'en'), '3.4 MB');
    expect(fileSizeLabel(84200000, 'tr'), '84 MB');
    expect(fileSizeLabel(1240000000, 'tr'), '1,2 GB');
  });

  test('sayfa fotoğrafı taşınır, geçici kopya kalmaz', () async {
    final page = await addPage('page');
    expect(at(page).readAsStringSync(), 'page');
    expect(File(p.join(root.path, 'tmp.jpg')).existsSync(), isFalse);
  });

  test('sıkıştırınca orijinal saklanır, sayfanın yolu değişmez', () async {
    final page = await addPage('original');
    final compressor = PageImageCompressor(files, compress: shrink);
    expect(await compressor.compress(page), isTrue);
    expect(at(page).readAsStringSync(), 'small');
    final original = AppFiles.originalOf(page)!;
    expect(at(original).readAsStringSync(), 'original');
    expect(await files.bestPageImage(page), original);
    // İkinci kez sıkıştırılsa da orijinalin üstüne yazılmaz.
    await Future.wait([compressor.compress(page), compressor.compress(page)]);
    expect(at(original).readAsStringSync(), 'original');
    expect(at(page).parent.listSync(), hasLength(1));
  });

  test('gerek yoksa ya da hata olursa fotoğraf olduğu gibi kalır', () async {
    final page = await addPage('original');
    final skip = PageImageCompressor(files, compress: (_, _) async => false);
    expect(await skip.compress(page), isFalse);
    final broken = PageImageCompressor(
      files,
      compress: (_, output) async {
        await File(output).writeAsString('half');
        throw const FileSystemException('disk dolu');
      },
    );
    await expectLater(broken.compress(page), throwsException);
    // Hatadan sonra sıra takılmaz.
    await expectLater(broken.compress(page), throwsException);
    expect(at(page).readAsStringSync(), 'original');
    expect(at(page).parent.listSync(), hasLength(1));
    expect(at(AppFiles.originalOf(page)!).existsSync(), isFalse);
  });

  test('sıkıştırırken silinen sayfa geri gelmez', () async {
    final page = await addPage('original');
    final compressor = PageImageCompressor(
      files,
      compress: (path, output) async {
        await shrink(path, output);
        await files.deleteIfExists(page);
        return true;
      },
    );
    expect(await compressor.compress(page), isFalse);
    expect(at(page).parent.listSync(), isEmpty);
  });

  test('sayfa silinince orijinali de silinir', () async {
    final page = await addPage('original');
    await PageImageCompressor(files, compress: shrink).compress(page);
    await files.deleteIfExists(page);
    expect(at(page).existsSync(), isFalse);
    expect(at(AppFiles.originalOf(page)!).existsSync(), isFalse);
  });

  test('kitabın boyutu ve orijinalleri silme', () async {
    final page = await addPage('original'); // 8 bayt
    await addPage('other', bookId: 2); // 5 bayt
    at('books/cover_1.jpg').writeAsStringSync('cov');
    Future<int> size() =>
        files.bookSize(1, covers: ['books/cover_1.jpg', null, 'books/yok.jpg']);
    expect(await size(), 11);
    await PageImageCompressor(files, compress: shrink).compress(page);
    expect(await size(), 16);
    expect(await files.booksSize(), 21);
    expect(await files.originalsSize(), 8);
    await files.deleteOriginals();
    expect(await size(), 8);
    expect(await files.originalsSize(), 0);
    expect(at(page).readAsStringSync(), 'small');
    expect(await files.bookSize(99), 0);
  });

  testWidgets('orijinaller yalnız onaylanınca silinir', (tester) async {
    var total = 90000000;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appFilesProvider.overrideWithValue(files),
          storageUsageProvider.overrideWith((ref) async {
            ref.watch(storageChangesProvider);
            return (total: total, originals: total - 10000000);
          }),
        ],
        child: const MaterialApp(
          locale: Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: StorageSection()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('90 MB · 80 MB orijinal sayfa fotoğrafı'), findsOneWidget);

    final original = at('books/1/originals/1.jpg')..createSync(recursive: true);
    await tester.tap(find.byKey(const ValueKey('delete_originals')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(original.existsSync(), isTrue);

    await tester.tap(find.byKey(const ValueKey('delete_originals')));
    await tester.pumpAndSettle();
    total = 10000000;
    await tester.runAsync(() async {
      await tester.tap(find.text('Sil'));
      await tester.pump();
      // Silme bitip ekran yenilenene dek (gerçek dosya işlemi).
      final button = find.byKey(const ValueKey('delete_originals'));
      for (var i = 0; i < 100 && button.evaluate().isNotEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
      }
    });
    await tester.pumpAndSettle();
    expect(original.existsSync(), isFalse);
    expect(find.byKey(const ValueKey('delete_originals')), findsNothing);
  });

  testWidgets('var olan sayfalar: kitap seçilir, geri alma sunulur', (
    tester,
  ) async {
    Book book(int id, String title) => Book(
      id: id,
      title: title,
      author: '',
      language: 'en',
      scanStatus: ScanStatus.none,
      createdAt: DateTime(2026),
    );
    BookPage page(int id, int bookId, TidyState? tidy) => BookPage(
      id: id,
      bookId: bookId,
      sortIndex: id,
      pageNoManual: false,
      imagePath: 'books/$bookId/pages/$id.jpg',
      ocrText: '',
      tidy: tidy,
      ocrStatus: OcrStatus.done,
      isToc: false,
      createdAt: DateTime(2026),
    );
    final work = _FakeTidy();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appFilesProvider.overrideWithValue(files),
          storageUsageProvider.overrideWith(
            (ref) async => (total: 1000, originals: 0),
          ),
          tidyExistingProvider.overrideWith(() => work),
          booksProvider.overrideWith(
            (ref) => Stream.value([book(1, 'I, Robot'), book(2, 'Dune')]),
          ),
          pagesProvider(1).overrideWith(
            (ref) => Stream.value([
              page(1, 1, TidyState.done),
              page(2, 1, null),
              page(3, 1, TidyState.skipped),
            ]),
          ),
          pagesProvider(2).overrideWith(
            (ref) => Stream.value([page(4, 2, TidyState.reverted)]),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: StorageSection()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> open() async {
      await tester.tap(find.byKey(const ValueKey('tidy_existing')));
      await tester.pumpAndSettle();
    }

    await open();
    expect(find.text('1 / 3 sayfa düzenli'), findsOneWidget);
    // Tek tek geri alınmış sayfadan başka sayfası olmayan kitap seçilemez.
    expect(
      tester.widget<ListTile>(find.byKey(const ValueKey('tidy_book_2'))).onTap,
      isNull,
    );
    expect(find.byKey(const ValueKey('untidy_book_2')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('tidy_book_1')));
    await tester.pumpAndSettle();
    await open();
    await tester.tap(find.byKey(const ValueKey('untidy_book_1')));
    await tester.pumpAndSettle();
    expect(work.calls, ['start [1]', 'undo 1']);
  });
}

class _FakeTidy extends TidyExisting {
  final calls = <String>[];

  @override
  Future<void> start(List<int> bookIds) async => calls.add('start $bookIds');

  @override
  Future<void> undo(int bookId) async => calls.add('undo $bookId');
}
