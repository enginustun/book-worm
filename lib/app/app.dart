import 'package:material_ui/material_ui.dart';

import '../features/ocr_demo/ocr_demo_screen.dart';
import '../l10n/app_localizations.dart';

class BookWormApp extends StatelessWidget {
  const BookWormApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      // Arayüz dili şimdilik cihaz dilini izler (tr/en, diğerlerinde tr).
      // Ayarlar ekranı gelince kullanıcının seçimi buraya `locale` olarak verilecek.
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      localeResolutionCallback: (device, supported) => supported.firstWhere(
        (l) => l.languageCode == device?.languageCode,
        orElse: () => const Locale('tr'),
      ),
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D5B)),
      ),
      // Aşama 0: uygulama doğrudan canlı OCR deneme ekranıyla açılır.
      home: const OcrDemoScreen(),
    );
  }
}
