import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/languages/languages.dart';
import '../../l10n/app_localizations.dart';

/// Kitap bilgileri: başlık, yazar, dil, isteğe bağlı toplam sayfa.
class BookInfo {
  const BookInfo({
    required this.title,
    required this.author,
    required this.language,
    this.totalPages,
  });

  final String title;
  final String author;
  final String language;
  final int? totalPages;
}

/// Ekleme sihirbazında ve düzenleme sayfasında kullanılan form.
class BookInfoForm extends StatefulWidget {
  const BookInfoForm({
    super.key,
    required this.initial,
    required this.submitLabel,
    required this.onSubmit,
  });

  final BookInfo initial;
  final String submitLabel;
  final Future<void> Function(BookInfo info) onSubmit;

  @override
  State<BookInfoForm> createState() => _BookInfoFormState();
}

class _BookInfoFormState extends State<BookInfoForm> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.initial.title);
  late final _author = TextEditingController(text: widget.initial.author);
  late final _pages = TextEditingController(
    text: widget.initial.totalPages?.toString() ?? '',
  );
  late String _language = widget.initial.language;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _author.dispose();
    _pages.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.onSubmit(
        BookInfo(
          title: _title.text.trim(),
          author: _author.text.trim(),
          language: _language,
          totalPages: int.tryParse(_pages.text.trim()),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _title,
            decoration: InputDecoration(labelText: l10n.bookTitle),
            textCapitalization: TextCapitalization.words,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? l10n.titleRequired : null,
          ),
          // Kapaktan gelen öneride başlık ve yazar ters olabiliyor.
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () {
                final title = _title.text;
                _title.text = _author.text;
                _author.text = title;
              },
              icon: const Icon(Icons.swap_vert, size: 20),
              label: Text(l10n.swapTitleAuthor),
            ),
          ),
          TextFormField(
            controller: _author,
            decoration: InputDecoration(labelText: l10n.bookAuthor),
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _language,
            decoration: InputDecoration(labelText: l10n.bookLanguage),
            items: [
              for (final lang in bookLanguages)
                DropdownMenuItem(
                  value: lang.code,
                  child: Text(lang.nativeName),
                ),
            ],
            onChanged: (v) => setState(() => _language = v ?? _language),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _pages,
            decoration: InputDecoration(
              labelText: l10n.totalPagesOptional,
              helperText: l10n.totalPagesHelp,
            ),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: Text(widget.submitLabel),
          ),
        ],
      ),
    );
  }
}
