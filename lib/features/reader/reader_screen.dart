import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import 'page_turn.dart';
import 'reader_level.dart';
import '../../core/ocr/page_numbering.dart';
import '../../core/providers.dart';
import '../../core/settings/app_settings.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/empty_state.dart';
import '../pages/page_title.dart';
import '../highlights/highlight_ranges.dart';
import '../highlights/highlights_ui.dart';
import '../../core/dictionary/lemmatizer.dart';
import '../dictionary/meaning_sheet.dart';
import '../cards/card_list.dart';
import '../cards/cards_screen.dart';
import '../../core/dictionary/speech.dart';
import '../../core/languages/languages.dart';
import '../../core/stats/page_dwell.dart';
import '../../core/stats/reading_timer.dart';
import '../pronunciation/pronunciation_sheet.dart';
import '../settings/voice_picker.dart';
import '../chapter_words/chapter_words_screen.dart';
import 'book_search.dart';
import 'chapter_drawer.dart';
import 'page_edit.dart';
import 'page_image_view.dart';
import 'page_text_view.dart';
import 'reader_content.dart';
import 'reader_sheets.dart';
import 'reader_theme.dart';
import 'reading_mark.dart';

/// Okuma ekranı. İki mod var (Görünüm menüsünden):
/// - Kaydırmalı: bütün kitap tek akışta aşağı kayar, sayfa geçişleri ince
///   bir ayraçla gösterilir.
/// - Sayfa sayfa: sağa sola kaydırma ya da kenarlara dokunma.
/// Ortaya dokununca üst ve alt çubuklar açılır. Kalınan sayfa saklanır.
class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({super.key, required this.bookId, this.initialPageId});

  final int bookId;

  /// Verilirse bu sayfadan açılır; yoksa kalınan yerden.
  final int? initialPageId;

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> {
  late final AppDatabase _db;

  /// Şu an okunan sayfanın sıradaki yeri.
  final _current = ValueNotifier<int>(0);
  bool _positioned = false;
  bool _controls = false;
  List<BookPage> _pages = const [];
  Timer? _saveTimer;

  // Sayfa sayfa modu.
  PageController? _pageController;

  // Kaydırmalı mod: liste [_anchor] sayfasından başlar, öncekiler yukarı
  // doğru kurulur. Böylece yükseklikleri bilinmeyen sayfalara atlanabilir.
  int _anchor = 0;
  final _centerKey = GlobalKey();
  final _viewportKey = GlobalKey();
  final _scroll = ScrollController();
  final _itemKeys = <int, GlobalKey>{};
  bool _measureScheduled = false;

  @override
  void initState() {
    super.initState();
    // dispose içinde ref kullanılamaz; veritabanı baştan alınır.
    _db = ref.read(databaseProvider);
    _current.addListener(_scheduleSave);
    _loadPlace();
    // Okuma süresi: seri ve haftalık özet için.
    _readingTimer = ReadingTimer(
      onFlush: (s) => _db.addActivity(DateTime.now(), seconds: s),
    );
    _current.addListener(_readingTimer.touch);
    // Gerçek okuma: sayfada yeterince durulunca sayfa okunmuş sayılır.
    _dwell = PageDwell(
      onFlush: _savePageTime,
      listening: () => _reading && !_readPaused,
    );
    _current.addListener(_followDwell);
    // Açılan menü ve pencerelerdeki dokunuşlar da okurun ekranda olduğunu
    // gösterir (okuma ekranının Listener'ı onları görmez).
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onAnyPointer);
    _current.addListener(_followPage);
    Speech.onRange = (id, start, end) {
      if (id == _readId) {
        _spoken.value = (_readPage, start + _readOffset, end + _readOffset);
      }
    };
    Speech.onDone = (id) {
      if (id == _readId && mounted) _readFrom(_readPage + 1);
    };
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _readingTimer.setActive(true);
        _dwell.setActive(true);
      },
      onPause: () {
        _readingTimer.setActive(false);
        _dwell.setActive(false);
      },
    );
  }

  late final ReadingTimer _readingTimer;
  late final PageDwell _dwell;

  /// Sayfa kimliği → okunmuş sayılması için gereken saniye.
  final _pageNeeds = <int, int>{};
  List<BookPage>? _needsOf;

  void _followDwell() {
    final i = _current.value;
    _dwell.page = i < _pages.length ? _pages[i].id : null;
  }

  void _onAnyPointer(PointerEvent e) {
    if (e is! PointerDownEvent) return;
    _readingTimer.touch();
    _dwell.touch();
  }

  /// Bütün metni ekranda görülmüş sayfalar (bu açılışta). Sayfa ancak sonu
  /// da görüldüyse okunmuş sayılır: üst kısmında beklemek yetmez.
  final _seenAll = <int>{};

  void _savePageTime(int pageId, int seconds) => _db.addPageReadTime(
    widget.bookId,
    pageId,
    seconds,
    needed: _pageNeeds[pageId] ?? requiredReadSeconds(0),
    seenAll: _seenAll.contains(pageId),
  );

  /// [index] sayfasının sonu ekranda göründü. Süresi zaten dolduysa sayfa
  /// hemen okunmuş sayılır.
  void _sawEnd(int index) {
    if (index < 0 || index >= _pages.length) return;
    final id = _pages[index].id;
    if (!_seenAll.add(id)) return;
    if (_dwell.page == id) _dwell.flush();
    _savePageTime(id, 0);
  }

  /// Sayfa sayfa modda sayfanın kendi kaydırması sonuna geldi mi (ya da
  /// sayfa ekrana sığıyor mu). Alttaki boşluk sayılmaz.
  bool _onPageScroll(int index, ScrollMetrics m) {
    if (m.axis == Axis.vertical && m.extentAfter <= 56) _sawEnd(index);
    return false;
  }

  /// Kaydırmalı modda sonu ekranın altından yukarı çıkmış sayfalar.
  void _checkSeenInScroll(RenderBox viewport) {
    final bottom =
        viewport.localToGlobal(Offset.zero).dy + viewport.size.height;
    for (final entry in _itemKeys.entries) {
      if (_sawAll(entry.key)) continue;
      final box = entry.value.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.attached || !box.hasSize) continue;
      final end = box.localToGlobal(Offset(0, box.size.height)).dy;
      if (end <= bottom + 1) _sawEnd(entry.key);
    }
  }

  bool _sawAll(int index) =>
      index >= 0 &&
      index < _pages.length &&
      _seenAll.contains(_pages[index].id);
  late final AppLifecycleListener _lifecycle;

  // --- Sesli okuma ---
  /// Okunan kelime: (sayfa, başlangıç, bitiş).
  final _spoken = ValueNotifier<(int, int, int)?>(null);

  /// Anlamına bakılan kelime (sayfa sırası, başı, sonu): pencere kapanınca
  /// da birkaç saniye ya da bir sonraki dokunuşa kadar işaretli kalır.
  final _lookedUp = ValueNotifier<(int, int, int)?>(null);
  Timer? _lookedUpTimer;

  void _clearLookedUp() {
    _lookedUpTimer?.cancel();
    _lookedUp.value = null;
  }

  // --- Kalınan yer ("Burada kaldım") ---
  ReadingMark? _place;

  /// İşaret okunmadan kitap açılmaz: ilk kare doğru yerde kurulsun.
  bool _placeLoaded = false;

  /// Açılınca işaretli kelimeye kaydırılacak sayfa.
  int? _revealPage;

  Future<void> _loadPlace() async {
    ReadingMark? place;
    try {
      place = ReadingMark.parse(
        (await _db.readSettings())[ReadingMark.keyOf(widget.bookId)],
      );
    } catch (_) {
      // İşaret okunamadıysa kitap kalınan sayfadan açılır.
    }
    if (!mounted) return;
    setState(() {
      _place = place;
      _placeLoaded = true;
    });
  }

  void _setPlace(ReadingMark? place) {
    setState(() => _place = place);
    _db
        .writeSetting(ReadingMark.keyOf(widget.bookId), place?.encode() ?? '')
        .catchError((_) {});
  }

  /// Kelimeyi kalınan yer yapar; zaten oradaysa işareti kaldırır.
  void _markPlace(int page, String word, int offset) {
    final before = _place;
    final pageId = _pages[page].id;
    final text = pageString(_readerPages[page].paragraphs);
    final remove =
        before?.pageId == pageId && before?.rangeIn(text)?.$1 == offset;
    _setPlace(remove ? null : ReadingMark(pageId, offset, word));
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            remove ? l10n.readingPlaceRemoved : l10n.readingPlaceMarked(word),
          ),
          persist: false,
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () {
              if (mounted) _setPlace(before);
            },
          ),
        ),
      );
  }

  void _goToPlace() {
    final index = _pages.indexWhere((p) => p.id == _place?.pageId);
    if (index < 0) return;
    goTo(index);
    setState(() => _revealPage = index);
  }

  // --- Metni yerinde düzeltme ---
  /// Düzeltilen yer: sayfa kimliği, o andaki metni ve aralık.
  ({int pageId, String text, int start, int end})? _edit;
  final _editText = TextEditingController();

  void _startEdit(int page, int start, int end) {
    final text = pageString(_readerPages[page].paragraphs);
    if (start < 0 || end > text.length || start >= end) return;
    // Okunan metin değişeceği için sesli okuma durur (yeri saklanır).
    if (_reading) _stopReading();
    _clearLookedUp();
    final selected = text.substring(start, end);
    _editText.value = TextEditingValue(
      text: selected,
      selection: TextSelection.collapsed(offset: selected.length),
    );
    setState(() {
      _controls = false;
      _edit = (
        pageId: _readerPages[page].page.id,
        text: text,
        start: start,
        end: end,
      );
    });
  }

  void _cancelEdit() => setState(() => _edit = null);

  Future<void> _saveEdit() async {
    final edit = _edit;
    if (edit == null) return;
    final i = _readerPages.indexWhere((p) => p.page.id == edit.pageId);
    final change = PageEdit.typed(
      edit.text,
      edit.start,
      edit.end,
      _editText.text,
    );
    setState(() => _edit = null);
    // Sayfa bu arada yeniden okunduysa yerler tutmaz: dokunulmaz.
    if (i < 0 || pageString(_readerPages[i].paragraphs) != edit.text) return;
    final updated = change.apply(edit.text);
    if (updated == edit.text) return;
    final previous = i > 0 ? _readerPages[i - 1].page.id : null;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await applyPageEdit(
      _db,
      bookId: widget.bookId,
      pageId: edit.pageId,
      previousPageId: previous,
      text: edit.text,
      edit: change,
    );
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.textCorrected),
          persist: false,
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () => applyPageEdit(
              _db,
              bookId: widget.bookId,
              pageId: edit.pageId,
              previousPageId: previous,
              text: updated,
              edit: change.inverse(edit.text),
            ),
          ),
        ),
      );
  }

  bool _reading = false;
  bool _readPaused = false;
  int _readId = 0;
  int _readPage = -1;
  List<ReaderPage> _readerPages = const [];
  String _readLanguage = 'en-US';
  bool _paged = false;
  DateTime _autoTurnAt = DateTime(2000);

  /// [from] sayfasından başlayarak metni olan ilk sayfayı okur; sayfa
  /// bitince sonrakine geçer.
  /// Okunan metnin sayfadaki başlangıcı (ses değişince kalınan
  /// kelimeden sürdürmek için).
  int _readOffset = 0;

  void _readFrom(int from, {int offset = 0}) {
    var i = from;
    while (i < _readerPages.length && _readerPages[i].paragraphs.isEmpty) {
      i++;
    }
    if (i >= _readerPages.length) return _stopReading();
    _readPage = i;
    _readOffset = i == from ? offset : 0;
    _readId++;
    _spoken.value = null;
    if (!_reading || _readPaused) {
      setState(() {
        _reading = true;
        _readPaused = false;
      });
    }
    // Kaydırmalı modda sayfa başına atlanmaz; okunan kelime görünür
    // tutulur.
    if (_paged && _current.value != i) {
      _autoTurnAt = DateTime.now();
      goTo(i);
    }
    _saveReadPosition();
    final text = pageString(_readerPages[i].paragraphs);
    Speech.readAloud(
      text.substring(_readOffset.clamp(0, text.length)),
      id: _readId,
      language: _readLanguage,
    ).catchError((_) => _stopReading());
  }

  String get _readPosKey => 'read_aloud_pos_${widget.bookId}';

  /// Sesli okumanın kaldığı yer: sayfa kimliği ve sayfadaki kelime.
  void _saveReadPosition() {
    if (_readPage < 0 || _readPage >= _readerPages.length) return;
    final offset = _spoken.value?.$1 == _readPage
        ? _spoken.value!.$2
        : _readOffset;
    _db
        .writeSetting(_readPosKey, '${_readerPages[_readPage].page.id}:$offset')
        .catchError((_) {});
  }

  /// Oynat: bu sayfada kalınan yer varsa oradan, yoksa sayfa başından.
  Future<void> _play() async {
    final page = _current.value;
    var offset = 0;
    final saved = (await _db.readSettings())[_readPosKey]?.split(':');
    if (saved != null &&
        saved.length == 2 &&
        page < _readerPages.length &&
        int.tryParse(saved[0]) == _readerPages[page].page.id) {
      offset = int.tryParse(saved[1]) ?? 0;
    }
    if (mounted) _readFrom(page, offset: offset);
  }

  void _stopReading() {
    if (_reading) _saveReadPosition();
    _readId++;
    _spoken.value = null;
    Speech.stopReading().catchError((_) {});
    if (mounted && _reading) {
      setState(() {
        _reading = false;
        _readPaused = false;
      });
    }
  }

  void _togglePause() {
    setState(() => _readPaused = !_readPaused);
    if (_readPaused) _saveReadPosition();
    (_readPaused ? Speech.pauseReading() : Speech.continueReading()).catchError(
      (_) {},
    );
  }

  /// Ses ya da hız değişince okunan kelimeden yeniden başlar.
  void _resumeHere() {
    final spoken = _spoken.value;
    _readFrom(
      _readPage,
      offset: spoken != null && spoken.$1 == _readPage
          ? spoken.$2
          : _readOffset,
    );
  }

  /// Okurken elle başka sayfaya geçilirse okuma oradan sürer.
  /// Yalnız sayfa sayfa modunda: kaydırmalı modda kaydırmak okumayı
  /// bölmesin. Okumanın kendi sayfa çevirmesi de sayılmaz.
  void _followPage() {
    if (!_paged ||
        DateTime.now().difference(_autoTurnAt).inMilliseconds < 1500) {
      return;
    }
    if (_reading && !_readPaused && _current.value != _readPage) {
      _readFrom(_current.value);
    }
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _returnTimer?.cancel();
    _savePosition();
    _lifecycle.dispose();
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onAnyPointer);
    _readingTimer.dispose();
    _dwell.dispose();
    if (_reading) {
      _saveReadPosition();
      Speech.stopReading().catchError((_) {});
    }
    Speech.onRange = null;
    Speech.onDone = null;
    _spoken.dispose();
    _lookedUpTimer?.cancel();
    _lookedUp.dispose();
    _current.dispose();
    _pageController?.dispose();
    _scroll.dispose();
    _clearSelection.dispose();
    _editText.dispose();
    super.dispose();
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(seconds: 1), _savePosition);
  }

  void _savePosition() {
    if (_pages.isEmpty || _current.value >= _pages.length) return;
    _db.saveReadingPosition(widget.bookId, _pages[_current.value].id);
  }

  void _position(List<BookPage> pages, Book book) {
    if (_positioned || pages.isEmpty) return;
    _positioned = true;
    final target = widget.initialPageId ?? book.lastReadPageId;
    var index = pages.indexWhere((p) => p.id == target);
    // İşaretlenen yerden açılır; kullanıcı işareti geçip okumayı
    // sürdürdüyse son okuduğu sayfadan.
    if (widget.initialPageId == null) {
      final marked = pages.indexWhere((p) => p.id == _place?.pageId);
      if (marked >= 0 && index <= marked) {
        index = marked;
        _revealPage = marked;
      }
    }
    _current.value = index < 0 ? 0 : index;
    _anchor = _current.value;
  }

  final _scaffoldKey = GlobalKey<ScaffoldState>();

  /// Metin seçiliyken ortaya dokunmak çubukları açmaz.
  bool _selectionActive = false;

  /// Kitapta aranan söz: sonuca gidilince sayfada işaretlenir.
  String? _searchTerm;
  String _lastQuery = '';

  /// Boş yere dokununca sayfalardaki seçimi kaldırır.
  final _clearSelection = ValueNotifier(0);

  /// Seçimin kapandığı an: o dokunuş çubukları açmasın.
  DateTime? _selectionClearedAt;

  /// Bölüme atlamadan önceki sayfa; birkaç saniye "Önceki konuma dön"
  /// düğmesi gösterilir.
  int? _returnTo;
  Timer? _returnTimer;

  void _jumpToChapter(int index) {
    final from = _current.value;
    goTo(index);
    _returnTimer?.cancel();
    if (from == index) return;
    // Okumaya dönülür: çubuklar kapanır, geri dönüş düğmesi görünür kalır.
    setState(() {
      _returnTo = from;
      _controls = false;
    });
    _returnTimer = Timer(const Duration(seconds: 6), () {
      if (mounted) setState(() => _returnTo = null);
    });
  }

  void goTo(int index, {bool turn = false}) {
    if (index < 0 || index >= _pages.length) return;
    _current.value = index;
    final controller = _pageController;
    if (controller != null && controller.hasClients) {
      // Komşu sayfaya düğmeyle geçince sayfa çevrilir.
      if (turn && (index - (controller.page ?? index)).abs() <= 1) {
        controller.animateToPage(
          index,
          duration: const Duration(milliseconds: 520),
          curve: Curves.easeInOut,
        );
      } else {
        controller.jumpToPage(index);
      }
    } else {
      setState(() => _anchor = index);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.jumpTo(0);
      });
    }
  }

  /// Kaydırmalı modda ekranın üst çeyreğindeki sayfayı bulur.
  void _updateCurrentFromScroll() {
    final viewport =
        _viewportKey.currentContext?.findRenderObject() as RenderBox?;
    if (viewport == null || !viewport.hasSize) return;
    _checkSeenInScroll(viewport);
    // Sonuna gelindiyse son sayfa okunuyordur: kısa bir son sayfa üst
    // çeyreğe hiç çıkamaz, yoksa kitap sondan bir önceki sayfada kalırdı.
    if (_scroll.hasClients) {
      final pos = _scroll.position;
      if (pos.hasContentDimensions &&
          pos.maxScrollExtent > pos.minScrollExtent &&
          pos.pixels >= pos.maxScrollExtent - 1) {
        _current.value = _pages.length - 1;
        return;
      }
    }
    final top = viewport.localToGlobal(Offset.zero).dy;
    final reference = top + viewport.size.height * 0.25;
    for (final entry in _itemKeys.entries) {
      final box = entry.value.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.attached || !box.hasSize) continue;
      final y = box.localToGlobal(Offset.zero).dy;
      if (y <= reference && y + box.size.height > reference) {
        _current.value = entry.key;
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final colors = ReaderColors.of(settings.readerTheme, settings.shelfTheme);
    final book = ref.watch(bookProvider(widget.bookId)).value;
    final pagesAsync = ref.watch(pagesProvider(widget.bookId));
    final pages = pagesAsync.value;

    if (book == null || pages == null || !_placeLoaded) {
      return Scaffold(
        backgroundColor: colors.background,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    _pages = pages;
    if (!identical(pages, _needsOf)) {
      _needsOf = pages;
      for (final p in pages) {
        _pageNeeds[p.id] = requiredReadSeconds(
          wordCount(p.editedText ?? p.ocrText),
        );
      }
    }
    if (pages.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(book.title)),
        body: EmptyState(
          icon: Icons.menu_book_outlined,
          title: book.title,
          message: l10n.noReadablePages,
        ),
      );
    }
    _position(pages, book);
    if (_current.value >= pages.length) _current.value = pages.length - 1;
    if (_dwell.page == null) _followDwell();

    final numbers = ref.watch(pageNumbersProvider(widget.bookId));
    final readPages =
        ref.watch(readPagesProvider(widget.bookId)).value ?? const <int>{};
    final chapters = ref.watch(chaptersProvider(widget.bookId));
    final highlights =
        ref.watch(highlightsProvider(widget.bookId)).value ?? const [];
    final refs = [
      for (final h in highlights)
        HighlightRef(
          id: h.id,
          pageId: h.pageId,
          content: h.content,
          start: h.start,
        ),
    ];
    final colorById = {for (final h in highlights) h.id: h.color};
    final paged = settings.readerMode == ReaderMode.paged;
    final built = buildReaderPages(pages);
    // Sayfalar kitaptaki gibi: her sayfa kendi yerinde biter ve başlar.
    // Bölüm açılışında başlık ayrılıp büyük yazılır.
    final headingOf = {
      for (final c in chapters)
        if (c.pageIndex != null) c.pageIndex!: c.title,
    };
    final headings = List.filled(built.length, 0);
    final readerPages = [
      for (var i = 0; i < built.length; i++)
        if (headingOf[i] case final title? when built[i].toc.isEmpty)
          () {
            final (paragraphs, n) = splitChapterHeading(
              built[i].paragraphs,
              title,
            );
            headings[i] = n;
            return ReaderPage(
              built[i].page,
              paragraphs,
              continues: built[i].continues,
            );
          }()
        else
          built[i],
    ];
    _readerPages = readerPages;
    _paged = paged;
    if (!paged) {
      // Kaydırmadan da (ilk karede, sayfalar değişince) sonu görünen
      // sayfalara bakılır.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final viewport =
            _viewportKey.currentContext?.findRenderObject() as RenderBox?;
        if (mounted && viewport != null && viewport.hasSize) {
          _checkSeenInScroll(viewport);
        }
      });
    }
    _readLanguage = languageByCode(book.language).visionCode;
    if (paged && _pageController == null) {
      _pageController = PageController(initialPage: _current.value);
    } else if (!paged && _pageController != null) {
      _pageController!.dispose();
      _pageController = null;
      _anchor = _current.value;
    }

    final style = TextStyle(
      fontFamily: settings.readerFont.family,
      fontSize: settings.readerFontSize,
      height: settings.readerLineHeight,
      color: colors.text,
    );
    // Kelime seviyeleri (yalnız İngilizce kitaplarda; sözlükten).
    final dict = ref.watch(dictionaryProvider).value;
    final int? Function(String)? wordLevel = dict?.levelOf;
    // Kaydedilen kelimeler, öğrenme durumunun rengiyle.
    final savedWords = {
      for (final e in ref.watch(savedWordsProvider(book.language)).entries)
        e.key: statusColor(cardStatus(e.value), dark: colors.isDark),
    };
    Future<void> openMeaning(int i, String word, int offset) {
      // Okurken bir kelimeye bakılınca okuma duraklar.
      if (_reading && !_readPaused) _togglePause();
      final text = pageString(readerPages[i].paragraphs);
      _lookedUpTimer?.cancel();
      final end = offset + word.length;
      _lookedUp.value = (i, offset, end);
      var correct = false;
      return showMeaningSheet(
        context,
        word: word,
        contextSentence: sentenceAt(text, offset),
        bookId: widget.bookId,
        pageId: pages[i].id,
        sourceLanguage: book.language,
        targetLanguage: settings.targetLanguage,
        // Kelime yanlış okunmuşsa pencere kapanır, sayfada düzeltilir.
        onCorrect: end <= text.length && text.substring(offset, end) == word
            ? () => correct = true
            : null,
      ).whenComplete(() {
        if (correct && mounted) return _startEdit(i, offset, end);
        // Dönünce işaret biraz daha kalır, sonra kendiliğinden kalkar.
        _lookedUpTimer = Timer(const Duration(seconds: 8), () {
          if (mounted) _lookedUp.value = null;
        });
      });
    }

    Widget pageBodyFor(int i, (int, int, int)? spoken) => _PageBody(
      onReadFrom: (offset) => _readFrom(i, offset: offset),
      onPractice: (text) {
        if (_reading && !_readPaused) _togglePause();
        showPronunciationSheet(
          context,
          text: text.replaceAll(RegExp(r'\s+'), ' '),
          language: book.language,
        );
      },
      spokenRange: spoken != null && spoken.$1 == i
          ? (spoken.$2, spoken.$3)
          : null,
      onCorrect: (start, end) => _startEdit(i, start, end),
      placeRange: _place?.pageId == pages[i].id
          ? _place!.rangeIn(pageString(readerPages[i].paragraphs))
          : null,
      onMarkPlace: (word, offset) => _markPlace(i, word, offset),
      reveal: _revealPage == i,
      onRevealed: () => _revealPage = null,
      editing: switch (_edit) {
        final e? when e.pageId == pages[i].id => InlineEdit(
          start: e.start,
          end: e.end,
          controller: _editText,
          onSubmitted: _saveEdit,
        ),
        _ => null,
      },
      wordLevel: wordLevel,
      minLevel: book.language == 'en' ? settings.readerLevel : 0,
      markedRange: switch (_lookedUp.value) {
        (final p, final a, final b) when p == i => (a, b),
        _ => null,
      },
      page: readerPages[i],
      title: pageTitle(l10n, numbers[pages[i].id], i),
      read: readPages.contains(pages[i].id),
      onMarkUnread: () => _db.markPageUnread(pages[i].id),
      style: style,
      colors: colors,
      showDivider: !paged && i > 0,
      ranges: findHighlightRanges(
        pageString(readerPages[i].paragraphs),
        pages[i].id,
        i > 0 ? pages[i - 1].id : null,
        refs,
      ),
      colorOf: (id) => colorById[id] ?? 0,
      onHighlight: (r) => _db.addHighlight(
        HighlightsCompanion.insert(
          bookId: widget.bookId,
          pageId: pages[i].id,
          content: r.content,
          start: Value(r.start),
          color: Value(r.color),
        ),
      ),
      onTapHighlight: (id, word, offset) => showHighlightActions(
        context,
        id,
        lookUpWord: word,
        onLookUp: word == null ? null : () => openMeaning(i, word, offset),
      ),
      onTapWord: (word, offset, global) {
        // Çubuklar açıksa önce onlar kapanır.
        if (_controls) return setState(() => _controls = false);
        openMeaning(i, word, offset);
      },
      onTapBlank: (d) => _onTap(d, context, paged),
      onLookUpSelection: (text, offset) => openMeaning(i, text, offset),
      savedWords: savedWords,
      headingParagraphs: headings[i],
      searchTerm: _searchTerm,
      clearSelection: _clearSelection,
      onSelectionActive: (active) {
        if (_selectionActive && !active) _selectionClearedAt = DateTime.now();
        _selectionActive = active;
      },
      onEntry: (number) {
        final target = pages.indexWhere((p) => numbers[p.id]?.number == number);
        if (target >= 0) goTo(target);
      },
    );
    Widget pageBody(int i) => ListenableBuilder(
      listenable: Listenable.merge([_spoken, _lookedUp]),
      builder: (context, _) => pageBodyFor(i, _spoken.value),
    );

    // Sağdaki bölüm şeridi metne binmesin.
    final textPadding = EdgeInsets.only(
      left: 24,
      right: chapters.isEmpty ? 24 : 40,
    );
    final content = paged
        ? PageView.builder(
            controller: _pageController,
            // Düzeltirken sayfa çevrilmez.
            physics: _edit == null
                ? null
                : const NeverScrollableScrollPhysics(),
            itemCount: pages.length,
            onPageChanged: (i) => _current.value = i,
            // Sayfa kaymaz, kitap sayfası gibi sol kenarı üstünde çevrilir.
            itemBuilder: (context, i) => PageTurn(
              controller: _pageController!,
              index: i,
              background: colors.background,
              child: NotificationListener<ScrollMetricsNotification>(
                onNotification: (n) => _onPageScroll(i, n.metrics),
                child: NotificationListener<ScrollUpdateNotification>(
                  onNotification: (n) => _onPageScroll(i, n.metrics),
                  child: SingleChildScrollView(
                    padding: textPadding.copyWith(top: 16, bottom: 48),
                    child: pageBody(i),
                  ),
                ),
              ),
            ),
          )
        : NotificationListener<ScrollNotification>(
            onNotification: (_) {
              // Konumlar bildirimden sonraki karede güncellenir.
              if (!_measureScheduled) {
                _measureScheduled = true;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _measureScheduled = false;
                  if (mounted) _updateCurrentFromScroll();
                });
              }
              return false;
            },
            child: ScrollConfiguration(
              // Bölüm şeridi okunan yeri zaten gösteriyor; kaydırma çubuğu
              // onunla aynı kenarda çakışmasın.
              behavior: ScrollConfiguration.of(context)
                  .copyWith(scrollbars: chapters.isEmpty),
              child: CustomScrollView(
                key: _viewportKey,
                controller: _scroll,
                center: _centerKey,
                slivers: [
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, i) =>
                          _keyed(_anchor - 1 - i, pageBody, textPadding),
                      childCount: _anchor,
                    ),
                  ),
                  SliverPadding(
                    key: _centerKey,
                    padding: const EdgeInsets.only(bottom: 64),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, i) =>
                            _keyed(_anchor + i, pageBody, textPadding),
                        childCount: pages.length - _anchor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: colors.isDark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      // Her dokunuş (kaydırma dahil) okuma süresini canlı tutar.
      child: Listener(
        onPointerDown: (_) {
          _readingTimer.touch();
          _dwell.touch();
        },
        child: Scaffold(
          key: _scaffoldKey,
          backgroundColor: colors.background,
          endDrawer: chapters.isEmpty
              ? null
              : ChapterDrawer(
                  chapters: chapters,
                  current: _current,
                  colors: colors,
                  onSelect: _jumpToChapter,
                  onWords: (i) => openChapterWords(
                    context,
                    bookId: widget.bookId,
                    chapterIndex: i,
                  ),
                ),
          drawerEdgeDragWidth: 28,
          body: Stack(
            children: [
              SafeArea(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (d) => _onTap(d, context, paged),
                  child: content,
                ),
              ),
              if (chapters.isNotEmpty)
                ChapterStrip(
                  chapters: chapters,
                  pageCount: pages.length,
                  current: _current,
                  colors: colors,
                  onOpen: () => _scaffoldKey.currentState?.openEndDrawer(),
                ),
              if (_returnTo != null)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 32 + MediaQuery.paddingOf(context).bottom,
                  child: Center(
                    child: FilledButton.tonalIcon(
                      onPressed: () {
                        final back = _returnTo!;
                        setState(() => _returnTo = null);
                        goTo(back);
                      },
                      icon: const Icon(Icons.undo),
                      label: Text(l10n.backToPrevious),
                    ),
                  ),
                ),
              // Sesli okuma: menüyle birlikte görünür (oynat); okurken
              // menü kapalı da olsa duraklat/durdur kalır. Yanında ses seçimi.
              Positioned(
                left: 0,
                right: 0,
                bottom:
                    MediaQuery.paddingOf(context).bottom +
                    (_controls ? 150 : 20),
                child: _Fade(
                  visible: _controls || _reading,
                  child: Center(
                    child: Material(
                      color: colors.background,
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (!_reading)
                                  IconButton(
                                    key: const ValueKey('read_aloud'),
                                    tooltip: l10n.readAloud,
                                    color: colors.text,
                                    icon: const Icon(Icons.play_arrow),
                                    onPressed: () {
                                      setState(() => _controls = false);
                                      _play();
                                    },
                                  )
                                else ...[
                                  IconButton(
                                    key: const ValueKey('read_pause'),
                                    tooltip: _readPaused
                                        ? l10n.continueLabel
                                        : l10n.pause,
                                    color: colors.text,
                                    icon: Icon(
                                      _readPaused
                                          ? Icons.play_arrow
                                          : Icons.pause,
                                    ),
                                    onPressed: _togglePause,
                                  ),
                                  IconButton(
                                    key: const ValueKey('read_stop'),
                                    tooltip: l10n.stopReading,
                                    color: colors.text,
                                    icon: const Icon(Icons.stop),
                                    onPressed: _stopReading,
                                  ),
                                ],
                                IconButton(
                                  key: const ValueKey('read_voice'),
                                  tooltip: l10n.voice,
                                  color: colors.text,
                                  icon: const Icon(
                                    Icons.record_voice_over_outlined,
                                  ),
                                  onPressed: () async {
                                    final before = Speech.voiceId;
                                    await showVoicePicker(
                                      context,
                                      language: book.language,
                                    );
                                    // Okurken ses değiştiyse okunan kelimeden
                                    // yeni sesle sürer.
                                    if (_reading && Speech.voiceId != before) {
                                      _resumeHere();
                                    }
                                  },
                                ),
                              ],
                            ),
                            // Okuma hızı: bırakınca okunan kelimeden yeni
                            // hızla sürer.
                            SizedBox(
                              width: 250,
                              height: 32,
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.speed,
                                    size: 18,
                                    color: colors.muted,
                                  ),
                                  Expanded(
                                    child: Slider(
                                      key: const ValueKey('read_rate'),
                                      value: settings.readingRate,
                                      min: 0.5,
                                      max: 1.3,
                                      divisions: 8,
                                      label:
                                          '×${settings.readingRate.toStringAsFixed(1)}',
                                      onChanged: ref
                                          .read(settingsProvider.notifier)
                                          .setReadingRate,
                                      onChangeEnd: (_) {
                                        if (_reading) _resumeHere();
                                      },
                                    ),
                                  ),
                                  SizedBox(
                                    width: 36,
                                    child: Text(
                                      '×${settings.readingRate.toStringAsFixed(1).replaceAll('.', Localizations.localeOf(context).languageCode == 'tr' ? ',' : '.')}',
                                      key: const ValueKey('read_rate_value'),
                                      style: TextStyle(
                                        color: colors.text,
                                        fontSize: 13,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              _TopBar(
                visible: _controls,
                colors: colors,
                book: book,
                current: _current,
                pages: pages,
                titleOf: (i) => pageTitle(l10n, numbers[pages[i].id], i),
                onSearch: () => showBookSearch(
                  context,
                  pages: readerPages,
                  initialQuery: _lastQuery,
                  titleOf: (i) => pageTitle(l10n, numbers[pages[i].id], i),
                  onSelect: (i, query) {
                    setState(() {
                      _searchTerm = query;
                      _lastQuery = query;
                      _controls = false;
                    });
                    goTo(i);
                  },
                ),
              ),
              _BottomBar(
                visible: _controls,
                colors: colors,
                paged: paged,
                current: _current,
                pages: pages,
                numbers: numbers,
                onGoTo: goTo,
                onTurn: (i) => goTo(i, turn: true),
                onContents: () => chapters.isEmpty
                    ? showNoChapters(context)
                    : _scaffoldKey.currentState?.openEndDrawer(),
                onBookmarks: () => showBookmarksSheet(
                  context,
                  widget.bookId,
                  goTo,
                  place: switch (_place) {
                    final p? when pages.any((e) => e.id == p.pageId) => (
                      pageId: p.pageId,
                      word: p.word,
                    ),
                    _ => null,
                  },
                  onPlace: _goToPlace,
                ),
                onHighlights: () =>
                    showHighlightsSheet(context, widget.bookId, (pageId) {
                      final i = pages.indexWhere((p) => p.id == pageId);
                      if (i >= 0) goTo(i);
                    }),
                onWords: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  showDragHandle: true,
                  builder: (sheet) => SizedBox(
                    height: MediaQuery.sizeOf(sheet).height * 0.75,
                    child: CardList(
                      bookId: widget.bookId,
                      header: StudyHeader(bookId: widget.bookId),
                      onOpenPage: (_, pageId) {
                        Navigator.pop(sheet);
                        final i = pages.indexWhere((p) => p.id == pageId);
                        if (i >= 0) goTo(i);
                      },
                    ),
                  ),
                ),
                onAppearance: () => showAppearanceSheet(context),
              ),
              if (_edit case final edit?)
                _EditBar(
                  colors: colors,
                  onPhoto: () {
                    final i = pages.indexWhere((p) => p.id == edit.pageId);
                    showPageImage(
                      context,
                      pageId: edit.pageId,
                      title: i < 0
                          ? ''
                          : pageTitle(l10n, numbers[edit.pageId], i),
                    );
                  },
                  onCancel: _cancelEdit,
                  onSave: _saveEdit,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _keyed(int i, Widget Function(int) build, EdgeInsets padding) =>
      KeyedSubtree(
        key: _itemKeys.putIfAbsent(i, GlobalKey.new),
        child: Padding(padding: padding, child: build(i)),
      );

  /// Dokunmak çubukları açıp kapatır (sayfa çevirmez).
  void _onTap(TapUpDetails d, BuildContext context, bool paged) {
    if (_edit != null) return;
    // Bir sonraki dokunuşta anlamına bakılan kelimenin işareti kalkar.
    if (_lookedUp.value != null) {
      _clearLookedUp();
      return;
    }
    // Seçim varken dokunmak yalnızca seçimi kaldırır.
    if (_selectionActive) {
      _clearSelection.value++;
      return;
    }
    final cleared = _selectionClearedAt;
    if (cleared != null &&
        DateTime.now().difference(cleared) <
            const Duration(milliseconds: 600)) {
      return;
    }
    // Sayfalar yalnız kaydırarak çevrilir; dokunmak çubukları açıp kapatır.
    // Arama işaretleri ilk dokunuşta kalkar.
    setState(() {
      _searchTerm = null;
      _controls = !_controls;
    });
  }
}

/// Düzeltirken klavyenin hemen üstünde: sayfanın fotoğrafı, vazgeç, kaydet.
class _EditBar extends StatelessWidget {
  const _EditBar({
    required this.colors,
    required this.onPhoto,
    required this.onCancel,
    required this.onSave,
  });

  final ReaderColors colors;
  final VoidCallback onPhoto;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Material(
        color: colors.bar,
        elevation: 8,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                IconButton(
                  key: const ValueKey('edit_photo'),
                  tooltip: l10n.comparePageImage,
                  color: colors.text,
                  icon: const Icon(Icons.image_outlined),
                  onPressed: onPhoto,
                ),
                const Spacer(),
                TextButton(
                  key: const ValueKey('edit_cancel'),
                  onPressed: onCancel,
                  child: Text(l10n.cancel),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  key: const ValueKey('edit_save'),
                  onPressed: onSave,
                  child: Text(l10n.save),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Sayfa başlığı satırının en sağındaki okundu işareti. Yer hep ayrılır:
/// işaret gelince sayfa kaymaz. Dokununca sayfa okunmadı yapılabilir.
class _ReadMark extends StatelessWidget {
  const _ReadMark({
    required this.title,
    required this.read,
    required this.color,
    this.onMarkUnread,
  });

  static const size = 20.0;

  final String title;
  final bool read;
  final Color color;
  final VoidCallback? onMarkUnread;

  @override
  Widget build(BuildContext context) {
    if (!read) return const SizedBox.square(dimension: size);
    final l10n = AppLocalizations.of(context);
    final icon = Icon(Icons.done_all, size: 18, color: color);
    return SizedBox.square(
      dimension: size,
      child: Semantics(
        label: '$title, ${l10n.pageReadBadge}',
        excludeSemantics: true,
        button: onMarkUnread != null,
        child: onMarkUnread == null
            ? icon
            : PopupMenuButton<void>(
                key: ValueKey('page_read_$title'),
                tooltip: l10n.pageReadBadge,
                padding: EdgeInsets.zero,
                iconSize: 18,
                icon: icon,
                itemBuilder: (_) => [
                  PopupMenuItem<void>(
                    key: const ValueKey('mark_page_unread'),
                    onTap: onMarkUnread,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.remove_done),
                      title: Text(l10n.markPageUnread),
                      subtitle: Text(l10n.markPageUnreadHelp),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _PageBody extends StatelessWidget {
  const _PageBody({
    required this.page,
    required this.title,
    this.read = false,
    this.onMarkUnread,
    required this.style,
    required this.colors,
    required this.showDivider,
    required this.ranges,
    required this.colorOf,
    required this.onHighlight,
    required this.onTapHighlight,
    required this.onTapWord,
    this.onLookUpSelection,
    required this.onTapBlank,
    required this.savedWords,
    required this.onSelectionActive,
    required this.onEntry,
    this.headingParagraphs = 0,
    this.searchTerm,
    this.clearSelection,
    this.spokenRange,
    this.markedRange,
    this.wordLevel,
    this.minLevel = 0,
    this.onReadFrom,
    this.onPractice,
    this.onCorrect,
    this.editing,
    this.placeRange,
    this.onMarkPlace,
    this.reveal = false,
    this.onRevealed,
  });

  final (int, int)? placeRange;
  final void Function(String word, int offset)? onMarkPlace;
  final bool reveal;
  final VoidCallback? onRevealed;

  final ReaderPage page;
  final String title;

  /// Sayfa gerçekten okundu mu (bkz. `PageReads`): başlık yeşil ve tikli,
  /// dokununca "Okunmadı olarak işaretle".
  final bool read;
  final VoidCallback? onMarkUnread;
  final TextStyle style;
  final ReaderColors colors;
  final bool showDivider;
  final List<HighlightRange> ranges;
  final int Function(int id) colorOf;
  final ValueChanged<HighlightRequest> onHighlight;
  final void Function(int id, String? word, int offset) onTapHighlight;
  final void Function(String word, int offset, Offset global) onTapWord;
  final Future<void> Function(String text, int offset)? onLookUpSelection;
  final GestureTapUpCallback onTapBlank;
  final Map<String, Color> savedWords;
  final ValueChanged<bool> onSelectionActive;
  final int headingParagraphs;
  final String? searchTerm;
  final Listenable? clearSelection;
  final (int, int)? spokenRange;
  final (int, int)? markedRange;
  final int? Function(String word)? wordLevel;
  final int minLevel;
  final ValueChanged<int>? onReadFrom;
  final ValueChanged<String>? onPractice;
  final void Function(int start, int end)? onCorrect;
  final InlineEdit? editing;

  /// İçindekiler satırına dokununca o sayfa numarasına gider.
  final ValueChanged<int> onEntry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final muted = TextStyle(color: colors.muted, fontSize: 12);
    final gap = style.fontSize! * 0.7;
    final status = page.page.ocrStatus;
    final mark = _ReadMark(
      title: title,
      read: read,
      color: colors.isDark ? const Color(0xFF81C784) : const Color(0xFF2E7D32),
      onMarkUnread: onMarkUnread,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showDivider)
          Padding(
            padding: EdgeInsets.symmetric(vertical: gap),
            child: Row(
              children: [
                Expanded(child: Divider(color: colors.muted.withAlpha(80))),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(title, style: muted),
                ),
                Expanded(child: Divider(color: colors.muted.withAlpha(80))),
                const SizedBox(width: 6),
                mark,
              ],
            ),
          )
        else
          Padding(
            padding: EdgeInsets.only(bottom: gap),
            child: Row(
              children: [
                // Başlık ortada kalsın.
                const SizedBox(width: _ReadMark.size),
                Expanded(
                  child: Text(title, style: muted, textAlign: TextAlign.center),
                ),
                mark,
              ],
            ),
          ),
        for (final e in page.toc)
          InkWell(
            onTap: () => onEntry(e.page),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: gap / 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(child: Text(e.title, style: style)),
                  const SizedBox(width: 16),
                  Text('${e.page}', style: style.copyWith(color: colors.muted)),
                ],
              ),
            ),
          ),
        if (page.paragraphs.isEmpty && page.toc.isEmpty)
          Text(
            status == OcrStatus.failed
                ? l10n.pageReadFailed
                : status == OcrStatus.pending
                ? l10n.pageBeingRead
                : l10n.noTextFound,
            style: style.copyWith(
              fontStyle: FontStyle.italic,
              color: colors.muted,
            ),
          ),
        if (page.paragraphs.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(bottom: gap),
            child: PageTextView(
              paragraphs: page.paragraphs,
              style: style,
              paragraphGap: gap,
              ranges: ranges,
              colorOf: colorOf,
              dark: colors.isDark,
              onHighlight: onHighlight,
              onTapHighlight: onTapHighlight,
              onTapWord: onTapWord,
              onLookUpSelection: onLookUpSelection,
              onTapBlank: onTapBlank,
              savedWords: savedWords,
              onSelectionActive: onSelectionActive,
              clearSelection: clearSelection,
              searchTerm: searchTerm,
              spokenRange: spokenRange,
              markedRange: markedRange,
              wordLevel: wordLevel,
              minLevel: minLevel,
              onReadFrom: onReadFrom,
              onPractice: onPractice,
              onCorrect: onCorrect,
              editing: editing,
              placeRange: placeRange,
              pageColor: colors.background,
              onMarkPlace: onMarkPlace,
              reveal: reveal,
              onRevealed: onRevealed,
              headingLength: headingParagraphs == 0
                  ? 0
                  : pageString(page.paragraphs.take(headingParagraphs).toList())
                        .length,
            ),
          ),
      ],
    );
  }
}

class _TopBar extends ConsumerWidget {
  const _TopBar({
    required this.visible,
    required this.colors,
    required this.book,
    required this.current,
    required this.pages,
    required this.titleOf,
    required this.onSearch,
  });

  final bool visible;
  final ReaderColors colors;
  final Book book;
  final ValueNotifier<int> current;
  final List<BookPage> pages;
  final String Function(int index) titleOf;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final bookmarks = ref.watch(bookmarksProvider(book.id)).value ?? const [];
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: _Fade(
        visible: visible,
        child: Material(
          color: colors.bar,
          child: SafeArea(
            bottom: false,
            child: Row(
              children: [
                BackButton(color: colors.text),
                Expanded(
                  child: Text(
                    book.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                ValueListenableBuilder(
                  valueListenable: current,
                  builder: (context, index, _) {
                    final page = pages[index];
                    final pageId = page.id;
                    final mark = bookmarks
                        .where((b) => b.pageId == pageId)
                        .firstOrNull;
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (book.language == 'en')
                          ReaderLevelButton(
                            color: colors.text,
                            page: colors.background,
                          ),
                        // Okuma biçimi tek dokunuşla: kaydırmalı / sayfa sayfa.
                        Consumer(
                          builder: (context, ref, _) {
                            final paged =
                                ref.watch(
                                  settingsProvider.select((s) => s.readerMode),
                                ) ==
                                ReaderMode.paged;
                            return IconButton(
                              key: const ValueKey('reader_mode_toggle'),
                              tooltip: paged
                                  ? l10n.readerModeScroll
                                  : l10n.readerModePaged,
                              color: colors.text,
                              icon: Icon(
                                paged ? Icons.swap_vert : Icons.auto_stories,
                              ),
                              onPressed: () => ref
                                  .read(settingsProvider.notifier)
                                  .setReaderMode(
                                    paged
                                        ? ReaderMode.scroll
                                        : ReaderMode.paged,
                                  ),
                            );
                          },
                        ),
                        IconButton(
                          tooltip: l10n.searchInBook,
                          color: colors.text,
                          icon: const Icon(Icons.search),
                          onPressed: onSearch,
                        ),
                        // Metni sayfanın çekilen görüntüsüyle karşılaştır.
                        IconButton(
                          tooltip: l10n.comparePageImage,
                          color: colors.text,
                          icon: const Icon(Icons.image_outlined),
                          onPressed: () => showPageImage(
                            context,
                            pageId: page.id,
                            title: titleOf(index),
                          ),
                        ),
                        IconButton(
                          tooltip: l10n.bookmarks,
                          color: colors.text,
                          icon: Icon(
                            mark == null
                                ? Icons.bookmark_border
                                : Icons.bookmark,
                          ),
                          onPressed: () => toggleBookmark(
                            context,
                            ref,
                            book.id,
                            pageId,
                            mark,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.visible,
    required this.colors,
    required this.paged,
    required this.current,
    required this.pages,
    required this.numbers,
    required this.onGoTo,
    required this.onTurn,
    required this.onContents,
    required this.onBookmarks,
    required this.onHighlights,
    required this.onWords,
    required this.onAppearance,
  });

  final bool visible;
  final ReaderColors colors;
  final bool paged;
  final ValueNotifier<int> current;
  final List<BookPage> pages;
  final Map<int, PageNo> numbers;
  final ValueChanged<int> onGoTo;

  /// Komşu sayfaya çevirerek geçer (alttaki oklar).
  final ValueChanged<int> onTurn;
  final VoidCallback onContents;
  final VoidCallback onBookmarks;
  final VoidCallback onHighlights;
  final VoidCallback onWords;
  final VoidCallback onAppearance;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: _Fade(
        visible: visible,
        child: Material(
          color: colors.bar,
          child: SafeArea(
            top: false,
            child: ValueListenableBuilder(
              valueListenable: current,
              builder: (context, index, _) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Row(
                      children: [
                        Text(
                          pageTitle(l10n, numbers[pages[index].id], index),
                          style: TextStyle(color: colors.text),
                        ),
                        const Spacer(),
                        Text(
                          l10n.pagePosition(index + 1, pages.length),
                          style: TextStyle(color: colors.muted),
                        ),
                      ],
                    ),
                  ),
                  if (pages.length > 1)
                    Slider(
                      value: index.toDouble(),
                      max: (pages.length - 1).toDouble(),
                      divisions: pages.length - 1,
                      onChanged: (v) => current.value = v.round(),
                      onChangeEnd: (v) => onGoTo(v.round()),
                    ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      if (paged)
                        IconButton(
                          tooltip: l10n.previousPage,
                          color: colors.text,
                          onPressed: index > 0 ? () => onTurn(index - 1) : null,
                          icon: const Icon(Icons.chevron_left),
                        ),
                      IconButton(
                        tooltip: l10n.tabContents,
                        color: colors.text,
                        onPressed: onContents,
                        icon: const Icon(Icons.list_alt),
                      ),
                      IconButton(
                        tooltip: l10n.bookmarks,
                        color: colors.text,
                        onPressed: onBookmarks,
                        icon: const Icon(Icons.bookmarks_outlined),
                      ),
                      IconButton(
                        tooltip: l10n.tabHighlights,
                        color: colors.text,
                        onPressed: onHighlights,
                        icon: const Icon(Icons.border_color_outlined),
                      ),
                      IconButton(
                        tooltip: l10n.tabWords,
                        color: colors.text,
                        onPressed: onWords,
                        icon: const Icon(Icons.style_outlined),
                      ),
                      IconButton(
                        tooltip: l10n.appearance,
                        color: colors.text,
                        onPressed: onAppearance,
                        icon: const Icon(Icons.text_fields),
                      ),
                      if (paged)
                        IconButton(
                          tooltip: l10n.nextPage,
                          color: colors.text,
                          onPressed: index < pages.length - 1
                              ? () => onTurn(index + 1)
                              : null,
                          icon: const Icon(Icons.chevron_right),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Fade extends StatelessWidget {
  const _Fade({required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !visible,
    child: AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: const Duration(milliseconds: 180),
      child: child,
    ),
  );
}
