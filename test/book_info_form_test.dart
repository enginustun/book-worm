import 'package:bookworm/features/book_detail/book_info_form.dart';
import 'package:bookworm/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('başlık ve yazar yer değiştirir', (tester) async {
    BookInfo? saved;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: BookInfoForm(
              initial: const BookInfo(
                title: 'ASIMOV',
                author: 'I, ROBOT',
                language: 'en',
              ),
              submitLabel: 'Kaydet',
              onSubmit: (info) async => saved = info,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Başlık ↔ yazar'));
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(saved?.title, 'I, ROBOT');
    expect(saved?.author, 'ASIMOV');
  });
}
