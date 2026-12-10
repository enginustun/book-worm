import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';
import 'page_actions.dart';
import 'page_title.dart';

/// Tek sayfa: görüntüsü ve okunan metni. Metin düzeltilebilir, sayfa
/// numarası değiştirilebilir, sayfa yeniden okutulabilir.
class PageViewerScreen extends ConsumerWidget {
  const PageViewerScreen({super.key, required this.pageId});

  final int pageId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final page = ref.watch(pageProvider(pageId));
    return page.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('$e'))),
      data: (page) {
        if (page == null) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(child: Text(l10n.pageNotFound)),
          );
        }
        return DefaultTabController(
          length: 2,
          initialIndex: 1,
          child: Scaffold(
            appBar: AppBar(
              title: Text(
                pageTitle(
                  l10n,
                  ref.watch(pageNumbersProvider(page.bookId))[page.id],
                  page.sortIndex,
                ),
              ),
              actions: [
                PopupMenuButton<String>(
                  onSelected: (v) async {
                    if (v == 'number') await _editNumber(context, ref, page);
                    if (v == 'first') await markFirstPage(ref, page);
                    if (v == 'toc') await toggleToc(ref, page);
                    if (v == 'reread') {
                      await ref.read(ocrQueueProvider).retry(page.id);
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'number',
                      child: Text(l10n.editPageNumber),
                    ),
                    PopupMenuItem(
                      value: 'first',
                      child: Text(l10n.markFirstPage),
                    ),
                    CheckedPopupMenuItem(
                      value: 'toc',
                      checked: page.isToc,
                      child: Text(l10n.markToc),
                    ),
                    PopupMenuItem(
                      value: 'reread',
                      child: Text(l10n.rereadPage),
                    ),
                  ],
                ),
              ],
              bottom: TabBar(
                tabs: [
                  Tab(text: l10n.imageTab),
                  Tab(text: l10n.textTab),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                InteractiveViewer(
                  maxScale: 5,
                  child: Center(
                    child: page.imagePath == null
                        ? const SizedBox.shrink()
                        : Image.file(
                            File(
                              ref
                                  .read(appFilesProvider)
                                  .resolve(page.imagePath!),
                            ),
                          ),
                  ),
                ),
                _TextEditor(page: page),
              ],
            ),
          ),
        );
      },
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

class _TextEditor extends ConsumerStatefulWidget {
  const _TextEditor({required this.page});

  final BookPage page;

  @override
  ConsumerState<_TextEditor> createState() => _TextEditorState();
}

class _TextEditorState extends ConsumerState<_TextEditor> {
  late final _controller = TextEditingController(text: _current);
  bool _dirty = false;

  String get _current => widget.page.editedText ?? widget.page.ocrText;

  @override
  void didUpdateWidget(_TextEditor old) {
    super.didUpdateWidget(old);
    // OCR bitince ya da yeniden okununca, düzenlenmiyorsa metni yenile.
    if (!_dirty && _controller.text != _current) _controller.text = _current;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await ref
        .read(databaseProvider)
        .updatePage(
          widget.page.id,
          PagesCompanion(editedText: Value(_controller.text)),
        );
    if (mounted) setState(() => _dirty = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (widget.page.ocrStatus == OcrStatus.pending) {
      return Center(child: Text(l10n.ocrPending));
    }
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
          child: TextField(
            controller: _controller,
            maxLines: null,
            expands: true,
            textAlignVertical: TextAlignVertical.top,
            style: const TextStyle(fontSize: 16, height: 1.5),
            decoration: const InputDecoration(
              border: InputBorder.none,
              contentPadding: EdgeInsets.all(16),
            ),
            onChanged: (_) => setState(() => _dirty = true),
          ),
        ),
        if (_dirty)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _save,
                  child: Text(l10n.saveText),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
