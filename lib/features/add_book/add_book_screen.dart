import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/languages/languages.dart';
import '../../core/ocr/vision_ocr.dart';
import '../../core/providers.dart';
import '../../core/settings/app_settings.dart';
import '../../l10n/app_localizations.dart';
import '../book_detail/book_info_form.dart';
import '../scanner/page_camera.dart';
import '../spine/spine_capture.dart';
import 'cover_suggestion.dart';

enum _Step { front, back, spine, info }

/// Kitap ekleme sihirbazı: ön kapak, isteğe bağlı arka kapak ve sırt,
/// bilgiler.
/// İçindekiler ve sayfa tarama adımları sonraki aşamalarda eklenecek.
class AddBookScreen extends ConsumerStatefulWidget {
  const AddBookScreen({super.key});

  @override
  ConsumerState<AddBookScreen> createState() => _AddBookScreenState();
}

class _AddBookScreenState extends ConsumerState<AddBookScreen> {
  _Step _step = _Step.front;
  String? _frontPath;
  String? _backPath;
  String? _spinePath;
  CoverSuggestion? _suggestion;
  bool _reading = false;

  Future<void> _onFrontCaptured(List<String> paths) async {
    final path = paths.first;
    setState(() {
      _frontPath = path;
      _reading = true;
      _suggestion = null;
    });
    try {
      final language = languageByCode(
        ref.read(settingsProvider).defaultBookLanguage,
      );
      final result = await VisionOcr.recognizeFile(
        path,
        languages: [language.visionCode],
      );
      _suggestion = suggestFromCover([
        for (final l in result.lines) CoverLine(l.text, l.box),
      ]);
    } catch (e) {
      debugPrint('Kapak okunamadı: $e');
      _suggestion = const CoverSuggestion();
    } finally {
      if (mounted) setState(() => _reading = false);
    }
  }

  Future<void> _save(BookInfo info) async {
    final files = ref.read(appFilesProvider);
    final cover = _frontPath == null
        ? null
        : await files.saveBookImage(_frontPath!, name: 'cover');
    final back = _backPath == null
        ? null
        : await files.saveBookImage(_backPath!, name: 'back');
    final spine = _spinePath == null
        ? null
        : await files.saveBookImage(_spinePath!, name: 'spine');
    final id = await ref
        .read(databaseProvider)
        .addBook(
          BooksCompanion.insert(
            title: info.title,
            author: Value(info.author),
            language: Value(info.language),
            totalPages: Value(info.totalPages),
            coverPath: Value(cover),
            backCoverPath: Value(back),
            spinePath: Value(spine),
          ),
        );
    if (!mounted) return;
    // go() yığını yeniden kurar; sihirbaz kapanır, kitap detayı açılır.
    context.go('/library/book/$id');
  }

  void _back() {
    switch (_step) {
      case _Step.front:
        context.pop();
      case _Step.back:
        setState(() => _step = _Step.front);
      case _Step.spine:
        setState(() => _step = _Step.back);
      case _Step.info:
        setState(() => _step = _Step.spine);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isCamera =
        (_step == _Step.front && _frontPath == null) ||
        (_step == _Step.back && _backPath == null);
    final title = switch (_step) {
      _Step.front => l10n.stepFrontCover,
      _Step.back => l10n.stepBackCover,
      _Step.spine => l10n.stepSpine,
      _Step.info => l10n.stepInfo,
    };
    return PopScope(
      canPop: _step == _Step.front,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: isCamera ? Colors.black : null,
        appBar: AppBar(
          backgroundColor: isCamera ? Colors.black : null,
          foregroundColor: isCamera ? Colors.white : null,
          leading: IconButton(
            icon: Icon(_step == _Step.front ? Icons.close : Icons.arrow_back),
            onPressed: _back,
          ),
          title: Text(title),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(4),
            child: LinearProgressIndicator(
              value: (_step.index + 1) / _Step.values.length,
            ),
          ),
          actions: [
            if (_step == _Step.front && _frontPath == null)
              TextButton(
                onPressed: () => setState(() {
                  _suggestion = const CoverSuggestion();
                  _step = _Step.back;
                }),
                child: Text(
                  l10n.skip,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
          ],
        ),
        body: switch (_step) {
          _Step.front =>
            _frontPath == null
                ? PageCamera(
                    hint: l10n.pointAtFrontCover,
                    onCaptured: _onFrontCaptured,
                  )
                : _CoverReview(
                    path: _frontPath!,
                    busy: _reading,
                    busyText: l10n.readingCover,
                    onRetake: () => setState(() => _frontPath = null),
                    onContinue: () => setState(() => _step = _Step.back),
                  ),
          _Step.back =>
            _backPath == null
                ? Stack(
                    children: [
                      PageCamera(
                        hint: l10n.pointAtBackCover,
                        onCaptured: (p) => setState(() => _backPath = p.first),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: FilledButton.tonal(
                          onPressed: () => setState(() => _step = _Step.spine),
                          child: Text(l10n.skip),
                        ),
                      ),
                    ],
                  )
                : _CoverReview(
                    path: _backPath!,
                    onRetake: () => setState(() => _backPath = null),
                    onContinue: () => setState(() => _step = _Step.spine),
                  ),
          _Step.spine => _SpineStep(
            path: _spinePath,
            onTake: () async {
              final path = await captureSpine(context);
              if (path != null && mounted) setState(() => _spinePath = path);
            },
            onContinue: () => setState(() => _step = _Step.info),
          ),
          _Step.info => _InfoStep(
            frontPath: _frontPath,
            suggestion: _suggestion ?? const CoverSuggestion(),
            defaultLanguage: ref.read(settingsProvider).defaultBookLanguage,
            onSave: _save,
          ),
        },
      ),
    );
  }
}

class _SpineStep extends StatelessWidget {
  const _SpineStep({
    required this.path,
    required this.onTake,
    required this.onContinue,
  });

  final String? path;
  final VoidCallback onTake;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(l10n.spineStepInfo, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 24),
            Expanded(
              child: Center(
                child: path == null
                    ? Icon(
                        Icons.menu_book,
                        size: 96,
                        color: theme.colorScheme.outlineVariant,
                      )
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: Image.file(File(path!), fit: BoxFit.contain),
                      ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey('spine_take'),
                    onPressed: onTake,
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: Text(
                      path == null ? l10n.takeSpinePhoto : l10n.retakePage,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    key: const ValueKey('spine_continue'),
                    onPressed: onContinue,
                    child: Text(path == null ? l10n.skip : l10n.continueLabel),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CoverReview extends StatelessWidget {
  const _CoverReview({
    required this.path,
    required this.onRetake,
    required this.onContinue,
    this.busy = false,
    this.busyText,
  });

  final String path;
  final VoidCallback onRetake;
  final VoidCallback onContinue;
  final bool busy;
  final String? busyText;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(File(path), fit: BoxFit.contain),
                ),
              ),
            ),
          ),
          if (busy && busyText != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 8),
                  Text(busyText!),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onRetake,
                    icon: const Icon(Icons.refresh),
                    label: Text(l10n.retakePage),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: busy ? null : onContinue,
                    child: Text(l10n.continueLabel),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoStep extends StatelessWidget {
  const _InfoStep({
    required this.frontPath,
    required this.suggestion,
    required this.defaultLanguage,
    required this.onSave,
  });

  final String? frontPath;
  final CoverSuggestion suggestion;
  final String defaultLanguage;
  final Future<void> Function(BookInfo) onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (frontPath != null) ...[
              Center(
                child: SizedBox(
                  height: 160,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(File(frontPath!)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (suggestion.title.isNotEmpty)
                Text(
                  l10n.suggestionHint,
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              const SizedBox(height: 16),
            ],
            BookInfoForm(
              initial: BookInfo(
                title: suggestion.title,
                author: suggestion.author,
                language: defaultLanguage,
              ),
              submitLabel: l10n.addBookConfirm,
              onSubmit: onSave,
            ),
          ],
        ),
      ),
    );
  }
}
