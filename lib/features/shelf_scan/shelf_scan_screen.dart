import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/dictionary/dictionary.dart';
import '../../core/languages/languages.dart';
import '../../core/lookup/book_lookup.dart';
import '../../core/ocr/vision_ocr.dart';
import '../../core/providers.dart';
import '../../core/settings/app_settings.dart';
import '../../l10n/app_localizations.dart';
import '../scanner/page_camera.dart';
import '../spine/corner_editor.dart';
import 'cover_options_sheet.dart';
import 'spine_text.dart';

/// Raftan toplu ekleme: rafın fotoğrafı çekilir, sırtlar ve üstlerindeki
/// yazılar bulunur; her sırt için ad ve yazar tahmin edilir, kitaplıkta
/// olanlar işaretlenir. Seçilenler sırt fotoğraflarıyla, fotoğraftaki
/// sırayla bir rafa eklenir. Ayar açıksa ad ve yazarla internette kapak
/// aranır; bulunan kapak kullanıcı onaylarsa kitaba eklenir.
class ShelfScanScreen extends ConsumerStatefulWidget {
  const ShelfScanScreen({super.key, this.photo});

  /// Testler için: kamera atlanır, bu fotoğraf taranır.
  @visibleForTesting
  final String? photo;

  @override
  ConsumerState<ShelfScanScreen> createState() => _ShelfScanScreenState();
}

class _Candidate {
  _Candidate({
    required this.corners,
    required this.cropPath,
    required String title,
    required String author,
    required this.existing,
  }) : title = TextEditingController(text: title),
       author = TextEditingController(text: author),
       selected = existing == null && title.isNotEmpty;

  List<Offset> corners;
  String cropPath;
  final TextEditingController title;
  final TextEditingController author;
  final Book? existing;
  bool selected;

  /// İnternette bulunan kitap ve indirilen kapağı (geçici dosya).
  BookMatch? match;
  String? coverFile;

  /// Kaydederken kapak eklensin mi.
  bool useCover = false;
  bool searching = false;

  /// "Diğer kapaklar" bir kez açılınca saklanır, yeniden aranmaz.
  List<CoverOption>? covers;

  void dispose() {
    title.dispose();
    author.dispose();
  }
}

class _ShelfScanScreenState extends ConsumerState<ShelfScanScreen> {
  String? _photo;
  bool _busy = false;
  List<_Candidate> _items = [];

  /// Fotoğraf değişince süren arama bırakılsın diye artar.
  int _lookupRun = 0;

  @override
  void initState() {
    super.initState();
    if (widget.photo case final p?) _onCaptured([p]);
  }

  @override
  void dispose() {
    _lookupRun++;
    for (final c in _items) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _onCaptured(List<String> paths) async {
    setState(() {
      _photo = paths.first;
      _busy = true;
    });
    final items = <_Candidate>[];
    try {
      final language = languageByCode(
        ref.read(settingsProvider).defaultBookLanguage,
      );
      final spines = await DocumentDetector.detectShelfSpines(
        paths.first,
        languages: [language.visionCode],
      );
      Dictionary? dict;
      try {
        dict = await ref.read(dictionaryProvider.future);
      } catch (_) {}
      bool isWord(String w) => dict != null && !dict.lookup(w).isEmpty;

      final books = await ref.read(databaseProvider).getBooks();
      for (final s in spines) {
        final guess = guessTitleAuthor([
          for (final (t, size) in s.lines) SpineLine(t, size),
        ], isWord: isWord);
        final crop = await DocumentDetector.cropQuad(
          paths.first,
          s.corners,
          tall: true,
        );
        items.add(
          _Candidate(
            corners: s.corners,
            cropPath: crop,
            title: guess.title,
            author: guess.author,
            existing: books
                .where((b) => sameTitle(b.title, guess.title))
                .firstOrNull,
          ),
        );
      }
    } catch (e) {
      debugPrint('Raf taranamadı: $e');
    }
    if (!mounted) return;
    setState(() {
      _items = items;
      _busy = false;
    });
    _lookupAll();
  }

  /// Kitaplıkta olmayan adayların kapağını sırayla arar. İnternet yoksa
  /// ilk hatada bırakır; tarama akışı aramadan bağımsız sürer.
  Future<void> _lookupAll() async {
    if (!ref.read(settingsProvider).coverLookupAllowed) return;
    final run = ++_lookupRun;
    for (final c in [..._items]) {
      if (run != _lookupRun || !mounted) return;
      if (c.existing != null || c.title.text.trim().isEmpty) continue;
      try {
        await _lookup(c, run);
      } catch (e) {
        debugPrint('Kapak aranamadı: $e');
        return;
      }
    }
  }

  /// Ad ya da yazar elle düzeltilince yeniden arar.
  Future<void> _relookup(_Candidate c) async {
    if (!ref.read(settingsProvider).coverLookupAllowed || c.searching) return;
    if (c.title.text.trim().isEmpty) return;
    try {
      await _lookup(c, _lookupRun);
    } catch (e) {
      debugPrint('Kapak aranamadı: $e');
    }
  }

  Future<void> _lookup(_Candidate c, int run) async {
    final lookup = ref.read(bookLookupProvider);
    setState(() => c.searching = true);
    BookMatch? match;
    String? file;
    try {
      match = await lookup.find(c.title.text.trim(), c.author.text.trim());
      if (match != null) {
        try {
          file = await lookup.downloadCover(match.coverUrl);
        } catch (e) {
          debugPrint('Kapak indirilemedi: $e');
          match = null;
        }
      }
    } finally {
      if (mounted && run == _lookupRun) {
        setState(() {
          c.searching = false;
          c.match = match;
          c.covers = null;
          c.coverFile = file;
          c.useCover = match?.confident ?? false;
        });
      }
    }
  }

  /// Bulunan kitabın diğer baskılarının kapaklarını gösterir; seçileni
  /// indirip kitaba takar.
  Future<void> _pickCover(_Candidate c) async {
    final match = c.match;
    if (match == null || c.searching) return;
    final lookup = ref.read(bookLookupProvider);
    final title = c.title.text.trim(), author = c.author.text.trim();
    final picked = await showCoverOptions(
      context,
      selectedUrl: match.coverUrl,
      load: () async =>
          c.covers ??= await lookup.coverOptions(match, title, author),
    );
    // Bu arada yeniden arandıysa seçim eski kitaba aittir.
    if (picked == null || !mounted || c.match != match || c.searching) return;
    if (picked.url == match.coverUrl) {
      setState(() => c.useCover = true);
      return;
    }
    final run = _lookupRun;
    setState(() => c.searching = true);
    String? file;
    try {
      file = await lookup.downloadCover(picked.url);
    } catch (e) {
      debugPrint('Kapak indirilemedi: $e');
    }
    if (!mounted || run != _lookupRun) return;
    setState(() {
      c.searching = false;
      if (file != null) {
        c.match = match.copyWith(cover: picked);
        c.coverFile = file;
        c.useCover = true;
      }
    });
    if (file == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).coverDownloadFailed),
        ),
      );
    }
  }

  void _retake() => setState(() {
    _lookupRun++;
    for (final c in _items) {
      c.dispose();
    }
    _items = [];
    _photo = null;
  });

  Future<void> _adjust(_Candidate c) async {
    final corners = await Navigator.of(context).push<List<Offset>>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _AdjustSpineScreen(photo: _photo!, corners: c.corners),
      ),
    );
    if (corners == null) return;
    final crop = await DocumentDetector.cropQuad(_photo!, corners, tall: true);
    if (!mounted) return;
    setState(() {
      c.corners = corners;
      c.cropPath = crop;
    });
  }

  Future<void> _save() async {
    final chosen = [
      for (final c in _items)
        if (c.selected && c.title.text.trim().isNotEmpty) c,
    ];
    if (chosen.isEmpty) return;
    setState(() => _busy = true);
    final db = ref.read(databaseProvider);
    final files = ref.read(appFilesProvider);
    final settings = ref.read(settingsProvider);
    final books = await db.getBooks();
    // Hedef raf: kitapların hepsinin yeri belliyse ilk boş raf, yoksa
    // yeni bir raf (fotoğraftaki raf tek rafta kalsın).
    final used = {for (final b in books) b.shelf};
    final allPlaced = !used.contains(null);
    var shelf = settings.shelfCount;
    for (final b in books) {
      if (b.shelf != null && b.shelf! >= shelf) shelf = b.shelf! + 1;
    }
    final firstEmpty = allPlaced
        ? List.generate(
            settings.shelfCount,
            (i) => i,
          ).where((i) => !used.contains(i)).firstOrNull
        : null;
    final target = firstEmpty ?? shelf;
    for (var i = 0; i < chosen.length; i++) {
      final c = chosen[i];
      final spine = await files.saveBookImage(c.cropPath, name: 'spine');
      final coverFile = c.coverFile;
      final cover = c.useCover && coverFile != null
          ? await files.saveBookImage(coverFile, name: 'cover')
          : null;
      await db.addBook(
        BooksCompanion.insert(
          title: c.title.text.trim(),
          author: Value(c.author.text.trim()),
          language: Value(settings.defaultBookLanguage),
          spinePath: Value(spine),
          coverPath: Value(cover),
          shelf: Value(target),
          shelfOrder: Value(i),
        ),
      );
    }
    final controller = ref.read(settingsProvider.notifier);
    if (target >= settings.shelfCount) {
      await controller.setShelfCount(target + 1);
    }
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.booksAddedToShelf(chosen.length))),
    );
    // En sonda: rozet kazandırıp kutlama penceresi açar; ekran kapanmadan
    // açılsaydı yukarıdaki pop bu ekranı değil o pencereyi kapatırdı.
    await controller.setShelfScanned();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final photo = _photo;
    final count = _items
        .where((c) => c.selected && c.title.text.trim().isNotEmpty)
        .length;
    return Scaffold(
      backgroundColor: photo == null ? Colors.black : null,
      appBar: AppBar(
        title: Text(l10n.shelfScan),
        backgroundColor: photo == null ? Colors.black : null,
        foregroundColor: photo == null ? Colors.white : null,
        actions: [
          if (photo != null && !_busy)
            IconButton(
              tooltip: l10n.retakePage,
              icon: const Icon(Icons.refresh),
              onPressed: _retake,
            ),
        ],
      ),
      body: photo == null
          ? PageCamera(
              hint: l10n.shelfScanHint,
              autoCapture: false,
              correct: false,
              onCaptured: _onCaptured,
            )
          : _busy
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(l10n.findingSpines),
                ],
              ),
            )
          : _items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l10n.noSpinesFound, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _retake,
                      icon: const Icon(Icons.refresh),
                      label: Text(l10n.retakePage),
                    ),
                  ],
                ),
              ),
            )
          : _Review(
              photo: photo,
              items: _items,
              onChanged: () => setState(() {}),
              onAdjust: _adjust,
              onLookup: _relookup,
              onPickCover: _pickCover,
            ),
      bottomNavigationBar: photo != null && !_busy && _items.isNotEmpty
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: FilledButton.icon(
                  key: const ValueKey('shelf_scan_add'),
                  onPressed: count == 0 ? null : _save,
                  icon: const Icon(Icons.shelves),
                  label: Text(l10n.addToShelfCount(count)),
                ),
              ),
            )
          : null,
    );
  }
}

class _Review extends StatelessWidget {
  const _Review({
    required this.photo,
    required this.items,
    required this.onChanged,
    required this.onAdjust,
    required this.onLookup,
    required this.onPickCover,
  });

  final String photo;
  final List<_Candidate> items;
  final VoidCallback onChanged;
  final void Function(_Candidate) onAdjust;
  final void Function(_Candidate) onLookup;
  final void Function(_Candidate) onPickCover;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        // Fotoğraf ve bulunan sırtlar, numaralı.
        Padding(
          padding: const EdgeInsets.all(12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Stack(
              children: [
                Image.file(
                  File(photo),
                  width: double.infinity,
                  errorBuilder: (_, _, _) => const SizedBox(height: 120),
                ),
                Positioned.fill(
                  child: CustomPaint(
                    painter: _SpinesPainter([
                      for (final c in items) (c.corners, c.selected),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text(
            l10n.shelfScanReviewHint,
            style: theme.textTheme.bodySmall,
          ),
        ),
        for (var i = 0; i < items.length; i++)
          _CandidateTile(
            key: ValueKey('candidate_$i'),
            index: i,
            item: items[i],
            onChanged: onChanged,
            onAdjust: () => onAdjust(items[i]),
            onLookup: () => onLookup(items[i]),
            onPickCover: () => onPickCover(items[i]),
          ),
      ],
    );
  }
}

class _CandidateTile extends StatelessWidget {
  const _CandidateTile({
    super.key,
    required this.index,
    required this.item,
    required this.onChanged,
    required this.onAdjust,
    required this.onLookup,
    required this.onPickCover,
  });

  final int index;
  final _Candidate item;
  final VoidCallback onChanged;
  final VoidCallback onAdjust;
  final VoidCallback onLookup;
  final VoidCallback onPickCover;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final existing = item.existing;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${index + 1}', style: theme.textTheme.labelSmall),
          const SizedBox(width: 6),
          Tooltip(
            message: l10n.adjustSpine,
            child: GestureDetector(
              onTap: onAdjust,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: Image.file(
                  File(item.cropPath),
                  key: ValueKey(item.cropPath),
                  width: 34,
                  height: 140,
                  fit: BoxFit.fill,
                  errorBuilder: (_, _, _) =>
                      const SizedBox(width: 34, height: 140),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: item.title,
                  decoration: InputDecoration(
                    labelText: l10n.bookTitle,
                    isDense: true,
                  ),
                  onChanged: (_) => onChanged(),
                  onSubmitted: (_) => onLookup(),
                ),
                TextField(
                  controller: item.author,
                  decoration: InputDecoration(
                    labelText: l10n.bookAuthor,
                    isDense: true,
                  ),
                  onSubmitted: (_) => onLookup(),
                ),
                if (item.searching)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      children: [
                        const SizedBox.square(
                          dimension: 12,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          l10n.coverLookupSearching,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  )
                else if ((item.match, item.coverFile) case (
                  final m?,
                  final file?,
                ))
                  _MatchRow(
                    index: index,
                    item: item,
                    match: m,
                    coverFile: file,
                    onChanged: onChanged,
                    onPickCover: onPickCover,
                  ),
                if (existing != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      l10n.alreadyInLibrary(existing.title),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.tertiary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Checkbox(
            value: item.selected,
            onChanged: (v) {
              item.selected = v ?? false;
              onChanged();
            },
          ),
        ],
      ),
    );
  }
}

/// İnternette bulunan kitap: kapak, ad, yazar ve "Kapağı kullan".
class _MatchRow extends StatelessWidget {
  const _MatchRow({
    required this.index,
    required this.item,
    required this.match,
    required this.coverFile,
    required this.onChanged,
    required this.onPickCover,
  });

  final int index;
  final _Candidate item;
  final BookMatch match;
  final String coverFile;
  final VoidCallback onChanged;
  final VoidCallback onPickCover;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall;
    final differs =
        match.title != item.title.text.trim() ||
        (match.author.isNotEmpty && match.author != item.author.text.trim());
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: onPickCover,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: Image.file(
                File(coverFile),
                width: 44,
                height: 66,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const SizedBox(width: 44, height: 66),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.coverLookupIsThis, style: theme.textTheme.labelSmall),
                Text(
                  match.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: small?.copyWith(fontWeight: FontWeight.w600),
                ),
                Text(
                  [
                    if (match.author.isNotEmpty) match.author,
                    if (match.year != null) '${match.year}',
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: small,
                ),
                Text(
                  match.source.label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.outline,
                  ),
                ),
                TextButton(
                  key: ValueKey('other_covers_$index'),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: onPickCover,
                  child: Text(l10n.otherCovers),
                ),
                if (differs)
                  TextButton(
                    key: ValueKey('apply_match_$index'),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () {
                      item.title.text = match.title;
                      if (match.author.isNotEmpty) {
                        item.author.text = match.author;
                      }
                      onChanged();
                    },
                    child: Text(l10n.coverLookupApplyInfo),
                  ),
              ],
            ),
          ),
          Column(
            children: [
              Checkbox(
                key: ValueKey('use_cover_$index'),
                value: item.useCover,
                onChanged: (v) {
                  item.useCover = v ?? false;
                  onChanged();
                },
              ),
              Text(l10n.coverLookupUseCover, style: theme.textTheme.labelSmall),
            ],
          ),
        ],
      ),
    );
  }
}

class _SpinesPainter extends CustomPainter {
  _SpinesPainter(this.spines);

  final List<(List<Offset>, bool)> spines;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < spines.length; i++) {
      final (corners, selected) = spines[i];
      final pts = [
        for (final c in corners) Offset(c.dx * size.width, c.dy * size.height),
      ];
      final color = selected ? Colors.lightGreenAccent : Colors.white70;
      canvas.drawPath(
        Path()..addPolygon(pts, true),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      final label = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: TextStyle(
            color: Colors.black,
            fontSize: 11,
            fontWeight: FontWeight.bold,
            background: Paint()..color = color,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, pts.first + const Offset(2, 2));
    }
  }

  @override
  bool shouldRepaint(_SpinesPainter old) => true;
}

/// Bir sırtın köşelerini rafın fotoğrafı üstünde düzeltme.
class _AdjustSpineScreen extends StatefulWidget {
  const _AdjustSpineScreen({required this.photo, required this.corners});

  final String photo;
  final List<Offset> corners;

  @override
  State<_AdjustSpineScreen> createState() => _AdjustSpineScreenState();
}

class _AdjustSpineScreenState extends State<_AdjustSpineScreen> {
  late List<Offset> _corners = widget.corners;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(l10n.adjustSpine),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: CornerEditor(
                imagePath: widget.photo,
                corners: _corners,
                onChanged: (c) => setState(() => _corners = c),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, _corners),
                  child: Text(l10n.save),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
