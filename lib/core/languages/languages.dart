/// Kitap ve hedef dil seçenekleri. Kitap dilleri ML Kit/Vision'ın okuduğu
/// Latin alfabeli dillerdir. Adlar her dilin kendi dilinde yazılır.
class AppLanguage {
  const AppLanguage(this.code, this.nativeName, this.visionCode);

  /// ISO 639-1.
  final String code;
  final String nativeName;

  /// Apple Vision'ın tanıma dili kodu.
  final String visionCode;
}

const bookLanguages = <AppLanguage>[
  AppLanguage('en', 'English', 'en-US'),
  AppLanguage('tr', 'Türkçe', 'tr-TR'),
  AppLanguage('de', 'Deutsch', 'de-DE'),
  AppLanguage('fr', 'Français', 'fr-FR'),
  AppLanguage('es', 'Español', 'es-ES'),
  AppLanguage('it', 'Italiano', 'it-IT'),
  AppLanguage('pt', 'Português', 'pt-BR'),
];

/// Hedef (çeviri) dilleri; şimdilik kitap dilleriyle aynı küme.
const targetLanguages = bookLanguages;

AppLanguage languageByCode(String code) => bookLanguages.firstWhere(
  (l) => l.code == code,
  orElse: () => bookLanguages.first,
);
