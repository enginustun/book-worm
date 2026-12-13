import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/always_scrollbar.dart';
import 'page_actions.dart';
import 'page_title.dart';
import 'share_page_image.dart';

/// Sayfa görüntüleyici: görüntü ya da okunan metin. Sağa sola kaydırınca
/// önceki/sonraki sayfaya geçilir; seçili mod (görüntü/metin) korunur.
/// Metin düzeltilebilir, sayfa numarası değiştirilebilir, sayfa yeniden
/// çekilip okutulabilir.
class PageViewerScreen extends ConsumerStatefulWidget {
  const PageViewerScreen({super.key, required this.pageId});

  final int pageId;

  @override
  ConsumerState<PageViewerScreen> createState() => _PageViewerScreenState();
}

class _PageViewerScreenState extends ConsumerState<PageViewerScreen> {
  bool _showText = true;
  bool _zoomed = false;
  bool _editing = false;
  PageController? _controller;
  int _index = 0;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final first = ref.watch(pageProvider(widget.pageId));
    final bookId = first.value?.bookId;
    final pages = bookId == null
        ? null
        : ref.watch(pagesProvider(bookId)).value;
    if (first.isLoading || (bookId != null && pages == null)) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (bookId == null || pages == null || pages.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.pageNotFound)),
      );
    }
    if (_controller == null) {
      final i = pages.indexWhere((p) => p.id == widget.pageId);
      _index = i < 0 ? 0 : i;
      _controller = PageController(initialPage: _index);
    }
    if (_index >= pages.length) _index = pages.length - 1;
    final page = pages[_index];
    final numbers = ref.watch(pageNumbersProvider(bookId));

    return Scaffold(
      appBar: AppBar(
        title: Text(pageTitle(l10n, numbers[page.id], _index)),
        actions: [
          if (page.imagePath != null)
            IconButton(
              tooltip: MaterialLocalizations.of(context).shareButtonLabel,
              icon: const Icon(Icons.ios_share),
              onPressed: () => sharePageImage(ref, page),
            ),
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'number') await _editNumber(context, ref, page);
              if (v == 'first') await markFirstPage(ref, page);
              if (v == 'retake' && context.mounted) {
                await retakePage(context, ref, page);
              }
              if (v == 'toc') await toggleToc(ref, page);
              if (v == 'reread') {
                await ref.read(ocrQueueProvider).retry(page.id);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'number', child: Text(l10n.editPageNumber)),
              PopupMenuItem(value: 'retake', child: Text(l10n.retakePage)),
              PopupMenuItem(value: 'first', child: Text(l10n.markFirstPage)),
              CheckedPopupMenuItem(
                value: 'toc',
                checked: page.isToc,
                child: Text(l10n.markToc),
              ),
              PopupMenuItem(value: 'reread', child: Text(l10n.rereadPage)),
            ],
          ),
        ],
        // Sekme yerine seçim düğmesi: kaydırma sayfalar arasında geçer.
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: false,
                  icon: const Icon(Icons.image_outlined),
                  label: Text(l10n.imageTab),
                ),
                ButtonSegment(
                  value: true,
                  icon: const Icon(Icons.notes),
                  label: Text(l10n.textTab),
                ),
              ],
              selected: {_showText},
              onSelectionChanged: (v) => setState(() {
                _showText = v.first;
                _zoomed = false;
                _editing = false;
              }),
            ),
          ),
        ),
      ),
      body: PageView.builder(
        key: const ValueKey('pageViewer'),
        controller: _controller,
        itemCount: pages.length,
        physics: _zoomed || _editing
            ? const NeverScrollableScrollPhysics()
            : null,
        onPageChanged: (i) => setState(() {
          _index = i;
          _zoomed = false;
        }),
        itemBuilder: (context, i) => _showText
            ? _TextEditor(
                key: ValueKey('text_${pages[i].id}'),
                page: pages[i],
                onEditingChanged: (e) => setState(() => _editing = e),
              )
            : _ImagePage(
                key: ValueKey('image_${pages[i].id}'),
                page: pages[i],
                onZoomChanged: (z) {
                  if (z != _zoomed) setState(() => _zoomed = z);
                },
              ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(
            l10n.pagePosition(_index + 1, pages.length),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
      ),
    );
  }

  Future<void> _editNumber(
    BuildContext context,
    WidgetRef ref,
    BookPage page,
  ) async {
    // Denetleyiciyi diyaloğun kendisi tutar; diyalog kapanırken erkenden
    // dispose etmek "_dependents.isEmpty" hatasına yol açıyordu.
    final result = await showDialog<_NumberResult>(
      context: context,
      builder: (_) => _PageNumberDialog(
        initial: ref.read(pageNumbersProvider(page.bookId))[page.id]?.number,
      ),
    );
    if (result == null) return;
    // Boş bırakılırsa elle girilen numara kalkar, sıradan çıkarılır.
    await ref
        .read(databaseProvider)
        .updatePage(
          page.id,
          PagesCompanion(
            printedPageNo: Value(result.value),
            pageNoManual: Value(result.value != null),
          ),
        );
  }
}

class _NumberResult {
  const _NumberResult(this.value);

  final int? value;
}

class _PageNumberDialog extends StatefulWidget {
  const _PageNumberDialog({required this.initial});

  final int? initial;

  @override
  State<_PageNumberDialog> createState() => _PageNumberDialogState();
}

class _PageNumberDialogState extends State<_PageNumberDialog> {
  late final _controller = TextEditingController(
    text: widget.initial?.toString() ?? '',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() =>
      Navigator.pop(context, _NumberResult(int.tryParse(_controller.text)));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.editPageNumber),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          helperText: l10n.editPageNumberHelp,
          helperMaxLines: 3,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.save)),
      ],
    );
  }
}

/// Yakınlaştırılabilir sayfa görüntüsü. Yakınlaştırılınca kaydırma
/// sayfa değiştirmez, görüntüde gezinir.
class _ImagePage extends ConsumerStatefulWidget {
  const _ImagePage({
    super.key,
    required this.page,
    required this.onZoomChanged,
  });

  final BookPage page;
  final ValueChanged<bool> onZoomChanged;

  @override
  ConsumerState<_ImagePage> createState() => _ImagePageState();
}

class _ImagePageState extends ConsumerState<_ImagePage> {
  final _transform = TransformationController();

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  bool get _zoomed => _transform.value.getMaxScaleOnAxis() > 1.01;

  @override
  Widget build(BuildContext context) {
    final path = widget.page.imagePath;
    return InteractiveViewer(
      transformationController: _transform,
      maxScale: 5,
      panEnabled: _zoomed,
      onInteractionEnd: (_) {
        setState(() {});
        widget.onZoomChanged(_zoomed);
      },
      child: Center(
        child: path == null
            ? const SizedBox.shrink()
            : Image.file(File(ref.read(appFilesProvider).resolve(path))),
      ),
    );
  }
}

/// Okunan metin. Önce salt okunur gösterilir ki kaydırma sayfa değiştirsin;
/// "Metni düzelt" ile düzenlemeye geçilir, bu sırada sayfa kaydırılamaz.
class _TextEditor extends ConsumerStatefulWidget {
  const _TextEditor({
    super.key,
    required this.page,
    required this.onEditingChanged,
  });

  final BookPage page;
  final ValueChanged<bool> onEditingChanged;

  @override
  ConsumerState<_TextEditor> createState() => _TextEditorState();
}

class _TextEditorState extends ConsumerState<_TextEditor> {
  late final _controller = TextEditingController(text: _current);
  late final AppDatabase _db = ref.read(databaseProvider);
  bool _editing = false;

  String get _current => widget.page.editedText ?? widget.page.ocrText;

  @override
  void initState() {
    super.initState();
    _db; // dispose içinde ref kullanılamaz.
  }

  @override
  void didUpdateWidget(_TextEditor old) {
    super.didUpdateWidget(old);
    // OCR bitince ya da yeniden okununca, düzenlenmiyorsa metni yenile.
    if (!_editing && _controller.text != _current) _controller.text = _current;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setEditing(bool value) {
    setState(() => _editing = value);
    widget.onEditingChanged(value);
  }

  Future<void> _save() async {
    await _db.updatePage(
      widget.page.id,
      PagesCompanion(editedText: Value(_controller.text)),
    );
    if (mounted) _setEditing(false);
  }

  void _cancel() {
    _controller.text = _current;
    FocusScope.of(context).unfocus();
    _setEditing(false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (widget.page.ocrStatus == OcrStatus.pending) {
      return Center(child: Text(l10n.ocrPending));
    }
    const style = TextStyle(fontSize: 16, height: 1.5);
    return Column(
      children: [
        if (widget.page.ocrStatus == OcrStatus.failed)
          MaterialBanner(
            content: Text(l10n.ocrFailed),
            actions: [
              TextButton(
                onPressed: () =>
                    ref.read(ocrQueueProvider).retry(widget.page.id),
                child: Text(l10n.rereadPage),
              ),
            ],
          ),
        Expanded(
          child: _editing
              ? AlwaysScrollbar(
                  builder: (scroll) => TextField(
                    scrollController: scroll,
                    controller: _controller,
                    autofocus: true,
                    maxLines: null,
                    expands: true,
                    textAlignVertical: TextAlignVertical.top,
                    style: style,
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.all(16),
                    ),
                  ),
                )
              : AlwaysScrollbar(
                  builder: (scroll) => SingleChildScrollView(
                    controller: scroll,
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      width: double.infinity,
                      child: Text(_current, style: style),
                    ),
                  ),
                ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: _editing
              ? Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _cancel,
                        child: Text(l10n.cancel),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: _save,
                        child: Text(l10n.saveText),
                      ),
                    ),
                  ],
                )
              : Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => _setEditing(true),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: Text(l10n.editText),
                  ),
                ),
        ),
      ],
    );
  }
}
