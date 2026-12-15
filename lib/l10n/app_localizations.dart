import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('tr'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In tr, this message translates to:
  /// **'LingoWorm'**
  String get appTitle;

  /// No description provided for @cameraError.
  ///
  /// In tr, this message translates to:
  /// **'Kamera açılamadı: {details}'**
  String cameraError(String details);

  /// No description provided for @captureFailed.
  ///
  /// In tr, this message translates to:
  /// **'Çekim başarısız: {details}'**
  String captureFailed(String details);

  /// No description provided for @ocrStats.
  ///
  /// In tr, this message translates to:
  /// **'OCR: {last} ms (ort. {avg} ms)'**
  String ocrStats(int last, int avg);

  /// No description provided for @analysisRate.
  ///
  /// In tr, this message translates to:
  /// **'Analiz: {fps} kare/sn'**
  String analysisRate(String fps);

  /// No description provided for @framesAnalyzed.
  ///
  /// In tr, this message translates to:
  /// **'Kare: {count}'**
  String framesAnalyzed(int count);

  /// No description provided for @lastCapture.
  ///
  /// In tr, this message translates to:
  /// **'Son çekim: {ms} ms'**
  String lastCapture(int ms);

  /// No description provided for @pointCameraHint.
  ///
  /// In tr, this message translates to:
  /// **'Sayfayı beyaz çerçevenin içine al…'**
  String get pointCameraHint;

  /// No description provided for @pause.
  ///
  /// In tr, this message translates to:
  /// **'Dondur'**
  String get pause;

  /// No description provided for @resume.
  ///
  /// In tr, this message translates to:
  /// **'Devam'**
  String get resume;

  /// No description provided for @takePhoto.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf çek'**
  String get takePhoto;

  /// No description provided for @copyText.
  ///
  /// In tr, this message translates to:
  /// **'Metni kopyala'**
  String get copyText;

  /// No description provided for @noTextFound.
  ///
  /// In tr, this message translates to:
  /// **'(Metin bulunamadı)'**
  String get noTextFound;

  /// No description provided for @pageDetection.
  ///
  /// In tr, this message translates to:
  /// **'Sayfa: {state} ({ms} ms)'**
  String pageDetection(String state, int ms);

  /// No description provided for @pageFound.
  ///
  /// In tr, this message translates to:
  /// **'bulundu'**
  String get pageFound;

  /// No description provided for @pageNotFound.
  ///
  /// In tr, this message translates to:
  /// **'Sayfa bulunamadı.'**
  String get pageNotFound;

  /// No description provided for @frameSize.
  ///
  /// In tr, this message translates to:
  /// **'Kare boyutu: {size}'**
  String frameSize(String size);

  /// No description provided for @pageTab.
  ///
  /// In tr, this message translates to:
  /// **'Sayfa'**
  String get pageTab;

  /// No description provided for @pageCorrected.
  ///
  /// In tr, this message translates to:
  /// **'Sayfa bulundu ve düzleştirildi ({ms} ms).'**
  String pageCorrected(int ms);

  /// No description provided for @pageNotCorrected.
  ///
  /// In tr, this message translates to:
  /// **'Sayfa kenarları bulunamadı, orijinal fotoğraf okundu.'**
  String get pageNotCorrected;

  /// No description provided for @navLibrary.
  ///
  /// In tr, this message translates to:
  /// **'Kitaplık'**
  String get navLibrary;

  /// No description provided for @navCards.
  ///
  /// In tr, this message translates to:
  /// **'Kartlar'**
  String get navCards;

  /// No description provided for @navSettings.
  ///
  /// In tr, this message translates to:
  /// **'Ayarlar'**
  String get navSettings;

  /// No description provided for @addBook.
  ///
  /// In tr, this message translates to:
  /// **'Kitap ekle'**
  String get addBook;

  /// No description provided for @addBookConfirm.
  ///
  /// In tr, this message translates to:
  /// **'Kitabı ekle'**
  String get addBookConfirm;

  /// No description provided for @libraryEmptyTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kitaplığın boş'**
  String get libraryEmptyTitle;

  /// No description provided for @libraryEmptyMessage.
  ///
  /// In tr, this message translates to:
  /// **'İlk kitabını eklemek için + düğmesine dokun.'**
  String get libraryEmptyMessage;

  /// No description provided for @cardsEmptyTitle.
  ///
  /// In tr, this message translates to:
  /// **'Henüz kartın yok'**
  String get cardsEmptyTitle;

  /// No description provided for @cardsEmptyMessage.
  ///
  /// In tr, this message translates to:
  /// **'Okurken bir kelimeye dokunup anlamını kaydettiğinde burada çalışabileceksin.'**
  String get cardsEmptyMessage;

  /// No description provided for @scanStatusNone.
  ///
  /// In tr, this message translates to:
  /// **'Henüz taranmadı'**
  String get scanStatusNone;

  /// No description provided for @scanStatusScanning.
  ///
  /// In tr, this message translates to:
  /// **'Taranıyor'**
  String get scanStatusScanning;

  /// No description provided for @scanStatusDone.
  ///
  /// In tr, this message translates to:
  /// **'Tarama tamamlandı'**
  String get scanStatusDone;

  /// No description provided for @neverRead.
  ///
  /// In tr, this message translates to:
  /// **'Henüz okunmadı'**
  String get neverRead;

  /// No description provided for @justNow.
  ///
  /// In tr, this message translates to:
  /// **'Az önce'**
  String get justNow;

  /// No description provided for @minutesAgo.
  ///
  /// In tr, this message translates to:
  /// **'{count} dk önce'**
  String minutesAgo(int count);

  /// No description provided for @hoursAgo.
  ///
  /// In tr, this message translates to:
  /// **'{count} saat önce'**
  String hoursAgo(int count);

  /// No description provided for @daysAgo.
  ///
  /// In tr, this message translates to:
  /// **'{count} gün önce'**
  String daysAgo(int count);

  /// No description provided for @editBook.
  ///
  /// In tr, this message translates to:
  /// **'Düzenle'**
  String get editBook;

  /// No description provided for @deleteBook.
  ///
  /// In tr, this message translates to:
  /// **'Kitabı sil'**
  String get deleteBook;

  /// No description provided for @scanPages.
  ///
  /// In tr, this message translates to:
  /// **'Sayfa tara'**
  String get scanPages;

  /// No description provided for @deleteBookTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kitap silinsin mi?'**
  String get deleteBookTitle;

  /// No description provided for @deleteBookMessage.
  ///
  /// In tr, this message translates to:
  /// **'\"{title}\" ve kapak fotoğrafları silinecek. Bu işlem geri alınamaz.'**
  String deleteBookMessage(String title);

  /// No description provided for @cancel.
  ///
  /// In tr, this message translates to:
  /// **'Vazgeç'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In tr, this message translates to:
  /// **'Sil'**
  String get delete;

  /// No description provided for @save.
  ///
  /// In tr, this message translates to:
  /// **'Kaydet'**
  String get save;

  /// No description provided for @bookTitle.
  ///
  /// In tr, this message translates to:
  /// **'Başlık'**
  String get bookTitle;

  /// No description provided for @bookAuthor.
  ///
  /// In tr, this message translates to:
  /// **'Yazar'**
  String get bookAuthor;

  /// No description provided for @bookLanguage.
  ///
  /// In tr, this message translates to:
  /// **'Kitap dili'**
  String get bookLanguage;

  /// No description provided for @titleRequired.
  ///
  /// In tr, this message translates to:
  /// **'Başlık gerekli'**
  String get titleRequired;

  /// No description provided for @totalPagesOptional.
  ///
  /// In tr, this message translates to:
  /// **'Toplam sayfa (isteğe bağlı)'**
  String get totalPagesOptional;

  /// No description provided for @totalPagesHelp.
  ///
  /// In tr, this message translates to:
  /// **'Kitabın basılı sayfa sayısı; tarama ilerlemesini göstermek için.'**
  String get totalPagesHelp;

  /// No description provided for @totalPagesValue.
  ///
  /// In tr, this message translates to:
  /// **'{count} sayfa'**
  String totalPagesValue(int count);

  /// No description provided for @stepFrontCover.
  ///
  /// In tr, this message translates to:
  /// **'Ön kapak'**
  String get stepFrontCover;

  /// No description provided for @stepBackCover.
  ///
  /// In tr, this message translates to:
  /// **'Arka kapak'**
  String get stepBackCover;

  /// No description provided for @stepInfo.
  ///
  /// In tr, this message translates to:
  /// **'Kitap bilgileri'**
  String get stepInfo;

  /// No description provided for @skip.
  ///
  /// In tr, this message translates to:
  /// **'Atla'**
  String get skip;

  /// No description provided for @continueLabel.
  ///
  /// In tr, this message translates to:
  /// **'Devam'**
  String get continueLabel;

  /// No description provided for @pointAtFrontCover.
  ///
  /// In tr, this message translates to:
  /// **'Kameranı kitabın ön kapağına tut.'**
  String get pointAtFrontCover;

  /// No description provided for @pointAtBackCover.
  ///
  /// In tr, this message translates to:
  /// **'Arka kapağı çekmek istersen kameraya tut, istemezsen Atla.'**
  String get pointAtBackCover;

  /// No description provided for @pointAtPage.
  ///
  /// In tr, this message translates to:
  /// **'Kamerayı sayfaya tut.'**
  String get pointAtPage;

  /// No description provided for @holdStill.
  ///
  /// In tr, this message translates to:
  /// **'Sabit tut, otomatik çekiliyor…'**
  String get holdStill;

  /// No description provided for @pageDetected.
  ///
  /// In tr, this message translates to:
  /// **'Kenarlar bulundu.'**
  String get pageDetected;

  /// No description provided for @readingCover.
  ///
  /// In tr, this message translates to:
  /// **'Kapaktaki yazılar okunuyor…'**
  String get readingCover;

  /// No description provided for @suggestionHint.
  ///
  /// In tr, this message translates to:
  /// **'Başlık ve yazar kapaktan önerildi, gerekirse düzelt.'**
  String get suggestionHint;

  /// No description provided for @bookNotFound.
  ///
  /// In tr, this message translates to:
  /// **'Kitap bulunamadı.'**
  String get bookNotFound;

  /// No description provided for @addBackCover.
  ///
  /// In tr, this message translates to:
  /// **'Arka kapak ekle'**
  String get addBackCover;

  /// No description provided for @retakeBackCover.
  ///
  /// In tr, this message translates to:
  /// **'Arka kapağı yeniden çek'**
  String get retakeBackCover;

  /// No description provided for @tabPages.
  ///
  /// In tr, this message translates to:
  /// **'Sayfalar'**
  String get tabPages;

  /// No description provided for @tabContents.
  ///
  /// In tr, this message translates to:
  /// **'İçindekiler'**
  String get tabContents;

  /// No description provided for @tabHighlights.
  ///
  /// In tr, this message translates to:
  /// **'Vurgular'**
  String get tabHighlights;

  /// No description provided for @pagesEmptyTitle.
  ///
  /// In tr, this message translates to:
  /// **'Henüz sayfa yok'**
  String get pagesEmptyTitle;

  /// No description provided for @pagesEmptyMessage.
  ///
  /// In tr, this message translates to:
  /// **'Kameranı sayfalara tutarak kitabı taramaya başla.'**
  String get pagesEmptyMessage;

  /// No description provided for @contentsEmptyTitle.
  ///
  /// In tr, this message translates to:
  /// **'İçindekiler yok'**
  String get contentsEmptyTitle;

  /// No description provided for @contentsEmptyMessage.
  ///
  /// In tr, this message translates to:
  /// **'Henüz bölüm bulunamadı. Bölümler, işaretlediğin içindekiler sayfasından ya da taranan bölüm açılış sayfalarından çıkarılır. İçindekiler sayfasını Sayfalar sekmesinde uzun basarak işaretleyebilirsin.'**
  String get contentsEmptyMessage;

  /// No description provided for @highlightsEmptyTitle.
  ///
  /// In tr, this message translates to:
  /// **'Vurgu yok'**
  String get highlightsEmptyTitle;

  /// No description provided for @highlightsEmptyMessage.
  ///
  /// In tr, this message translates to:
  /// **'Okurken vurguladığın yerler burada toplanacak. Bir kelimeye uzun basıp Vurgula\'ya dokunarak vurgulayabilirsin.'**
  String get highlightsEmptyMessage;

  /// No description provided for @startReading.
  ///
  /// In tr, this message translates to:
  /// **'Okumaya başla'**
  String get startReading;

  /// No description provided for @continueReading.
  ///
  /// In tr, this message translates to:
  /// **'Devam et'**
  String get continueReading;

  /// No description provided for @languageSection.
  ///
  /// In tr, this message translates to:
  /// **'Dil'**
  String get languageSection;

  /// No description provided for @uiLanguage.
  ///
  /// In tr, this message translates to:
  /// **'Arayüz dili'**
  String get uiLanguage;

  /// No description provided for @systemLanguage.
  ///
  /// In tr, this message translates to:
  /// **'Telefonun dili'**
  String get systemLanguage;

  /// No description provided for @defaultBookLanguage.
  ///
  /// In tr, this message translates to:
  /// **'Varsayılan kitap dili'**
  String get defaultBookLanguage;

  /// No description provided for @targetLanguage.
  ///
  /// In tr, this message translates to:
  /// **'Hedef dil'**
  String get targetLanguage;

  /// No description provided for @targetLanguageHelp.
  ///
  /// In tr, this message translates to:
  /// **'anlam ve çeviriler'**
  String get targetLanguageHelp;

  /// No description provided for @licenses.
  ///
  /// In tr, this message translates to:
  /// **'Lisanslar'**
  String get licenses;

  /// No description provided for @swapTitleAuthor.
  ///
  /// In tr, this message translates to:
  /// **'Başlık ↔ yazar'**
  String get swapTitleAuthor;

  /// No description provided for @undoLastPageTitle.
  ///
  /// In tr, this message translates to:
  /// **'Son çekilen sayfa silinsin mi?'**
  String get undoLastPageTitle;

  /// No description provided for @undo.
  ///
  /// In tr, this message translates to:
  /// **'Geri al'**
  String get undo;

  /// No description provided for @done.
  ///
  /// In tr, this message translates to:
  /// **'Tamamlandı'**
  String get done;

  /// No description provided for @ok.
  ///
  /// In tr, this message translates to:
  /// **'Tamam'**
  String get ok;

  /// No description provided for @scanCounter.
  ///
  /// In tr, this message translates to:
  /// **'Bu oturumda {session} · toplam {total}'**
  String scanCounter(int session, int total);

  /// No description provided for @scanSummaryTitle.
  ///
  /// In tr, this message translates to:
  /// **'{count} sayfa eklendi'**
  String scanSummaryTitle(int count);

  /// No description provided for @scanSummaryPending.
  ///
  /// In tr, this message translates to:
  /// **'{count} sayfanın metni hâlâ okunuyor, arka planda bitecek.'**
  String scanSummaryPending(int count);

  /// No description provided for @scanSummaryFailed.
  ///
  /// In tr, this message translates to:
  /// **'{count} sayfa okunamadı; Sayfalar sekmesinde işaretli.'**
  String scanSummaryFailed(int count);

  /// No description provided for @scanSummaryAllRead.
  ///
  /// In tr, this message translates to:
  /// **'Bütün sayfaların metni okundu.'**
  String get scanSummaryAllRead;

  /// No description provided for @ocrPending.
  ///
  /// In tr, this message translates to:
  /// **'Metin okunuyor…'**
  String get ocrPending;

  /// No description provided for @ocrFailed.
  ///
  /// In tr, this message translates to:
  /// **'Bu sayfanın metni okunamadı.'**
  String get ocrFailed;

  /// No description provided for @deletePageTitle.
  ///
  /// In tr, this message translates to:
  /// **'Sayfa silinsin mi?'**
  String get deletePageTitle;

  /// No description provided for @pageNumber.
  ///
  /// In tr, this message translates to:
  /// **'Sayfa {number}'**
  String pageNumber(int number);

  /// No description provided for @pageOrder.
  ///
  /// In tr, this message translates to:
  /// **'{index}. sayfa (numarasız)'**
  String pageOrder(int index);

  /// No description provided for @editPageNumber.
  ///
  /// In tr, this message translates to:
  /// **'Sayfa numarasını düzenle'**
  String get editPageNumber;

  /// No description provided for @rereadPage.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden oku'**
  String get rereadPage;

  /// No description provided for @imageTab.
  ///
  /// In tr, this message translates to:
  /// **'Görüntü'**
  String get imageTab;

  /// No description provided for @textTab.
  ///
  /// In tr, this message translates to:
  /// **'Metin'**
  String get textTab;

  /// No description provided for @saveText.
  ///
  /// In tr, this message translates to:
  /// **'Metni kaydet'**
  String get saveText;

  /// No description provided for @scannedCount.
  ///
  /// In tr, this message translates to:
  /// **'{count} sayfa tarandı'**
  String scannedCount(int count);

  /// No description provided for @scannedOfTotal.
  ///
  /// In tr, this message translates to:
  /// **'{count} / {total} tarandı'**
  String scannedOfTotal(int count, int total);

  /// No description provided for @spreadHint.
  ///
  /// In tr, this message translates to:
  /// **'Açık kitabı iki sayfa birden kılavuza sığdır, ortadaki çizgi cilde gelsin.'**
  String get spreadHint;

  /// No description provided for @singlePage.
  ///
  /// In tr, this message translates to:
  /// **'Tek sayfa'**
  String get singlePage;

  /// No description provided for @twoPages.
  ///
  /// In tr, this message translates to:
  /// **'Çift sayfa'**
  String get twoPages;

  /// No description provided for @editPageNumberHelp.
  ///
  /// In tr, this message translates to:
  /// **'Numarası okunamayan sonraki sayfalar bu numaradan devam eder. Boş bırakırsan numara sayfadan okunur.'**
  String get editPageNumberHelp;

  /// No description provided for @markFirstPage.
  ///
  /// In tr, this message translates to:
  /// **'Kitabın ilk sayfası yap'**
  String get markFirstPage;

  /// No description provided for @markFirstPageHelp.
  ///
  /// In tr, this message translates to:
  /// **'Bu sayfa 1 olur, sonrakiler sırayla numaralanır'**
  String get markFirstPageHelp;

  /// No description provided for @markToc.
  ///
  /// In tr, this message translates to:
  /// **'İçindekiler sayfası'**
  String get markToc;

  /// No description provided for @markTocHelp.
  ///
  /// In tr, this message translates to:
  /// **'Bölümler İçindekiler sekmesinde listelenir'**
  String get markTocHelp;

  /// No description provided for @tocBadge.
  ///
  /// In tr, this message translates to:
  /// **'İçindekiler'**
  String get tocBadge;

  /// No description provided for @pagesHint.
  ///
  /// In tr, this message translates to:
  /// **'İpucu: sayfaya uzun basarak yeniden çekebilir, işaretleyebilir, taşıyabilir ya da silebilirsin.'**
  String get pagesHint;

  /// No description provided for @notScanned.
  ///
  /// In tr, this message translates to:
  /// **'Taranmadı'**
  String get notScanned;

  /// No description provided for @read.
  ///
  /// In tr, this message translates to:
  /// **'Oku'**
  String get read;

  /// No description provided for @readerModePaged.
  ///
  /// In tr, this message translates to:
  /// **'Sayfa sayfa'**
  String get readerModePaged;

  /// No description provided for @readerModeScroll.
  ///
  /// In tr, this message translates to:
  /// **'Kaydırmalı'**
  String get readerModeScroll;

  /// No description provided for @appearance.
  ///
  /// In tr, this message translates to:
  /// **'Görünüm'**
  String get appearance;

  /// No description provided for @fontSize.
  ///
  /// In tr, this message translates to:
  /// **'Yazı boyutu'**
  String get fontSize;

  /// No description provided for @lineSpacing.
  ///
  /// In tr, this message translates to:
  /// **'Satır aralığı'**
  String get lineSpacing;

  /// No description provided for @font.
  ///
  /// In tr, this message translates to:
  /// **'Yazı tipi'**
  String get font;

  /// No description provided for @fontSystem.
  ///
  /// In tr, this message translates to:
  /// **'Sistem'**
  String get fontSystem;

  /// No description provided for @themeLight.
  ///
  /// In tr, this message translates to:
  /// **'Açık'**
  String get themeLight;

  /// No description provided for @themeSepia.
  ///
  /// In tr, this message translates to:
  /// **'Sepya'**
  String get themeSepia;

  /// No description provided for @themeDark.
  ///
  /// In tr, this message translates to:
  /// **'Koyu'**
  String get themeDark;

  /// No description provided for @bookmarks.
  ///
  /// In tr, this message translates to:
  /// **'Yer imleri'**
  String get bookmarks;

  /// No description provided for @bookmarkAdded.
  ///
  /// In tr, this message translates to:
  /// **'Yer imi eklendi'**
  String get bookmarkAdded;

  /// No description provided for @bookmarkRemoved.
  ///
  /// In tr, this message translates to:
  /// **'Yer imi kaldırıldı'**
  String get bookmarkRemoved;

  /// No description provided for @addNote.
  ///
  /// In tr, this message translates to:
  /// **'Not ekle'**
  String get addNote;

  /// No description provided for @editNote.
  ///
  /// In tr, this message translates to:
  /// **'Notu düzenle'**
  String get editNote;

  /// No description provided for @bookmarkNote.
  ///
  /// In tr, this message translates to:
  /// **'Not'**
  String get bookmarkNote;

  /// No description provided for @bookmarksEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Henüz yer imi yok. Okurken üstteki işaret simgesiyle ekleyebilirsin.'**
  String get bookmarksEmpty;

  /// No description provided for @pageBeingRead.
  ///
  /// In tr, this message translates to:
  /// **'Bu sayfanın metni hâlâ okunuyor…'**
  String get pageBeingRead;

  /// No description provided for @pageReadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Bu sayfanın metni okunamadı. Sayfalar sekmesinden yeniden okutabilirsin.'**
  String get pageReadFailed;

  /// No description provided for @noReadablePages.
  ///
  /// In tr, this message translates to:
  /// **'Okunacak sayfa yok. Önce sayfa tara.'**
  String get noReadablePages;

  /// No description provided for @pagePosition.
  ///
  /// In tr, this message translates to:
  /// **'{current} / {total}'**
  String pagePosition(int current, int total);

  /// No description provided for @previousPage.
  ///
  /// In tr, this message translates to:
  /// **'Önceki sayfa'**
  String get previousPage;

  /// No description provided for @nextPage.
  ///
  /// In tr, this message translates to:
  /// **'Sonraki sayfa'**
  String get nextPage;

  /// No description provided for @bookDetails.
  ///
  /// In tr, this message translates to:
  /// **'Kitap detayı'**
  String get bookDetails;

  /// No description provided for @backToPrevious.
  ///
  /// In tr, this message translates to:
  /// **'Önceki konuma dön'**
  String get backToPrevious;

  /// No description provided for @retakePage.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden çek'**
  String get retakePage;

  /// No description provided for @retakePageHelp.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf değişir, metin yeniden okunur'**
  String get retakePageHelp;

  /// No description provided for @turnPageHint.
  ///
  /// In tr, this message translates to:
  /// **'Çekildi. Sonraki sayfaya geç, sayfa sabit kalınca kendiliğinden çekilir.'**
  String get turnPageHint;

  /// No description provided for @editText.
  ///
  /// In tr, this message translates to:
  /// **'Metni düzelt'**
  String get editText;

  /// No description provided for @autoCapture.
  ///
  /// In tr, this message translates to:
  /// **'Otomatik'**
  String get autoCapture;

  /// No description provided for @copied.
  ///
  /// In tr, this message translates to:
  /// **'Kopyalandı'**
  String get copied;

  /// No description provided for @removeHighlight.
  ///
  /// In tr, this message translates to:
  /// **'Vurguyu kaldır'**
  String get removeHighlight;

  /// No description provided for @highlightOptions.
  ///
  /// In tr, this message translates to:
  /// **'Seçenekler'**
  String get highlightOptions;

  /// No description provided for @copy.
  ///
  /// In tr, this message translates to:
  /// **'Kopyala'**
  String get copy;

  /// No description provided for @pronounce.
  ///
  /// In tr, this message translates to:
  /// **'Telaffuz'**
  String get pronounce;

  /// No description provided for @formOf.
  ///
  /// In tr, this message translates to:
  /// **'{word} → {lemma}'**
  String formOf(String word, String lemma);

  /// No description provided for @examples.
  ///
  /// In tr, this message translates to:
  /// **'Örnek cümleler'**
  String get examples;

  /// No description provided for @dictionaryPairMissing.
  ///
  /// In tr, this message translates to:
  /// **'Bu dil çifti için gömülü sözlük henüz yok.'**
  String get dictionaryPairMissing;

  /// No description provided for @wordNotFound.
  ///
  /// In tr, this message translates to:
  /// **'Bu kelime sözlükte bulunamadı.'**
  String get wordNotFound;

  /// No description provided for @openSystemDictionary.
  ///
  /// In tr, this message translates to:
  /// **'iOS sözlüğünde ara'**
  String get openSystemDictionary;

  /// No description provided for @inYourCards.
  ///
  /// In tr, this message translates to:
  /// **'Kartlarında var'**
  String get inYourCards;

  /// No description provided for @posNoun.
  ///
  /// In tr, this message translates to:
  /// **'isim'**
  String get posNoun;

  /// No description provided for @posVerb.
  ///
  /// In tr, this message translates to:
  /// **'fiil'**
  String get posVerb;

  /// No description provided for @posAdj.
  ///
  /// In tr, this message translates to:
  /// **'sıfat'**
  String get posAdj;

  /// No description provided for @posAdv.
  ///
  /// In tr, this message translates to:
  /// **'zarf'**
  String get posAdv;

  /// No description provided for @posPron.
  ///
  /// In tr, this message translates to:
  /// **'zamir'**
  String get posPron;

  /// No description provided for @posPrep.
  ///
  /// In tr, this message translates to:
  /// **'edat'**
  String get posPrep;

  /// No description provided for @posConj.
  ///
  /// In tr, this message translates to:
  /// **'bağlaç'**
  String get posConj;

  /// No description provided for @posIntj.
  ///
  /// In tr, this message translates to:
  /// **'ünlem'**
  String get posIntj;

  /// No description provided for @posDet.
  ///
  /// In tr, this message translates to:
  /// **'belirteç'**
  String get posDet;

  /// No description provided for @posNum.
  ///
  /// In tr, this message translates to:
  /// **'sayı'**
  String get posNum;

  /// No description provided for @posName.
  ///
  /// In tr, this message translates to:
  /// **'özel ad'**
  String get posName;

  /// No description provided for @posPhrase.
  ///
  /// In tr, this message translates to:
  /// **'deyim'**
  String get posPhrase;

  /// No description provided for @lookUp.
  ///
  /// In tr, this message translates to:
  /// **'Sözlük'**
  String get lookUp;

  /// No description provided for @lookUpWord.
  ///
  /// In tr, this message translates to:
  /// **'“{word}” sözlükte'**
  String lookUpWord(String word);

  /// No description provided for @savedMeaning.
  ///
  /// In tr, this message translates to:
  /// **'Kaydettiğin anlam'**
  String get savedMeaning;

  /// No description provided for @pickMeaningHint.
  ///
  /// In tr, this message translates to:
  /// **'Kartta görmek istediğin anlamlara ve bir örneğe dokunarak seç. Kendi eklediklerin kartta en üstte durur.'**
  String get pickMeaningHint;

  /// No description provided for @removeSaved.
  ///
  /// In tr, this message translates to:
  /// **'Kaydı kaldır'**
  String get removeSaved;

  /// No description provided for @saveWord.
  ///
  /// In tr, this message translates to:
  /// **'Kartlara ekle'**
  String get saveWord;

  /// No description provided for @updateSaved.
  ///
  /// In tr, this message translates to:
  /// **'Kaydı güncelle'**
  String get updateSaved;

  /// No description provided for @tabWords.
  ///
  /// In tr, this message translates to:
  /// **'Kelimeler'**
  String get tabWords;

  /// No description provided for @statusNew.
  ///
  /// In tr, this message translates to:
  /// **'Yeni'**
  String get statusNew;

  /// No description provided for @statusLearning.
  ///
  /// In tr, this message translates to:
  /// **'Öğreniyor'**
  String get statusLearning;

  /// No description provided for @statusKnown.
  ///
  /// In tr, this message translates to:
  /// **'Öğrendim'**
  String get statusKnown;

  /// No description provided for @statusAll.
  ///
  /// In tr, this message translates to:
  /// **'Tümü'**
  String get statusAll;

  /// No description provided for @searchWords.
  ///
  /// In tr, this message translates to:
  /// **'Kelime ya da anlam ara'**
  String get searchWords;

  /// No description provided for @allBooks.
  ///
  /// In tr, this message translates to:
  /// **'Tüm kitaplar'**
  String get allBooks;

  /// No description provided for @nextReview.
  ///
  /// In tr, this message translates to:
  /// **'sonraki tekrar {date}'**
  String nextReview(String date);

  /// No description provided for @goToPage.
  ///
  /// In tr, this message translates to:
  /// **'Sayfaya git'**
  String get goToPage;

  /// No description provided for @study.
  ///
  /// In tr, this message translates to:
  /// **'Çalış'**
  String get study;

  /// No description provided for @againSoon.
  ///
  /// In tr, this message translates to:
  /// **'az sonra'**
  String get againSoon;

  /// No description provided for @inDays.
  ///
  /// In tr, this message translates to:
  /// **'{count, plural, =1{1 gün} other{{count} gün}}'**
  String inDays(int count);

  /// No description provided for @cardsLeft.
  ///
  /// In tr, this message translates to:
  /// **'{count} kart kaldı'**
  String cardsLeft(int count);

  /// No description provided for @showAnswer.
  ///
  /// In tr, this message translates to:
  /// **'Cevabı göster'**
  String get showAnswer;

  /// No description provided for @gradeAgain.
  ///
  /// In tr, this message translates to:
  /// **'Bilemedim'**
  String get gradeAgain;

  /// No description provided for @gradeHard.
  ///
  /// In tr, this message translates to:
  /// **'Zorlandım'**
  String get gradeHard;

  /// No description provided for @gradeGood.
  ///
  /// In tr, this message translates to:
  /// **'Bildim'**
  String get gradeGood;

  /// No description provided for @nothingDue.
  ///
  /// In tr, this message translates to:
  /// **'Bugünlük tekrar yok'**
  String get nothingDue;

  /// No description provided for @studyDone.
  ///
  /// In tr, this message translates to:
  /// **'Bugünlük bitti!'**
  String get studyDone;

  /// No description provided for @dueToday.
  ///
  /// In tr, this message translates to:
  /// **'Bugün {count} kart'**
  String dueToday(int count);

  /// No description provided for @addOwnMeaning.
  ///
  /// In tr, this message translates to:
  /// **'Anlamı kendin ekle'**
  String get addOwnMeaning;

  /// No description provided for @meaningLabel.
  ///
  /// In tr, this message translates to:
  /// **'Anlam'**
  String get meaningLabel;

  /// No description provided for @meaningHelper.
  ///
  /// In tr, this message translates to:
  /// **'Birden çok anlamı virgülle ayır.'**
  String get meaningHelper;

  /// No description provided for @addToDictionary.
  ///
  /// In tr, this message translates to:
  /// **'Sözlüğe ekle'**
  String get addToDictionary;

  /// No description provided for @translationNeedsDownload.
  ///
  /// In tr, this message translates to:
  /// **'Çeviri için dil paketi indirilmeli (Ayarlar › Uygulamalar › Çeviri › İndirilen Diller).'**
  String get translationNeedsDownload;

  /// No description provided for @translationUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'Bu cihazda çeviri yapılamadı.'**
  String get translationUnavailable;

  /// No description provided for @systemDictionaryHint.
  ///
  /// In tr, this message translates to:
  /// **'iOS sözlüğünü yalnızca gösterebiliyoruz; oradaki anlamı uygulamaya aktaramıyoruz. Bulduğun anlamı \"Anlamı kendin ekle\" ile yazabilirsin.'**
  String get systemDictionaryHint;

  /// No description provided for @posUser.
  ///
  /// In tr, this message translates to:
  /// **'senin eklediğin'**
  String get posUser;

  /// No description provided for @cardsSection.
  ///
  /// In tr, this message translates to:
  /// **'Kartlar'**
  String get cardsSection;

  /// No description provided for @dailyGoal.
  ///
  /// In tr, this message translates to:
  /// **'Günlük hedef'**
  String get dailyGoal;

  /// No description provided for @dailyGoalValue.
  ///
  /// In tr, this message translates to:
  /// **'{count} kart'**
  String dailyGoalValue(int count);

  /// No description provided for @dailyReminder.
  ///
  /// In tr, this message translates to:
  /// **'Günlük hatırlatma'**
  String get dailyReminder;

  /// No description provided for @dailyReminderHelp.
  ///
  /// In tr, this message translates to:
  /// **'Tekrarı gelen kart varsa bildirim gönderir'**
  String get dailyReminderHelp;

  /// No description provided for @reminderTime.
  ///
  /// In tr, this message translates to:
  /// **'Hatırlatma saati'**
  String get reminderTime;

  /// No description provided for @reminderPermissionDenied.
  ///
  /// In tr, this message translates to:
  /// **'Bildirim izni verilmedi. iOS Ayarlar › LingoWorm › Bildirimler\'den açabilirsin.'**
  String get reminderPermissionDenied;

  /// No description provided for @reminderTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kelime tekrarı'**
  String get reminderTitle;

  /// No description provided for @reminderBody.
  ///
  /// In tr, this message translates to:
  /// **'{count, plural, =1{Bugün 1 kartın var.} other{Bugün {count} kartın var.}}'**
  String reminderBody(int count);

  /// No description provided for @goalProgress.
  ///
  /// In tr, this message translates to:
  /// **'Bugünkü hedef: {done} / {goal}'**
  String goalProgress(int done, int goal);

  /// No description provided for @dataSection.
  ///
  /// In tr, this message translates to:
  /// **'Veriler'**
  String get dataSection;

  /// No description provided for @exportCards.
  ///
  /// In tr, this message translates to:
  /// **'Kartları dışa aktar'**
  String get exportCards;

  /// No description provided for @exportCardsHelp.
  ///
  /// In tr, this message translates to:
  /// **'Anki ya da tablo (CSV) olarak'**
  String get exportCardsHelp;

  /// No description provided for @exportAnki.
  ///
  /// In tr, this message translates to:
  /// **'Anki için'**
  String get exportAnki;

  /// No description provided for @exportAnkiHelp.
  ///
  /// In tr, this message translates to:
  /// **'Anki\'de Dosya › İçe Aktar ile açılır; ön yüz kelime ve cümle, arka yüz anlam'**
  String get exportAnkiHelp;

  /// No description provided for @exportCsv.
  ///
  /// In tr, this message translates to:
  /// **'Tablo (CSV)'**
  String get exportCsv;

  /// No description provided for @exportCsvHelp.
  ///
  /// In tr, this message translates to:
  /// **'Excel, Numbers ya da Google Sheets'**
  String get exportCsvHelp;

  /// No description provided for @backup.
  ///
  /// In tr, this message translates to:
  /// **'Yedekle'**
  String get backup;

  /// No description provided for @backupHelp.
  ///
  /// In tr, this message translates to:
  /// **'Kitaplar, sayfa görüntüleri, vurgular ve kartlar tek dosyada'**
  String get backupHelp;

  /// No description provided for @backupPreparing.
  ///
  /// In tr, this message translates to:
  /// **'Yedek hazırlanıyor…'**
  String get backupPreparing;

  /// No description provided for @backupFailed.
  ///
  /// In tr, this message translates to:
  /// **'Yedek oluşturulamadı.'**
  String get backupFailed;

  /// No description provided for @restore.
  ///
  /// In tr, this message translates to:
  /// **'Yedekten geri yükle'**
  String get restore;

  /// No description provided for @restoreHelp.
  ///
  /// In tr, this message translates to:
  /// **'Daha önce aldığın bir yedeği seç'**
  String get restoreHelp;

  /// No description provided for @restoreWarning.
  ///
  /// In tr, this message translates to:
  /// **'Geri yükleme şu anki bütün kitapları, vurguları ve kartları yedektekilerle değiştirir. Emin değilsen önce yedek al.'**
  String get restoreWarning;

  /// No description provided for @restoreChooseFile.
  ///
  /// In tr, this message translates to:
  /// **'Dosya seç'**
  String get restoreChooseFile;

  /// No description provided for @restoreInvalid.
  ///
  /// In tr, this message translates to:
  /// **'Bu dosya bir LingoWorm yedeği değil.'**
  String get restoreInvalid;

  /// No description provided for @restoreReadyTitle.
  ///
  /// In tr, this message translates to:
  /// **'Yedek hazır'**
  String get restoreReadyTitle;

  /// No description provided for @restoreReady.
  ///
  /// In tr, this message translates to:
  /// **'Geri yüklemeyi bitirmek için uygulamayı tamamen kapatıp yeniden aç (uygulama değiştiriciden yukarı kaydır).'**
  String get restoreReady;

  /// No description provided for @highlightAction.
  ///
  /// In tr, this message translates to:
  /// **'Vurgula'**
  String get highlightAction;

  /// No description provided for @comparePageImage.
  ///
  /// In tr, this message translates to:
  /// **'Sayfanın görüntüsü'**
  String get comparePageImage;

  /// No description provided for @close.
  ///
  /// In tr, this message translates to:
  /// **'Kapat'**
  String get close;

  /// No description provided for @imageMissing.
  ///
  /// In tr, this message translates to:
  /// **'Bu sayfanın görüntüsü yok.'**
  String get imageMissing;

  /// No description provided for @onlineFailed.
  ///
  /// In tr, this message translates to:
  /// **'İnternete bağlanılamadı.'**
  String get onlineFailed;

  /// No description provided for @onlineNothing.
  ///
  /// In tr, this message translates to:
  /// **'İnternette çeviri bulunamadı; anlamı kendin yazabilirsin.'**
  String get onlineNothing;

  /// No description provided for @searchWeb.
  ///
  /// In tr, this message translates to:
  /// **'Web\'de bak'**
  String get searchWeb;

  /// No description provided for @translation.
  ///
  /// In tr, this message translates to:
  /// **'Çeviri'**
  String get translation;

  /// No description provided for @translatedOnline.
  ///
  /// In tr, this message translates to:
  /// **'İnternetten çevrildi'**
  String get translatedOnline;

  /// No description provided for @translatedOnDevice.
  ///
  /// In tr, this message translates to:
  /// **'Cihazda çevrildi'**
  String get translatedOnDevice;

  /// No description provided for @translationNeedsDownloadShort.
  ///
  /// In tr, this message translates to:
  /// **'Cihazda çeviri için dil paketi indirilmeli.'**
  String get translationNeedsDownloadShort;

  /// No description provided for @downloadLanguage.
  ///
  /// In tr, this message translates to:
  /// **'Dil paketini indir'**
  String get downloadLanguage;

  /// No description provided for @translateOnline.
  ///
  /// In tr, this message translates to:
  /// **'İnternetten çevir'**
  String get translateOnline;

  /// No description provided for @searchInBook.
  ///
  /// In tr, this message translates to:
  /// **'Kitapta ara'**
  String get searchInBook;

  /// No description provided for @noSearchResults.
  ///
  /// In tr, this message translates to:
  /// **'Sonuç yok'**
  String get noSearchResults;

  /// No description provided for @searchResults.
  ///
  /// In tr, this message translates to:
  /// **'{count} sonuç'**
  String searchResults(int count);

  /// No description provided for @readingSection.
  ///
  /// In tr, this message translates to:
  /// **'Okuma'**
  String get readingSection;

  /// No description provided for @readingDefaultsHelp.
  ///
  /// In tr, this message translates to:
  /// **'Yazı tipi, boyut, tema ve okuma biçimi; tüm kitaplarda geçerli'**
  String get readingDefaultsHelp;

  /// No description provided for @scanSection.
  ///
  /// In tr, this message translates to:
  /// **'Tarama'**
  String get scanSection;

  /// No description provided for @autoCaptureSetting.
  ///
  /// In tr, this message translates to:
  /// **'Otomatik çekim'**
  String get autoCaptureSetting;

  /// No description provided for @scanSteadiness.
  ///
  /// In tr, this message translates to:
  /// **'Çekim hassasiyeti'**
  String get scanSteadiness;

  /// No description provided for @steadinessFast.
  ///
  /// In tr, this message translates to:
  /// **'Hızlı'**
  String get steadinessFast;

  /// No description provided for @steadinessNormal.
  ///
  /// In tr, this message translates to:
  /// **'Normal'**
  String get steadinessNormal;

  /// No description provided for @steadinessCareful.
  ///
  /// In tr, this message translates to:
  /// **'Dikkatli (sayfa tam durunca)'**
  String get steadinessCareful;

  /// No description provided for @spreadScanSetting.
  ///
  /// In tr, this message translates to:
  /// **'Çift sayfa'**
  String get spreadScanSetting;

  /// No description provided for @keepPageImages.
  ///
  /// In tr, this message translates to:
  /// **'Sayfa fotoğraflarını sakla'**
  String get keepPageImages;

  /// No description provided for @keepPageImagesHelp.
  ///
  /// In tr, this message translates to:
  /// **'Kapalıysa metin okununca fotoğraf silinir; yer açar ama sayfanın görüntüsüne bakılamaz'**
  String get keepPageImagesHelp;

  /// No description provided for @wordCount.
  ///
  /// In tr, this message translates to:
  /// **'{count} kelime'**
  String wordCount(int count);

  /// No description provided for @highlightCount.
  ///
  /// In tr, this message translates to:
  /// **'{count} vurgu'**
  String highlightCount(int count);

  /// No description provided for @download.
  ///
  /// In tr, this message translates to:
  /// **'İndir'**
  String get download;

  /// No description provided for @offlineModelTitle.
  ///
  /// In tr, this message translates to:
  /// **'İnternetsiz çeviri'**
  String get offlineModelTitle;

  /// No description provided for @offlineModelBody.
  ///
  /// In tr, this message translates to:
  /// **'Apple Çeviri bu cihazda kullanılamıyor. Google\'ın cihaz içi çeviri modelini indirebilirsin (dil başına yaklaşık 30 MB, bir kez internet gerekir). Sonra çeviri internetsiz çalışır.'**
  String get offlineModelBody;

  /// No description provided for @offlineModelDownloading.
  ///
  /// In tr, this message translates to:
  /// **'Çeviri modeli indiriliyor…'**
  String get offlineModelDownloading;

  /// No description provided for @cardMeaningTitle.
  ///
  /// In tr, this message translates to:
  /// **'Çeviri ve anlam'**
  String get cardMeaningTitle;

  /// No description provided for @cardMeaningHelp.
  ///
  /// In tr, this message translates to:
  /// **'Önerilere dokununca anlamın başına eklenir.'**
  String get cardMeaningHelp;

  /// No description provided for @translateOnDevice.
  ///
  /// In tr, this message translates to:
  /// **'Cihazda çevir'**
  String get translateOnDevice;

  /// No description provided for @alsoAddToDictionary.
  ///
  /// In tr, this message translates to:
  /// **'Seçtiğin çevirileri sözlüğe de ekle'**
  String get alsoAddToDictionary;

  /// No description provided for @translateCard.
  ///
  /// In tr, this message translates to:
  /// **'Çeviri ekle'**
  String get translateCard;

  /// No description provided for @spreadScanHelp.
  ///
  /// In tr, this message translates to:
  /// **'Açık kitabın iki sayfası tek çekimde'**
  String get spreadScanHelp;

  /// No description provided for @streakDays.
  ///
  /// In tr, this message translates to:
  /// **'{count} gün seri'**
  String streakDays(int count);

  /// No description provided for @bestStreak.
  ///
  /// In tr, this message translates to:
  /// **'En uzun seri: {count} gün'**
  String bestStreak(int count);

  /// No description provided for @streakStartHint.
  ///
  /// In tr, this message translates to:
  /// **'Bugün en az bir dakika oku ya da kart çalış, seri başlasın.'**
  String get streakStartHint;

  /// No description provided for @thisWeek.
  ///
  /// In tr, this message translates to:
  /// **'Bu hafta'**
  String get thisWeek;

  /// No description provided for @minutesRead.
  ///
  /// In tr, this message translates to:
  /// **'dk okuma'**
  String get minutesRead;

  /// No description provided for @cardsStudied.
  ///
  /// In tr, this message translates to:
  /// **'kart'**
  String get cardsStudied;

  /// No description provided for @activeDays.
  ///
  /// In tr, this message translates to:
  /// **'etkin gün'**
  String get activeDays;

  /// No description provided for @promptReverse.
  ///
  /// In tr, this message translates to:
  /// **'Bu anlamdaki kelime ne?'**
  String get promptReverse;

  /// No description provided for @promptCloze.
  ///
  /// In tr, this message translates to:
  /// **'Boşluğa gelen kelime ne?'**
  String get promptCloze;

  /// No description provided for @promptListening.
  ///
  /// In tr, this message translates to:
  /// **'Dinle: kelime ne, anlamı ne?'**
  String get promptListening;

  /// No description provided for @listenAgain.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden dinle'**
  String get listenAgain;

  /// No description provided for @studyCardTypes.
  ///
  /// In tr, this message translates to:
  /// **'Kart türleri'**
  String get studyCardTypes;

  /// No description provided for @cardTypeClassic.
  ///
  /// In tr, this message translates to:
  /// **'Kelimeden anlam'**
  String get cardTypeClassic;

  /// No description provided for @cardTypeReverse.
  ///
  /// In tr, this message translates to:
  /// **'Anlamdan kelime'**
  String get cardTypeReverse;

  /// No description provided for @cardTypeCloze.
  ///
  /// In tr, this message translates to:
  /// **'Cümlede boşluk doldurma'**
  String get cardTypeCloze;

  /// No description provided for @cardTypeListening.
  ///
  /// In tr, this message translates to:
  /// **'Dinleyip bulma'**
  String get cardTypeListening;

  /// No description provided for @studyCardTypesHelp.
  ///
  /// In tr, this message translates to:
  /// **'Her kart tekrarda seçili türler arasında sırayla sorulur.'**
  String get studyCardTypesHelp;

  /// No description provided for @chapterWords.
  ///
  /// In tr, this message translates to:
  /// **'Bölüm kelimeleri'**
  String get chapterWords;

  /// No description provided for @chapterWordsHelp.
  ///
  /// In tr, this message translates to:
  /// **'Bu bölümde geçen, yaygın olmayan ve kartlarında bulunmayan {count} kelime. En sık geçenler üstte.'**
  String chapterWordsHelp(int count);

  /// No description provided for @chapterWordsEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Bu bölümde kartlarına eklenecek yeni kelime bulunamadı.'**
  String get chapterWordsEmpty;

  /// No description provided for @selectAll.
  ///
  /// In tr, this message translates to:
  /// **'Tümünü seç'**
  String get selectAll;

  /// No description provided for @selectNone.
  ///
  /// In tr, this message translates to:
  /// **'Seçimi kaldır'**
  String get selectNone;

  /// No description provided for @addSelectedToCards.
  ///
  /// In tr, this message translates to:
  /// **'Kartlara ekle ({count})'**
  String addSelectedToCards(int count);

  /// No description provided for @wordsAddedToCards.
  ///
  /// In tr, this message translates to:
  /// **'{count} kelime kartlara eklendi'**
  String wordsAddedToCards(int count);

  /// No description provided for @voice.
  ///
  /// In tr, this message translates to:
  /// **'Ses'**
  String get voice;

  /// No description provided for @voiceHelp.
  ///
  /// In tr, this message translates to:
  /// **'Telaffuz ve sesli okuma için'**
  String get voiceHelp;

  /// No description provided for @voiceAuto.
  ///
  /// In tr, this message translates to:
  /// **'Otomatik (yüklü en iyi ses)'**
  String get voiceAuto;

  /// No description provided for @voiceQualityPremium.
  ///
  /// In tr, this message translates to:
  /// **'Premium'**
  String get voiceQualityPremium;

  /// No description provided for @voiceQualityEnhanced.
  ///
  /// In tr, this message translates to:
  /// **'Gelişmiş'**
  String get voiceQualityEnhanced;

  /// No description provided for @voiceQualityDefault.
  ///
  /// In tr, this message translates to:
  /// **'Standart'**
  String get voiceQualityDefault;

  /// No description provided for @voiceDownloadHint.
  ///
  /// In tr, this message translates to:
  /// **'Daha doğal sesler için iPhone\'da Ayarlar › Erişilebilirlik › Seslendirilen İçerik › Sesler › English bölümünden Premium ya da Gelişmiş bir ses indir (ör. Ava, Zoe, Evan). İndirdikten sonra burada görünür.'**
  String get voiceDownloadHint;

  /// No description provided for @voicePreviewText.
  ///
  /// In tr, this message translates to:
  /// **'The quick brown fox jumps over the lazy dog.'**
  String get voicePreviewText;

  /// No description provided for @listen.
  ///
  /// In tr, this message translates to:
  /// **'Dinle'**
  String get listen;

  /// No description provided for @readingRate.
  ///
  /// In tr, this message translates to:
  /// **'Okuma hızı'**
  String get readingRate;

  /// No description provided for @noVoices.
  ///
  /// In tr, this message translates to:
  /// **'Bu dil için ses bulunamadı.'**
  String get noVoices;

  /// No description provided for @readAloud.
  ///
  /// In tr, this message translates to:
  /// **'Sesli oku'**
  String get readAloud;

  /// No description provided for @stopReading.
  ///
  /// In tr, this message translates to:
  /// **'Okumayı durdur'**
  String get stopReading;

  /// No description provided for @percentShort.
  ///
  /// In tr, this message translates to:
  /// **'%{percent}'**
  String percentShort(int percent);

  /// No description provided for @readFromHere.
  ///
  /// In tr, this message translates to:
  /// **'Buradan oku'**
  String get readFromHere;

  /// No description provided for @pronunciationPractice.
  ///
  /// In tr, this message translates to:
  /// **'Telaffuz alıştırması'**
  String get pronunciationPractice;

  /// No description provided for @practicePronunciation.
  ///
  /// In tr, this message translates to:
  /// **'Telaffuzunu dene'**
  String get practicePronunciation;

  /// No description provided for @speakNow.
  ///
  /// In tr, this message translates to:
  /// **'Oku'**
  String get speakNow;

  /// No description provided for @listeningNow.
  ///
  /// In tr, this message translates to:
  /// **'Dinliyorum…'**
  String get listeningNow;

  /// No description provided for @tryAgain.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden dene'**
  String get tryAgain;

  /// No description provided for @heardText.
  ///
  /// In tr, this message translates to:
  /// **'Duyulan: {text}'**
  String heardText(String text);

  /// No description provided for @scoreCorrect.
  ///
  /// In tr, this message translates to:
  /// **'%{percent} doğru'**
  String scoreCorrect(int percent);

  /// No description provided for @scoreGreat.
  ///
  /// In tr, this message translates to:
  /// **'Harika!'**
  String get scoreGreat;

  /// No description provided for @scoreGood.
  ///
  /// In tr, this message translates to:
  /// **'Kırmızı kelimelere dokunup nasıl okunduğunu dinle, sonra yeniden dene.'**
  String get scoreGood;

  /// No description provided for @scoreRetry.
  ///
  /// In tr, this message translates to:
  /// **'Önce Dinle ile metni dinleyip yeniden dene.'**
  String get scoreRetry;

  /// No description provided for @micPermissionNeeded.
  ///
  /// In tr, this message translates to:
  /// **'Mikrofon ve konuşma tanıma izni gerekli. iPhone Ayarlar › LingoWorm bölümünden izin verebilirsin.'**
  String get micPermissionNeeded;

  /// No description provided for @recognitionUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'Bu dil için konuşma tanıma şu an kullanılamıyor.'**
  String get recognitionUnavailable;

  /// No description provided for @stepSpine.
  ///
  /// In tr, this message translates to:
  /// **'Sırt'**
  String get stepSpine;

  /// No description provided for @pointAtSpine.
  ///
  /// In tr, this message translates to:
  /// **'Kitabın sırtını çek. Kitabı düz bir zemine yatır ya da raftan çıkarıp tut; sırt kadrajda dik ya da yatay durabilir.'**
  String get pointAtSpine;

  /// No description provided for @spineFoundHint.
  ///
  /// In tr, this message translates to:
  /// **'Sırt bulundu. Köşeler yanlışsa sürükleyerek düzelt.'**
  String get spineFoundHint;

  /// No description provided for @spineAdjustHint.
  ///
  /// In tr, this message translates to:
  /// **'Sırt bulunamadı. Dört köşeyi sırtın köşelerine sürükle.'**
  String get spineAdjustHint;

  /// No description provided for @spineStepInfo.
  ///
  /// In tr, this message translates to:
  /// **'Sırt fotoğrafı, kitaplığın raf görünümünde kitabın raftaki görüntüsü olur. Çekmezsen sırt kapağın renginden üretilir.'**
  String get spineStepInfo;

  /// No description provided for @takeSpinePhoto.
  ///
  /// In tr, this message translates to:
  /// **'Sırtı çek'**
  String get takeSpinePhoto;

  /// No description provided for @addSpine.
  ///
  /// In tr, this message translates to:
  /// **'Sırt fotoğrafı ekle'**
  String get addSpine;

  /// No description provided for @retakeSpine.
  ///
  /// In tr, this message translates to:
  /// **'Sırt fotoğrafını yeniden çek'**
  String get retakeSpine;

  /// No description provided for @faceFront.
  ///
  /// In tr, this message translates to:
  /// **'Ön'**
  String get faceFront;

  /// No description provided for @faceBack.
  ///
  /// In tr, this message translates to:
  /// **'Arka'**
  String get faceBack;

  /// No description provided for @libraryViewMode.
  ///
  /// In tr, this message translates to:
  /// **'Görünüm'**
  String get libraryViewMode;

  /// No description provided for @viewGrid.
  ///
  /// In tr, this message translates to:
  /// **'Izgara'**
  String get viewGrid;

  /// No description provided for @viewList.
  ///
  /// In tr, this message translates to:
  /// **'Liste'**
  String get viewList;

  /// No description provided for @viewShelf.
  ///
  /// In tr, this message translates to:
  /// **'Raf'**
  String get viewShelf;

  /// No description provided for @addShelf.
  ///
  /// In tr, this message translates to:
  /// **'Raf ekle'**
  String get addShelf;

  /// No description provided for @removeShelf.
  ///
  /// In tr, this message translates to:
  /// **'Rafı kaldır'**
  String get removeShelf;

  /// No description provided for @shelfRemoved.
  ///
  /// In tr, this message translates to:
  /// **'Raf kaldırıldı'**
  String get shelfRemoved;

  /// No description provided for @shelfScan.
  ///
  /// In tr, this message translates to:
  /// **'Raftan ekle'**
  String get shelfScan;

  /// No description provided for @shelfScanHint.
  ///
  /// In tr, this message translates to:
  /// **'Rafı karşıdan çek; sırt yazıları okunabilsin'**
  String get shelfScanHint;

  /// No description provided for @findingSpines.
  ///
  /// In tr, this message translates to:
  /// **'Sırtlar aranıyor…'**
  String get findingSpines;

  /// No description provided for @noSpinesFound.
  ///
  /// In tr, this message translates to:
  /// **'Sırt bulunamadı. Rafı karşıdan, yazılar okunacak kadar yakından çek.'**
  String get noSpinesFound;

  /// No description provided for @shelfScanReviewHint.
  ///
  /// In tr, this message translates to:
  /// **'Adları kontrol et. Sırta dokunarak kenarlarını düzeltebilirsin.'**
  String get shelfScanReviewHint;

  /// No description provided for @alreadyInLibrary.
  ///
  /// In tr, this message translates to:
  /// **'Kitaplıkta var: {title}'**
  String alreadyInLibrary(String title);

  /// No description provided for @coverLookupSearching.
  ///
  /// In tr, this message translates to:
  /// **'İnternette aranıyor…'**
  String get coverLookupSearching;

  /// No description provided for @coverLookupIsThis.
  ///
  /// In tr, this message translates to:
  /// **'Bu kitap mı?'**
  String get coverLookupIsThis;

  /// No description provided for @coverLookupUseCover.
  ///
  /// In tr, this message translates to:
  /// **'Kapağı kullan'**
  String get coverLookupUseCover;

  /// No description provided for @coverLookupApplyInfo.
  ///
  /// In tr, this message translates to:
  /// **'Adı ve yazarı bununla değiştir'**
  String get coverLookupApplyInfo;

  /// No description provided for @onlineCoverLookup.
  ///
  /// In tr, this message translates to:
  /// **'Raf taramasında kapak ara'**
  String get onlineCoverLookup;

  /// No description provided for @onlineCoverLookupHelp.
  ///
  /// In tr, this message translates to:
  /// **'Sırttan okunan ad ve yazar Open Library ve Google Books\'ta aranır; yalnız bunlar gönderilir'**
  String get onlineCoverLookupHelp;

  /// No description provided for @internetSection.
  ///
  /// In tr, this message translates to:
  /// **'İnternet'**
  String get internetSection;

  /// No description provided for @internetFeatures.
  ///
  /// In tr, this message translates to:
  /// **'İnternet özellikleri'**
  String get internetFeatures;

  /// No description provided for @internetFeaturesHelp.
  ///
  /// In tr, this message translates to:
  /// **'Kapalıyken web\'de bakma, internetten anlam ve çeviri bulma, raf taramasında kapak arama gizlenir. Çocuklar kullanırken kapatabilirsin.'**
  String get internetFeaturesHelp;

  /// No description provided for @internetPinSet.
  ///
  /// In tr, this message translates to:
  /// **'İnternet PIN\'i belirle'**
  String get internetPinSet;

  /// No description provided for @internetPinSetHelp.
  ///
  /// In tr, this message translates to:
  /// **'İnternet özelliklerini yeniden açmak için bu PIN sorulur.'**
  String get internetPinSetHelp;

  /// No description provided for @internetPinEnter.
  ///
  /// In tr, this message translates to:
  /// **'İnternet PIN\'i'**
  String get internetPinEnter;

  /// No description provided for @internetPinLabel.
  ///
  /// In tr, this message translates to:
  /// **'PIN (4-8 rakam)'**
  String get internetPinLabel;

  /// No description provided for @internetPinRepeat.
  ///
  /// In tr, this message translates to:
  /// **'PIN\'i tekrar yaz'**
  String get internetPinRepeat;

  /// No description provided for @internetPinMismatch.
  ///
  /// In tr, this message translates to:
  /// **'PIN\'ler aynı değil'**
  String get internetPinMismatch;

  /// No description provided for @internetPinWrong.
  ///
  /// In tr, this message translates to:
  /// **'PIN yanlış'**
  String get internetPinWrong;

  /// No description provided for @internetPinChange.
  ///
  /// In tr, this message translates to:
  /// **'İnternet PIN\'ini değiştir'**
  String get internetPinChange;

  /// No description provided for @otherCovers.
  ///
  /// In tr, this message translates to:
  /// **'Diğer kapaklar'**
  String get otherCovers;

  /// No description provided for @otherCoversNone.
  ///
  /// In tr, this message translates to:
  /// **'Başka kapak bulunamadı'**
  String get otherCoversNone;

  /// No description provided for @otherCoversFailed.
  ///
  /// In tr, this message translates to:
  /// **'Kapaklar alınamadı. İnternet bağlantını kontrol et.'**
  String get otherCoversFailed;

  /// No description provided for @coverDownloadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Kapak indirilemedi'**
  String get coverDownloadFailed;

  /// Kapağı olmayan kitabın kapağını ada ve yazara göre internetten bulup takar
  ///
  /// In tr, this message translates to:
  /// **'İnternetten getir'**
  String get fetchCover;

  /// No description provided for @coverNotFound.
  ///
  /// In tr, this message translates to:
  /// **'İnternette bu kitabın kapağı bulunamadı'**
  String get coverNotFound;

  /// No description provided for @fetchCoverOnline.
  ///
  /// In tr, this message translates to:
  /// **'Kapağı internetten getir'**
  String get fetchCoverOnline;

  /// No description provided for @addFrontCover.
  ///
  /// In tr, this message translates to:
  /// **'Ön kapak ekle'**
  String get addFrontCover;

  /// No description provided for @retakeFrontCover.
  ///
  /// In tr, this message translates to:
  /// **'Ön kapağı yeniden çek'**
  String get retakeFrontCover;

  /// No description provided for @retakeCover.
  ///
  /// In tr, this message translates to:
  /// **'Kapağı yeniden çek'**
  String get retakeCover;

  /// No description provided for @pickFrontCover.
  ///
  /// In tr, this message translates to:
  /// **'Kapağı seç'**
  String get pickFrontCover;

  /// No description provided for @pickBackCover.
  ///
  /// In tr, this message translates to:
  /// **'Arka kapak da bulundu: istersen seç'**
  String get pickBackCover;

  /// Kitabın kapak ve sırt fotoğraflarını değiştirme penceresi
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraflar'**
  String get bookPhotos;

  /// No description provided for @googleBooksKey.
  ///
  /// In tr, this message translates to:
  /// **'Google Books anahtarı'**
  String get googleBooksKey;

  /// No description provided for @googleBooksKeySaved.
  ///
  /// In tr, this message translates to:
  /// **'Kayıtlı (••••{end})'**
  String googleBooksKeySaved(String end);

  /// No description provided for @googleBooksKeyNone.
  ///
  /// In tr, this message translates to:
  /// **'Yok: Türkçe kitaplarda daha az kapak bulunur'**
  String get googleBooksKeyNone;

  /// No description provided for @addToShelfCount.
  ///
  /// In tr, this message translates to:
  /// **'Rafa ekle ({count})'**
  String addToShelfCount(int count);

  /// No description provided for @booksAddedToShelf.
  ///
  /// In tr, this message translates to:
  /// **'{count} kitap rafa eklendi'**
  String booksAddedToShelf(int count);

  /// No description provided for @adjustSpine.
  ///
  /// In tr, this message translates to:
  /// **'Sırtı düzelt'**
  String get adjustSpine;

  /// No description provided for @completeBook.
  ///
  /// In tr, this message translates to:
  /// **'Eksikleri tamamla'**
  String get completeBook;

  /// No description provided for @addBackCoverLabel.
  ///
  /// In tr, this message translates to:
  /// **'Arka kapağı ekle'**
  String get addBackCoverLabel;

  /// No description provided for @pickFromGallery.
  ///
  /// In tr, this message translates to:
  /// **'Galeriden seç'**
  String get pickFromGallery;

  /// No description provided for @shelfTheme.
  ///
  /// In tr, this message translates to:
  /// **'Raf teması'**
  String get shelfTheme;

  /// No description provided for @themeWalnut.
  ///
  /// In tr, this message translates to:
  /// **'Ceviz'**
  String get themeWalnut;

  /// No description provided for @themeOak.
  ///
  /// In tr, this message translates to:
  /// **'Açık meşe'**
  String get themeOak;

  /// No description provided for @themeWhite.
  ///
  /// In tr, this message translates to:
  /// **'Beyaz'**
  String get themeWhite;

  /// No description provided for @sortShelves.
  ///
  /// In tr, this message translates to:
  /// **'Rafları sırala'**
  String get sortShelves;

  /// No description provided for @shelfSearch.
  ///
  /// In tr, this message translates to:
  /// **'Rafta ara'**
  String get shelfSearch;

  /// No description provided for @shelfSearchHint.
  ///
  /// In tr, this message translates to:
  /// **'Kitap adı ya da yazar'**
  String get shelfSearchHint;

  /// No description provided for @sortByTitle.
  ///
  /// In tr, this message translates to:
  /// **'Ada göre'**
  String get sortByTitle;

  /// No description provided for @sortByAuthor.
  ///
  /// In tr, this message translates to:
  /// **'Yazara göre'**
  String get sortByAuthor;

  /// No description provided for @sortByAdded.
  ///
  /// In tr, this message translates to:
  /// **'Eklenme sırasına göre'**
  String get sortByAdded;

  /// No description provided for @shelvesSorted.
  ///
  /// In tr, this message translates to:
  /// **'Raflar sıralandı'**
  String get shelvesSorted;

  /// No description provided for @aboutSection.
  ///
  /// In tr, this message translates to:
  /// **'Hakkında'**
  String get aboutSection;

  /// No description provided for @swipeHint.
  ///
  /// In tr, this message translates to:
  /// **'Sağa: bildim · Sola: bilemedim · Yukarı: zorlandım'**
  String get swipeHint;

  /// No description provided for @bestCombo.
  ///
  /// In tr, this message translates to:
  /// **'En uzun kombo ×{count}'**
  String bestCombo(int count);

  /// No description provided for @learnedThisSession.
  ///
  /// In tr, this message translates to:
  /// **'Öğrendiğin kelimeler ({count})'**
  String learnedThisSession(int count);

  /// No description provided for @levelA1.
  ///
  /// In tr, this message translates to:
  /// **'Başlangıç'**
  String get levelA1;

  /// No description provided for @levelA2.
  ///
  /// In tr, this message translates to:
  /// **'Temel'**
  String get levelA2;

  /// No description provided for @levelB1.
  ///
  /// In tr, this message translates to:
  /// **'Orta'**
  String get levelB1;

  /// No description provided for @levelB2.
  ///
  /// In tr, this message translates to:
  /// **'Orta üstü'**
  String get levelB2;

  /// No description provided for @levelC1.
  ///
  /// In tr, this message translates to:
  /// **'İleri'**
  String get levelC1;

  /// No description provided for @levelC2.
  ///
  /// In tr, this message translates to:
  /// **'Ustalık'**
  String get levelC2;

  /// No description provided for @levelOff.
  ///
  /// In tr, this message translates to:
  /// **'Seviyeler kapalı'**
  String get levelOff;

  /// No description provided for @wordLevels.
  ///
  /// In tr, this message translates to:
  /// **'Kelime seviyeleri'**
  String get wordLevels;

  /// No description provided for @wordLevelsHint.
  ///
  /// In tr, this message translates to:
  /// **'Seçilen ve üstündeki seviyelerdeki kelimeler renklenir'**
  String get wordLevelsHint;

  /// No description provided for @bookLevel.
  ///
  /// In tr, this message translates to:
  /// **'Kitabın seviyesi'**
  String get bookLevel;

  /// No description provided for @bookLevelHint.
  ///
  /// In tr, this message translates to:
  /// **'Kelimelerin %95\'i bu seviyede ya da altında'**
  String get bookLevelHint;

  /// No description provided for @goalDoneToday.
  ///
  /// In tr, this message translates to:
  /// **'Bugünkü hedef tamam'**
  String get goalDoneToday;

  /// No description provided for @goalCardsLeft.
  ///
  /// In tr, this message translates to:
  /// **'Hedefe {count} kart kaldı'**
  String goalCardsLeft(int count);

  /// No description provided for @goalDays.
  ///
  /// In tr, this message translates to:
  /// **'Hedef tutan gün'**
  String get goalDays;

  /// No description provided for @goalReached.
  ///
  /// In tr, this message translates to:
  /// **'Günlük hedefe ulaştın!'**
  String get goalReached;

  /// Okuma sayfası rengi raf temasına uyar
  ///
  /// In tr, this message translates to:
  /// **'Rafa uy'**
  String get themeAuto;

  /// Ayarlar: raf teması uygulamanın genel temasını belirler
  ///
  /// In tr, this message translates to:
  /// **'Tema'**
  String get appTheme;

  /// No description provided for @appThemeHint.
  ///
  /// In tr, this message translates to:
  /// **'Raf teması bütün uygulamanın renklerini belirler'**
  String get appThemeHint;

  /// No description provided for @badgesTitle.
  ///
  /// In tr, this message translates to:
  /// **'Rozetler'**
  String get badgesTitle;

  /// No description provided for @badgesSummary.
  ///
  /// In tr, this message translates to:
  /// **'Rozetler · {earned} / {total}'**
  String badgesSummary(int earned, int total);

  /// No description provided for @badgeEarnedOn.
  ///
  /// In tr, this message translates to:
  /// **'Kazanıldı · {date}'**
  String badgeEarnedOn(String date);

  /// No description provided for @newBadge.
  ///
  /// In tr, this message translates to:
  /// **'Yeni rozet!'**
  String get newBadge;

  /// No description provided for @newBadges.
  ///
  /// In tr, this message translates to:
  /// **'{count} yeni rozet!'**
  String newBadges(int count);

  /// No description provided for @seeBadges.
  ///
  /// In tr, this message translates to:
  /// **'Rozetlere bak'**
  String get seeBadges;

  /// No description provided for @badgeStreak7.
  ///
  /// In tr, this message translates to:
  /// **'Bir hafta'**
  String get badgeStreak7;

  /// No description provided for @badgeStreak7Desc.
  ///
  /// In tr, this message translates to:
  /// **'7 gün üst üste oku ya da kart çalış'**
  String get badgeStreak7Desc;

  /// No description provided for @badgeStreak30.
  ///
  /// In tr, this message translates to:
  /// **'Bir ay'**
  String get badgeStreak30;

  /// No description provided for @badgeStreak30Desc.
  ///
  /// In tr, this message translates to:
  /// **'30 gün üst üste oku ya da kart çalış'**
  String get badgeStreak30Desc;

  /// No description provided for @badgeLearned100.
  ///
  /// In tr, this message translates to:
  /// **'Yüz kelime'**
  String get badgeLearned100;

  /// No description provided for @badgeLearned100Desc.
  ///
  /// In tr, this message translates to:
  /// **'100 kelimeyi öğren'**
  String get badgeLearned100Desc;

  /// No description provided for @badgeLearned500.
  ///
  /// In tr, this message translates to:
  /// **'Beş yüz kelime'**
  String get badgeLearned500;

  /// No description provided for @badgeLearned500Desc.
  ///
  /// In tr, this message translates to:
  /// **'500 kelimeyi öğren'**
  String get badgeLearned500Desc;

  /// No description provided for @badgeGoal7.
  ///
  /// In tr, this message translates to:
  /// **'Hedef avcısı'**
  String get badgeGoal7;

  /// No description provided for @badgeGoal7Desc.
  ///
  /// In tr, this message translates to:
  /// **'Günlük kart hedefini 7 gün tuttur'**
  String get badgeGoal7Desc;

  /// No description provided for @badgeRead10h.
  ///
  /// In tr, this message translates to:
  /// **'Kitap kurdu'**
  String get badgeRead10h;

  /// No description provided for @badgeRead10hDesc.
  ///
  /// In tr, this message translates to:
  /// **'Toplam 10 saat oku'**
  String get badgeRead10hDesc;

  /// No description provided for @badgeBookFinished.
  ///
  /// In tr, this message translates to:
  /// **'Son sayfa'**
  String get badgeBookFinished;

  /// No description provided for @badgeBookFinishedDesc.
  ///
  /// In tr, this message translates to:
  /// **'Bir kitabı sonuna kadar oku'**
  String get badgeBookFinishedDesc;

  /// No description provided for @badgeBookMastered.
  ///
  /// In tr, this message translates to:
  /// **'Kitabın kelimeleri'**
  String get badgeBookMastered;

  /// No description provided for @badgeBookMasteredDesc.
  ///
  /// In tr, this message translates to:
  /// **'Bir kitabın bütün kartlarını öğren (en az 10 kart)'**
  String get badgeBookMasteredDesc;

  /// No description provided for @badgeCombo20.
  ///
  /// In tr, this message translates to:
  /// **'Yirmilik kombo'**
  String get badgeCombo20;

  /// No description provided for @badgeCombo20Desc.
  ///
  /// In tr, this message translates to:
  /// **'Tek oturumda 20 kartı art arda bil'**
  String get badgeCombo20Desc;

  /// No description provided for @badgeShelfScan.
  ///
  /// In tr, this message translates to:
  /// **'Raf kaşifi'**
  String get badgeShelfScan;

  /// No description provided for @badgeShelfScanDesc.
  ///
  /// In tr, this message translates to:
  /// **'Raf fotoğrafından kitap ekle'**
  String get badgeShelfScanDesc;

  /// No description provided for @quickRound.
  ///
  /// In tr, this message translates to:
  /// **'Hızlı tur'**
  String get quickRound;

  /// Hızlı turda cevaplanan kart sayısı
  ///
  /// In tr, this message translates to:
  /// **'{count} kart'**
  String quickRoundCount(int count);

  /// No description provided for @quickRoundOver.
  ///
  /// In tr, this message translates to:
  /// **'Süre doldu!'**
  String get quickRoundOver;

  /// No description provided for @quickRoundCards.
  ///
  /// In tr, this message translates to:
  /// **'Kart'**
  String get quickRoundCards;

  /// No description provided for @quickRoundCombo.
  ///
  /// In tr, this message translates to:
  /// **'En uzun kombo'**
  String get quickRoundCombo;

  /// No description provided for @quickRoundAccuracy.
  ///
  /// In tr, this message translates to:
  /// **'İsabet'**
  String get quickRoundAccuracy;

  /// No description provided for @quickRoundAgain.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar'**
  String get quickRoundAgain;

  /// No description provided for @addMeaning.
  ///
  /// In tr, this message translates to:
  /// **'Anlam ekle'**
  String get addMeaning;

  /// No description provided for @meaningRemoved.
  ///
  /// In tr, this message translates to:
  /// **'“{meaning}” silindi'**
  String meaningRemoved(String meaning);

  /// No description provided for @edit.
  ///
  /// In tr, this message translates to:
  /// **'Düzenle'**
  String get edit;

  /// No description provided for @yourHint.
  ///
  /// In tr, this message translates to:
  /// **'İpucun'**
  String get yourHint;

  /// No description provided for @addHint.
  ///
  /// In tr, this message translates to:
  /// **'Kendi ipucunu yaz'**
  String get addHint;

  /// No description provided for @hintHelper.
  ///
  /// In tr, this message translates to:
  /// **'Kelimeyi sana hatırlatacak bir not: benzetme, çağrışım, küçük bir hikâye.'**
  String get hintHelper;

  /// No description provided for @showHint.
  ///
  /// In tr, this message translates to:
  /// **'İpucunu göster'**
  String get showHint;

  /// No description provided for @translating.
  ///
  /// In tr, this message translates to:
  /// **'Çeviri aranıyor…'**
  String get translating;

  /// No description provided for @correctText.
  ///
  /// In tr, this message translates to:
  /// **'Metni düzelt'**
  String get correctText;

  /// No description provided for @textCorrected.
  ///
  /// In tr, this message translates to:
  /// **'Metin düzeltildi'**
  String get textCorrected;

  /// No description provided for @standMode.
  ///
  /// In tr, this message translates to:
  /// **'Stand modu'**
  String get standMode;

  /// No description provided for @standHintStart.
  ///
  /// In tr, this message translates to:
  /// **'Kitabı çerçeveye yerleştir'**
  String get standHintStart;

  /// No description provided for @standHintTurn.
  ///
  /// In tr, this message translates to:
  /// **'Çekildi. Sayfayı çevir'**
  String get standHintTurn;

  /// No description provided for @standHintMoving.
  ///
  /// In tr, this message translates to:
  /// **'Sayfa çevriliyor…'**
  String get standHintMoving;

  /// No description provided for @standHintSettling.
  ///
  /// In tr, this message translates to:
  /// **'Sayfanın oturması bekleniyor…'**
  String get standHintSettling;

  /// No description provided for @standHintHand.
  ///
  /// In tr, this message translates to:
  /// **'Elini sayfadan çek'**
  String get standHintHand;

  /// No description provided for @standHintSteady.
  ///
  /// In tr, this message translates to:
  /// **'Sabit, çekiliyor…'**
  String get standHintSteady;

  /// No description provided for @standHintSame.
  ///
  /// In tr, this message translates to:
  /// **'Bu sayfa çekildi. Sayfayı çevir'**
  String get standHintSame;

  /// No description provided for @standHintCapturing.
  ///
  /// In tr, this message translates to:
  /// **'Çekiliyor…'**
  String get standHintCapturing;

  /// No description provided for @standIntroTitle.
  ///
  /// In tr, this message translates to:
  /// **'Stand modu nasıl kullanılır?'**
  String get standIntroTitle;

  /// No description provided for @standIntroWarning.
  ///
  /// In tr, this message translates to:
  /// **'Telefon bir standa, tripoda ya da sabit bir yere tutturulmuş olmalı. Elde tutarken bu mod çalışmaz, normal taramayı kullan.'**
  String get standIntroWarning;

  /// No description provided for @standIntroStep1.
  ///
  /// In tr, this message translates to:
  /// **'Telefonu kitabın tam üstüne, ekranı yukarı bakacak biçimde sabitle.'**
  String get standIntroStep1;

  /// No description provided for @standIntroStep2.
  ///
  /// In tr, this message translates to:
  /// **'Kitabı açıp iki sayfayı (ya da tek sayfayı) görüntüye sığdır.'**
  String get standIntroStep2;

  /// No description provided for @standIntroStep3.
  ///
  /// In tr, this message translates to:
  /// **'Sayfayı çevir ve elini sayfadan çek. Sayfa oturunca kendiliğinden çekilir.'**
  String get standIntroStep3;

  /// No description provided for @standIntroStep4.
  ///
  /// In tr, this message translates to:
  /// **'Kısa sesi duyunca sonraki sayfaya geç. Bulanık çıkarsa uyarı sesiyle yeniden çekilir.'**
  String get standIntroStep4;

  /// No description provided for @standIntroStart.
  ///
  /// In tr, this message translates to:
  /// **'Başla'**
  String get standIntroStart;

  /// No description provided for @standIntroAnimation.
  ///
  /// In tr, this message translates to:
  /// **'Gösterim: sayfa çevrilir, el çekilir, telefon kendiliğinden çeker'**
  String get standIntroAnimation;

  /// No description provided for @markReadingPlace.
  ///
  /// In tr, this message translates to:
  /// **'Burada kaldım'**
  String get markReadingPlace;

  /// No description provided for @removeReadingPlace.
  ///
  /// In tr, this message translates to:
  /// **'Kaldığım yer işaretini kaldır'**
  String get removeReadingPlace;

  /// No description provided for @readingPlace.
  ///
  /// In tr, this message translates to:
  /// **'Kaldığım yer'**
  String get readingPlace;

  /// No description provided for @readingPlaceMarked.
  ///
  /// In tr, this message translates to:
  /// **'Kaldığın yer işaretlendi: {word}'**
  String readingPlaceMarked(String word);

  /// No description provided for @readingPlaceRemoved.
  ///
  /// In tr, this message translates to:
  /// **'Kaldığın yer işareti kaldırıldı'**
  String get readingPlaceRemoved;

  /// No description provided for @standHintNoPage.
  ///
  /// In tr, this message translates to:
  /// **'Karede sayfa yok, kitabı yerleştir'**
  String get standHintNoPage;

  /// No description provided for @movePage.
  ///
  /// In tr, this message translates to:
  /// **'Yerini değiştir'**
  String get movePage;

  /// No description provided for @movePageHelp.
  ///
  /// In tr, this message translates to:
  /// **'Sonra sayfanın geleceği yere dokun.'**
  String get movePageHelp;

  /// No description provided for @movePageTarget.
  ///
  /// In tr, this message translates to:
  /// **'{page} nereye gelsin? Oradaki sayfaya dokun.'**
  String movePageTarget(String page);

  /// No description provided for @firstPageBadge.
  ///
  /// In tr, this message translates to:
  /// **'İlk sayfa'**
  String get firstPageBadge;

  /// No description provided for @storageSection.
  ///
  /// In tr, this message translates to:
  /// **'Depolama'**
  String get storageSection;

  /// No description provided for @storageBooks.
  ///
  /// In tr, this message translates to:
  /// **'Kitapların kapladığı alan'**
  String get storageBooks;

  /// No description provided for @storageOriginals.
  ///
  /// In tr, this message translates to:
  /// **'{size} orijinal sayfa fotoğrafı'**
  String storageOriginals(String size);

  /// No description provided for @compressPages.
  ///
  /// In tr, this message translates to:
  /// **'Var olan sayfaları sıkıştır'**
  String get compressPages;

  /// No description provided for @compressPagesHelp.
  ///
  /// In tr, this message translates to:
  /// **'Sayfa fotoğraflarını okunaklı kalacak kadar küçültür. Orijinaller ayrıca saklanır; yer, onları silince açılır'**
  String get compressPagesHelp;

  /// No description provided for @compressPagesProgress.
  ///
  /// In tr, this message translates to:
  /// **'{done} / {total} sayfa'**
  String compressPagesProgress(int done, int total);

  /// No description provided for @compressPagesDone.
  ///
  /// In tr, this message translates to:
  /// **'{count} sayfa sıkıştırıldı'**
  String compressPagesDone(int count);

  /// No description provided for @compressPagesFailed.
  ///
  /// In tr, this message translates to:
  /// **'{count} sayfa sıkıştırılamadı; fotoğrafları olduğu gibi duruyor'**
  String compressPagesFailed(int count);

  /// No description provided for @deleteOriginals.
  ///
  /// In tr, this message translates to:
  /// **'Orijinal fotoğrafları sil'**
  String get deleteOriginals;

  /// No description provided for @deleteOriginalsHelp.
  ///
  /// In tr, this message translates to:
  /// **'{size} yer açar; sıkıştırılmış fotoğraflar kalır'**
  String deleteOriginalsHelp(String size);

  /// No description provided for @deleteOriginalsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Orijinal fotoğraflar silinsin mi?'**
  String get deleteOriginalsTitle;

  /// No description provided for @deleteOriginalsWarning.
  ///
  /// In tr, this message translates to:
  /// **'{size} yer açılır. Sayfaların sıkıştırılmış fotoğrafları kalır ama tam boy olanlar geri getirilemez; kırpılmış sayfalar da çekildiği hâline döndürülemez.'**
  String deleteOriginalsWarning(String size);

  /// No description provided for @tidyPages.
  ///
  /// In tr, this message translates to:
  /// **'Sayfaları düzenle'**
  String get tidyPages;

  /// No description provided for @tidyPagesHelp.
  ///
  /// In tr, this message translates to:
  /// **'Yeni taranan sayfada yazının dışı kesilir, sayfa düzleştirilir ve kâğıt rengi kenarlıkla aynı boyuta getirilir'**
  String get tidyPagesHelp;

  /// No description provided for @tidyExisting.
  ///
  /// In tr, this message translates to:
  /// **'Var olan sayfaları düzenle'**
  String get tidyExisting;

  /// No description provided for @tidyExistingHelp.
  ///
  /// In tr, this message translates to:
  /// **'Daha önce taranmış sayfaları kırpar ve düzleştirir; metin değişmez'**
  String get tidyExistingHelp;

  /// No description provided for @tidyExistingIntro.
  ///
  /// In tr, this message translates to:
  /// **'Kitabı seç. Metin, vurgular ve kartlar değişmez; ilk fotoğraflar saklanır ve geri alınabilir. Uygulama açık kalmalı; yarıda kalırsa yeniden başlatınca kaldığı yerden sürer.'**
  String get tidyExistingIntro;

  /// No description provided for @tidyAllBooks.
  ///
  /// In tr, this message translates to:
  /// **'Bütün kitaplar'**
  String get tidyAllBooks;

  /// No description provided for @tidyBookStatus.
  ///
  /// In tr, this message translates to:
  /// **'{done} / {total} sayfa düzenli'**
  String tidyBookStatus(int done, int total);

  /// No description provided for @tidyExistingDone.
  ///
  /// In tr, this message translates to:
  /// **'{count} sayfa düzenlendi'**
  String tidyExistingDone(int count);

  /// No description provided for @tidyExistingLeft.
  ///
  /// In tr, this message translates to:
  /// **'{count} sayfa uygun değil (az yazı ya da resim); olduğu gibi duruyor'**
  String tidyExistingLeft(int count);

  /// No description provided for @tidyExistingFailed.
  ///
  /// In tr, this message translates to:
  /// **'{count} sayfada hata çıktı; yeniden denenebilir'**
  String tidyExistingFailed(int count);

  /// No description provided for @tidyStop.
  ///
  /// In tr, this message translates to:
  /// **'Durdur'**
  String get tidyStop;

  /// No description provided for @undoTidy.
  ///
  /// In tr, this message translates to:
  /// **'Düzenlemeyi geri al'**
  String get undoTidy;

  /// No description provided for @undoTidyHelp.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf çekildiği hâline döner; metin değişmez'**
  String get undoTidyHelp;

  /// No description provided for @undoTidyDone.
  ///
  /// In tr, this message translates to:
  /// **'{count} sayfa çekildiği hâline döndü'**
  String undoTidyDone(int count);

  /// No description provided for @undoTidyLeft.
  ///
  /// In tr, this message translates to:
  /// **'{count} sayfanın orijinal fotoğrafı yok; düzenli hâli duruyor'**
  String undoTidyLeft(int count);

  /// No description provided for @undoTidyFailed.
  ///
  /// In tr, this message translates to:
  /// **'Geri alınamadı: orijinal fotoğraf yok'**
  String get undoTidyFailed;

  /// No description provided for @tidyPage.
  ///
  /// In tr, this message translates to:
  /// **'Kırp ve düzleştir'**
  String get tidyPage;

  /// No description provided for @tidyPageHelp.
  ///
  /// In tr, this message translates to:
  /// **'Yazının dışını keser; metin değişmez, geri alınabilir'**
  String get tidyPageHelp;

  /// No description provided for @tidyPageFailed.
  ///
  /// In tr, this message translates to:
  /// **'Bu sayfa düzenlenemedi (az yazı, resim ya da hata); olduğu gibi duruyor'**
  String get tidyPageFailed;

  /// No description provided for @pageReadBadge.
  ///
  /// In tr, this message translates to:
  /// **'Okundu'**
  String get pageReadBadge;

  /// No description provided for @markPageUnread.
  ///
  /// In tr, this message translates to:
  /// **'Okunmadı olarak işaretle'**
  String get markPageUnread;

  /// No description provided for @markPageUnreadHelp.
  ///
  /// In tr, this message translates to:
  /// **'Sayfa yeniden okununca sayılır'**
  String get markPageUnreadHelp;

  /// No description provided for @shareBook.
  ///
  /// In tr, this message translates to:
  /// **'Kitabı paylaş'**
  String get shareBook;

  /// No description provided for @shareBookPreparing.
  ///
  /// In tr, this message translates to:
  /// **'Kitap dosyası hazırlanıyor…'**
  String get shareBookPreparing;

  /// No description provided for @shareBookFailed.
  ///
  /// In tr, this message translates to:
  /// **'Kitap dosyası hazırlanamadı.'**
  String get shareBookFailed;

  /// No description provided for @importBook.
  ///
  /// In tr, this message translates to:
  /// **'Kitap içe aktar'**
  String get importBook;

  /// No description provided for @importBookHelp.
  ///
  /// In tr, this message translates to:
  /// **'Biri “Kitabı paylaş” ile kitap gönderdiyse o dosyayı seç'**
  String get importBookHelp;

  /// No description provided for @importBookWorking.
  ///
  /// In tr, this message translates to:
  /// **'Kitap ekleniyor…'**
  String get importBookWorking;

  /// No description provided for @importBookInvalid.
  ///
  /// In tr, this message translates to:
  /// **'Bu dosya paylaşılmış bir LingoWorm kitabı değil.'**
  String get importBookInvalid;

  /// No description provided for @importBookFailed.
  ///
  /// In tr, this message translates to:
  /// **'Kitap eklenemedi.'**
  String get importBookFailed;

  /// No description provided for @importBookDone.
  ///
  /// In tr, this message translates to:
  /// **'“{title}” kitaplığa eklendi'**
  String importBookDone(String title);

  /// No description provided for @importBookOpen.
  ///
  /// In tr, this message translates to:
  /// **'Aç'**
  String get importBookOpen;

  /// No description provided for @scanMarks.
  ///
  /// In tr, this message translates to:
  /// **'Çizilmiş yerleri vurgula'**
  String get scanMarks;

  /// No description provided for @scanMarksHelp.
  ///
  /// In tr, this message translates to:
  /// **'Sayfa fotoğraflarında fosforlu kalemle boyanmış ya da altı çizilmiş yerler aranıyor; bulunanlar vurgu olur.'**
  String get scanMarksHelp;

  /// No description provided for @scanMarksNone.
  ///
  /// In tr, this message translates to:
  /// **'Çizilmiş yer bulunamadı'**
  String get scanMarksNone;

  /// No description provided for @scanMarksProgress.
  ///
  /// In tr, this message translates to:
  /// **'{done} / {total} sayfa'**
  String scanMarksProgress(int done, int total);

  /// No description provided for @scanMarksDone.
  ///
  /// In tr, this message translates to:
  /// **'{count} vurgu eklendi'**
  String scanMarksDone(int count);

  /// No description provided for @viewRoom.
  ///
  /// In tr, this message translates to:
  /// **'Oda'**
  String get viewRoom;

  /// No description provided for @roomMarket.
  ///
  /// In tr, this message translates to:
  /// **'Dekorasyon marketi'**
  String get roomMarket;

  /// No description provided for @roomCoins.
  ///
  /// In tr, this message translates to:
  /// **'{count} jeton'**
  String roomCoins(int count);

  /// No description provided for @roomCoinsHelp.
  ///
  /// In tr, this message translates to:
  /// **'Okuduğun her dakika 1, öğrendiğin her kelime 5, bitirdiğin her kitap 100, en uzun serinin her günü 10 jeton getirir.'**
  String get roomCoinsHelp;

  /// No description provided for @roomBuy.
  ///
  /// In tr, this message translates to:
  /// **'{price} jeton'**
  String roomBuy(int price);

  /// No description provided for @roomPlace.
  ///
  /// In tr, this message translates to:
  /// **'Yerleştir'**
  String get roomPlace;

  /// No description provided for @roomStore.
  ///
  /// In tr, this message translates to:
  /// **'Kaldır'**
  String get roomStore;

  /// No description provided for @roomTime.
  ///
  /// In tr, this message translates to:
  /// **'Günün saati'**
  String get roomTime;

  /// No description provided for @roomTimeNow.
  ///
  /// In tr, this message translates to:
  /// **'Şu an'**
  String get roomTimeNow;

  /// No description provided for @roomTimePlay.
  ///
  /// In tr, this message translates to:
  /// **'Bir günü oynat'**
  String get roomTimePlay;

  /// No description provided for @roomTimeHint.
  ///
  /// In tr, this message translates to:
  /// **'Güneş, saate ve mevsime göre pencereden girer. Saati kaydırıp günün her anını görebilirsin.'**
  String get roomTimeHint;

  /// No description provided for @roomLamps.
  ///
  /// In tr, this message translates to:
  /// **'Lambalar'**
  String get roomLamps;

  /// No description provided for @roomLampsAuto.
  ///
  /// In tr, this message translates to:
  /// **'Otomatik'**
  String get roomLampsAuto;

  /// No description provided for @roomLampsOn.
  ///
  /// In tr, this message translates to:
  /// **'Açık'**
  String get roomLampsOn;

  /// No description provided for @roomLampsOff.
  ///
  /// In tr, this message translates to:
  /// **'Kapalı'**
  String get roomLampsOff;

  /// No description provided for @roomBackToRoom.
  ///
  /// In tr, this message translates to:
  /// **'Odaya dön'**
  String get roomBackToRoom;

  /// No description provided for @roomOverflow.
  ///
  /// In tr, this message translates to:
  /// **'{count} kitap kitaplığa sığmadı'**
  String roomOverflow(int count);

  /// No description provided for @decorDesk.
  ///
  /// In tr, this message translates to:
  /// **'Çalışma masası'**
  String get decorDesk;

  /// No description provided for @decorDeskLamp.
  ///
  /// In tr, this message translates to:
  /// **'Masa lambası'**
  String get decorDeskLamp;

  /// No description provided for @decorArmchair.
  ///
  /// In tr, this message translates to:
  /// **'Okuma koltuğu'**
  String get decorArmchair;

  /// No description provided for @decorFloorLamp.
  ///
  /// In tr, this message translates to:
  /// **'Lambader'**
  String get decorFloorLamp;

  /// No description provided for @decorMonstera.
  ///
  /// In tr, this message translates to:
  /// **'Deve tabanı'**
  String get decorMonstera;

  /// No description provided for @decorFicus.
  ///
  /// In tr, this message translates to:
  /// **'Kauçuk ağacı'**
  String get decorFicus;

  /// No description provided for @decorRugWarm.
  ///
  /// In tr, this message translates to:
  /// **'Kiremit halı'**
  String get decorRugWarm;

  /// No description provided for @decorRugBlue.
  ///
  /// In tr, this message translates to:
  /// **'Lacivert halı'**
  String get decorRugBlue;

  /// No description provided for @decorCurtains.
  ///
  /// In tr, this message translates to:
  /// **'Keten perde'**
  String get decorCurtains;

  /// No description provided for @decorBlinds.
  ///
  /// In tr, this message translates to:
  /// **'Jaluzi'**
  String get decorBlinds;

  /// No description provided for @decorPoster.
  ///
  /// In tr, this message translates to:
  /// **'Dağ posteri'**
  String get decorPoster;

  /// No description provided for @decorWallClock.
  ///
  /// In tr, this message translates to:
  /// **'Duvar saati'**
  String get decorWallClock;

  /// No description provided for @decorTrailingPlant.
  ///
  /// In tr, this message translates to:
  /// **'Sarmaşık saksı'**
  String get decorTrailingPlant;

  /// No description provided for @decorGlobe.
  ///
  /// In tr, this message translates to:
  /// **'Dünya küresi'**
  String get decorGlobe;

  /// No description provided for @decorSmallPlant.
  ///
  /// In tr, this message translates to:
  /// **'Küçük saksı'**
  String get decorSmallPlant;

  /// No description provided for @decorShell.
  ///
  /// In tr, this message translates to:
  /// **'Deniz kabuğu'**
  String get decorShell;

  /// No description provided for @decorTableClock.
  ///
  /// In tr, this message translates to:
  /// **'Masa saati'**
  String get decorTableClock;

  /// No description provided for @decorShelfLights.
  ///
  /// In tr, this message translates to:
  /// **'Raf ışıkları'**
  String get decorShelfLights;

  /// No description provided for @decorFairyLights.
  ///
  /// In tr, this message translates to:
  /// **'Peri ışıkları'**
  String get decorFairyLights;

  /// No description provided for @roomMove.
  ///
  /// In tr, this message translates to:
  /// **'Yerini değiştir'**
  String get roomMove;

  /// No description provided for @roomPick.
  ///
  /// In tr, this message translates to:
  /// **'{item}: yerini seç'**
  String roomPick(String item);

  /// No description provided for @roomBrightness.
  ///
  /// In tr, this message translates to:
  /// **'Oda ışığı'**
  String get roomBrightness;

  /// No description provided for @roomWhereDesk.
  ///
  /// In tr, this message translates to:
  /// **'Sol duvarın dibine'**
  String get roomWhereDesk;

  /// No description provided for @roomWhereFloor.
  ///
  /// In tr, this message translates to:
  /// **'Yere: köşe, pencere yanı, ön taraf'**
  String get roomWhereFloor;

  /// No description provided for @roomWhereSeat.
  ///
  /// In tr, this message translates to:
  /// **'Yere: halının iki yanı'**
  String get roomWhereSeat;

  /// No description provided for @roomWhereRug.
  ///
  /// In tr, this message translates to:
  /// **'Odanın ortasına'**
  String get roomWhereRug;

  /// No description provided for @roomWhereWindow.
  ///
  /// In tr, this message translates to:
  /// **'Pencereye'**
  String get roomWhereWindow;

  /// No description provided for @roomWhereWall.
  ///
  /// In tr, this message translates to:
  /// **'Duvara'**
  String get roomWhereWall;

  /// No description provided for @roomWhereSmall.
  ///
  /// In tr, this message translates to:
  /// **'Kitaplığın üstü ya da gözleri, masa, pencere önü'**
  String get roomWhereSmall;

  /// No description provided for @roomWhereShelfLights.
  ///
  /// In tr, this message translates to:
  /// **'Kitaplığın gözlerine'**
  String get roomWhereShelfLights;

  /// No description provided for @roomWhereFairy.
  ///
  /// In tr, this message translates to:
  /// **'Arka duvarın üstüne'**
  String get roomWhereFairy;

  /// No description provided for @roomMarketCases.
  ///
  /// In tr, this message translates to:
  /// **'Kitaplık'**
  String get roomMarketCases;

  /// No description provided for @roomMarketRoom.
  ///
  /// In tr, this message translates to:
  /// **'Oda'**
  String get roomMarketRoom;

  /// No description provided for @roomSecModels.
  ///
  /// In tr, this message translates to:
  /// **'Kitaplık modelleri'**
  String get roomSecModels;

  /// No description provided for @roomSecFinishes.
  ///
  /// In tr, this message translates to:
  /// **'Renkler'**
  String get roomSecFinishes;

  /// No description provided for @roomSecCaseDecor.
  ///
  /// In tr, this message translates to:
  /// **'Kitaplık süsleri ve ışığı'**
  String get roomSecCaseDecor;

  /// No description provided for @roomSecFurniture.
  ///
  /// In tr, this message translates to:
  /// **'Mobilya'**
  String get roomSecFurniture;

  /// No description provided for @roomSecLighting.
  ///
  /// In tr, this message translates to:
  /// **'Aydınlatma'**
  String get roomSecLighting;

  /// No description provided for @roomSecPlants.
  ///
  /// In tr, this message translates to:
  /// **'Bitkiler'**
  String get roomSecPlants;

  /// No description provided for @roomSecWindow.
  ///
  /// In tr, this message translates to:
  /// **'Pencere'**
  String get roomSecWindow;

  /// No description provided for @decorChandCrystal.
  ///
  /// In tr, this message translates to:
  /// **'Kristal avize'**
  String get decorChandCrystal;

  /// No description provided for @decorChandGlobes.
  ///
  /// In tr, this message translates to:
  /// **'Küre avize'**
  String get decorChandGlobes;

  /// No description provided for @decorChandSputnik.
  ///
  /// In tr, this message translates to:
  /// **'Sputnik avize'**
  String get decorChandSputnik;

  /// No description provided for @decorChandLantern.
  ///
  /// In tr, this message translates to:
  /// **'Fener avize'**
  String get decorChandLantern;

  /// No description provided for @decorChandRing.
  ///
  /// In tr, this message translates to:
  /// **'Ahşap halka avize'**
  String get decorChandRing;

  /// No description provided for @decorChandRattan.
  ///
  /// In tr, this message translates to:
  /// **'Hasır avize'**
  String get decorChandRattan;

  /// No description provided for @decorChandLinear.
  ///
  /// In tr, this message translates to:
  /// **'Çubuk avize'**
  String get decorChandLinear;

  /// No description provided for @decorChandCluster.
  ///
  /// In tr, this message translates to:
  /// **'Sarkıt avize'**
  String get decorChandCluster;

  /// No description provided for @decorChandDrum.
  ///
  /// In tr, this message translates to:
  /// **'Kumaş abajurlu avize'**
  String get decorChandDrum;

  /// No description provided for @decorChandCage.
  ///
  /// In tr, this message translates to:
  /// **'Kafes avize'**
  String get decorChandCage;

  /// No description provided for @floorOak.
  ///
  /// In tr, this message translates to:
  /// **'Açık meşe parke'**
  String get floorOak;

  /// No description provided for @floorWalnut.
  ///
  /// In tr, this message translates to:
  /// **'Ceviz parke'**
  String get floorWalnut;

  /// No description provided for @floorHerringbone.
  ///
  /// In tr, this message translates to:
  /// **'Balık sırtı parke'**
  String get floorHerringbone;

  /// No description provided for @floorGreyTile.
  ///
  /// In tr, this message translates to:
  /// **'Gri fayans'**
  String get floorGreyTile;

  /// No description provided for @floorMarble.
  ///
  /// In tr, this message translates to:
  /// **'Beyaz mermer'**
  String get floorMarble;

  /// No description provided for @floorChecker.
  ///
  /// In tr, this message translates to:
  /// **'Dama fayans'**
  String get floorChecker;

  /// No description provided for @floorTerracotta.
  ///
  /// In tr, this message translates to:
  /// **'Kiremit fayans'**
  String get floorTerracotta;

  /// No description provided for @roomWhereCeiling.
  ///
  /// In tr, this message translates to:
  /// **'Tavana'**
  String get roomWhereCeiling;

  /// No description provided for @roomSecFloors.
  ///
  /// In tr, this message translates to:
  /// **'Zemin'**
  String get roomSecFloors;

  /// No description provided for @roomSecWall.
  ///
  /// In tr, this message translates to:
  /// **'Duvar'**
  String get roomSecWall;

  /// No description provided for @roomUse.
  ///
  /// In tr, this message translates to:
  /// **'Kullan'**
  String get roomUse;

  /// No description provided for @roomInUse.
  ///
  /// In tr, this message translates to:
  /// **'Kullanımda'**
  String get roomInUse;

  /// No description provided for @caseClassic.
  ///
  /// In tr, this message translates to:
  /// **'Klasik kitaplık'**
  String get caseClassic;

  /// No description provided for @caseThin.
  ///
  /// In tr, this message translates to:
  /// **'İnce kitaplık'**
  String get caseThin;

  /// No description provided for @caseShort.
  ///
  /// In tr, this message translates to:
  /// **'Kısa kitaplık'**
  String get caseShort;

  /// No description provided for @caseWall.
  ///
  /// In tr, this message translates to:
  /// **'Duvar rafı'**
  String get caseWall;

  /// No description provided for @caseTall.
  ///
  /// In tr, this message translates to:
  /// **'Uzun kitaplık'**
  String get caseTall;

  /// No description provided for @caseWide.
  ///
  /// In tr, this message translates to:
  /// **'Geniş kitaplık'**
  String get caseWide;

  /// No description provided for @caseGlass.
  ///
  /// In tr, this message translates to:
  /// **'Cam raflı kitaplık'**
  String get caseGlass;

  /// No description provided for @caseClassicHint.
  ///
  /// In tr, this message translates to:
  /// **'Standart boy ve en'**
  String get caseClassicHint;

  /// No description provided for @caseThinHint.
  ///
  /// In tr, this message translates to:
  /// **'Dar, köşeye sığar'**
  String get caseThinHint;

  /// No description provided for @caseShortHint.
  ///
  /// In tr, this message translates to:
  /// **'Alçak, üstü süs yeri'**
  String get caseShortHint;

  /// No description provided for @caseWallHint.
  ///
  /// In tr, this message translates to:
  /// **'Duvara asılı yüzen raflar'**
  String get caseWallHint;

  /// No description provided for @caseTallHint.
  ///
  /// In tr, this message translates to:
  /// **'Tavana yakın, çok raf'**
  String get caseTallHint;

  /// No description provided for @caseWideHint.
  ///
  /// In tr, this message translates to:
  /// **'1,5 m geniş, çok kitap'**
  String get caseWideHint;

  /// No description provided for @caseGlassHint.
  ///
  /// In tr, this message translates to:
  /// **'Cam raflar, ince çerçeve'**
  String get caseGlassHint;

  /// No description provided for @finishOak.
  ///
  /// In tr, this message translates to:
  /// **'Açık meşe'**
  String get finishOak;

  /// No description provided for @finishWalnut.
  ///
  /// In tr, this message translates to:
  /// **'Ceviz'**
  String get finishWalnut;

  /// No description provided for @finishWhite.
  ///
  /// In tr, this message translates to:
  /// **'Beyaz'**
  String get finishWhite;

  /// No description provided for @finishBlack.
  ///
  /// In tr, this message translates to:
  /// **'Siyah'**
  String get finishBlack;

  /// No description provided for @finishSage.
  ///
  /// In tr, this message translates to:
  /// **'Adaçayı'**
  String get finishSage;

  /// No description provided for @finishNavy.
  ///
  /// In tr, this message translates to:
  /// **'Lacivert'**
  String get finishNavy;

  /// No description provided for @finishRose.
  ///
  /// In tr, this message translates to:
  /// **'Pudra pembesi'**
  String get finishRose;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
