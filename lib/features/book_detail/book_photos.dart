import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/files/app_files.dart';
import '../../core/lookup/book_lookup.dart';
import '../../core/providers.dart';
import '../../core/settings/app_settings.dart';
import '../../l10n/app_localizations.dart';
import '../scanner/page_camera.dart';
import '../shelf_scan/cover_options_sheet.dart';
import '../spine/spine_capture.dart';

/// Kitabın fotoğrafları.
enum BookPhoto { front, back, spine }

/// Fotoğraflar penceresinde seçilen iş.
sealed class BookPhotoAction {
  const BookPhotoAction();
}

/// Fotoğrafı kamerayla (yeniden) çek.
class RetakePhoto extends BookPhotoAction {
  const RetakePhoto(this.photo);

  final BookPhoto photo;
}

/// Ön kapağı internetten getir.
class FetchCoverOnline extends BookPhotoAction {
  const FetchCoverOnline();
}

/// Kitabın ön kapak, arka kapak ve sırt fotoğraflarını yeniden çekme (yoksa
/// ekleme) ve kapağı internetten getirme seçenekleri. İnternet seçeneği
/// yalnız ayarlarda internet özellikleri açıksa görünür.
Future<BookPhotoAction?> showBookPhotosSheet(BuildContext context, Book book) =>
    showModalBottomSheet<BookPhotoAction>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (context) => Consumer(
        builder: (context, ref, _) {
          final l10n = AppLocalizations.of(context);
          final online = ref.watch(
            settingsProvider.select((s) => s.internetFeatures),
          );
          Widget item(
            String key,
            IconData icon,
            String text,
            BookPhotoAction a,
          ) => ListTile(
            key: ValueKey(key),
            leading: Icon(icon),
            title: Text(text),
            onTap: () => Navigator.of(context).pop(a),
          );
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                item(
                  'photo_front',
                  Icons.photo_camera_outlined,
                  book.coverPath == null
                      ? l10n.addFrontCover
                      : l10n.retakeFrontCover,
                  const RetakePhoto(BookPhoto.front),
                ),
                if (online)
                  item(
                    'photo_front_online',
                    Icons.cloud_download_outlined,
                    l10n.fetchCoverOnline,
                    const FetchCoverOnline(),
                  ),
                item(
                  'photo_back',
                  Icons.flip_outlined,
                  book.backCoverPath == null
                      ? l10n.addBackCover
                      : l10n.retakeBackCover,
                  const RetakePhoto(BookPhoto.back),
                ),
                item(
                  'photo_spine',
                  Icons.view_agenda_outlined,
                  book.spinePath == null ? l10n.addSpine : l10n.retakeSpine,
                  const RetakePhoto(BookPhoto.spine),
                ),
              ],
            ),
          );
        },
      ),
    );

/// Fotoğrafı kamerayla çeker, kaydeder ve eskisini siler. Değişen kitabı
/// döndürür; vazgeçilirse null.
Future<Book?> retakeBookPhoto(
  BuildContext context,
  WidgetRef ref,
  Book book,
  BookPhoto photo,
) async {
  final l10n = AppLocalizations.of(context);
  // Sayfa bu arada kapanabilir: ref beklemeden önce okunur.
  final files = ref.read(appFilesProvider);
  final db = ref.read(databaseProvider);
  final String? path;
  if (photo == BookPhoto.spine) {
    path = await captureSpine(context);
  } else {
    path = await Navigator.of(context, rootNavigator: true).push<String>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => CaptureImageScreen(
          title: photo == BookPhoto.front
              ? l10n.stepFrontCover
              : l10n.stepBackCover,
        ),
      ),
    );
  }
  if (path == null) return null;
  return _store(files, db, book, photo, path);
}

/// Kapak internette arandı: takılan kitap ya da kullanıcıya gösterilecek not.
typedef CoverFetch = ({Book? book, String? note});

/// Ada ve yazara göre internette kapak arar, bulunan kapakları (diğer
/// baskılarınkiler dahil) listeler; seçilen kapağı indirip kitaba takar.
/// Vazgeçilirse ikisi de null.
Future<CoverFetch> fetchCoverOnline(
  BuildContext context,
  WidgetRef ref,
  Book book,
) async {
  final l10n = AppLocalizations.of(context);
  final lookup = ref.read(bookLookupProvider);
  final files = ref.read(appFilesProvider);
  final db = ref.read(databaseProvider);
  try {
    final match = await lookup.find(book.title, book.author);
    if (!context.mounted) return (book: null, note: null);
    if (match == null) return (book: null, note: l10n.coverNotFound);
    final picked = await showCoverOptions(
      context,
      selectedUrl: match.coverUrl,
      title: l10n.pickFrontCover,
      minCovers: 1,
      load: () async {
        try {
          return await lookup.coverOptions(match, book.title, book.author);
        } catch (e) {
          // Diğer baskılar alınamadı: bulunan kapak yine seçilebilir.
          debugPrint('Diğer kapaklar alınamadı: $e');
          return [match.cover];
        }
      },
    );
    if (picked == null) return (book: null, note: null);
    final String temp;
    try {
      temp = await lookup.downloadCover(picked.url);
    } catch (e) {
      debugPrint('Kapak indirilemedi: $e');
      return (book: null, note: l10n.coverDownloadFailed);
    }
    var updated = await _store(files, db, book, BookPhoto.front, temp);
    // Baskının başka görseli varsa (çoğu zaman arka kapak) o da seçilebilir.
    if (picked.extraImages.isNotEmpty && context.mounted) {
      final back = await showCoverOptions(
        context,
        selectedUrl: '',
        title: l10n.pickBackCover,
        minCovers: 1,
        load: () async => [
          for (final url in picked.extraImages)
            CoverOption(url: url, source: picked.source, year: picked.year),
        ],
      );
      if (back != null) {
        try {
          final temp = await lookup.downloadCover(back.url);
          updated = await _store(files, db, updated, BookPhoto.back, temp);
        } catch (e) {
          debugPrint('Arka kapak indirilemedi: $e');
          return (book: updated, note: l10n.coverDownloadFailed);
        }
      }
    }
    return (book: updated, note: null);
  } catch (e) {
    debugPrint('Kapak aranamadı: $e');
    return (book: null, note: l10n.onlineFailed);
  }
}

Future<Book> _store(
  AppFiles files,
  AppDatabase db,
  Book book,
  BookPhoto photo,
  String tempPath,
) async {
  final saved = await files.saveBookImage(
    tempPath,
    name: switch (photo) {
      BookPhoto.front => 'cover',
      BookPhoto.back => 'back',
      BookPhoto.spine => 'spine',
    },
  );
  final (changes, old, updated) = switch (photo) {
    BookPhoto.front => (
      BooksCompanion(coverPath: Value(saved)),
      book.coverPath,
      book.copyWith(coverPath: Value(saved)),
    ),
    BookPhoto.back => (
      BooksCompanion(backCoverPath: Value(saved)),
      book.backCoverPath,
      book.copyWith(backCoverPath: Value(saved)),
    ),
    BookPhoto.spine => (
      BooksCompanion(spinePath: Value(saved)),
      book.spinePath,
      book.copyWith(spinePath: Value(saved)),
    ),
  };
  await db.updateBook(book.id, changes);
  await files.deleteIfExists(old);
  return updated;
}
