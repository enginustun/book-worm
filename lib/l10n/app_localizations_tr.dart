// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appTitle => 'LingoWorm';

  @override
  String cameraError(String details) {
    return 'Kamera açılamadı: $details';
  }

  @override
  String captureFailed(String details) {
    return 'Çekim başarısız: $details';
  }

  @override
  String ocrStats(int last, int avg) {
    return 'OCR: $last ms (ort. $avg ms)';
  }

  @override
  String analysisRate(String fps) {
    return 'Analiz: $fps kare/sn';
  }

  @override
  String framesAnalyzed(int count) {
    return 'Kare: $count';
  }

  @override
  String lastCapture(int ms) {
    return 'Son çekim: $ms ms';
  }

  @override
  String get pointCameraHint => 'Sayfayı beyaz çerçevenin içine al…';

  @override
  String get pause => 'Dondur';

  @override
  String get resume => 'Devam';

  @override
  String get takePhoto => 'Fotoğraf çek';

  @override
  String get copyText => 'Metni kopyala';

  @override
  String get noTextFound => '(Metin bulunamadı)';

  @override
  String pageDetection(String state, int ms) {
    return 'Sayfa: $state ($ms ms)';
  }

  @override
  String get pageFound => 'bulundu';

  @override
  String get pageNotFound => 'Sayfa bulunamadı.';

  @override
  String frameSize(String size) {
    return 'Kare boyutu: $size';
  }

  @override
  String get pageTab => 'Sayfa';

  @override
  String pageCorrected(int ms) {
    return 'Sayfa bulundu ve düzleştirildi ($ms ms).';
  }

  @override
  String get pageNotCorrected =>
      'Sayfa kenarları bulunamadı, orijinal fotoğraf okundu.';

  @override
  String get navLibrary => 'Kitaplık';

  @override
  String get navCards => 'Kartlar';

  @override
  String get navSettings => 'Ayarlar';

  @override
  String get addBook => 'Kitap ekle';

  @override
  String get addBookConfirm => 'Kitabı ekle';

  @override
  String get libraryEmptyTitle => 'Kitaplığın boş';

  @override
  String get libraryEmptyMessage =>
      'İlk kitabını eklemek için + düğmesine dokun.';

  @override
  String get cardsEmptyTitle => 'Henüz kartın yok';

  @override
  String get cardsEmptyMessage =>
      'Okurken bir kelimeye dokunup anlamını kaydettiğinde burada çalışabileceksin.';

  @override
  String get scanStatusNone => 'Henüz taranmadı';

  @override
  String get scanStatusScanning => 'Taranıyor';

  @override
  String get scanStatusDone => 'Tarama tamamlandı';

  @override
  String get neverRead => 'Henüz okunmadı';

  @override
  String get justNow => 'Az önce';

  @override
  String minutesAgo(int count) {
    return '$count dk önce';
  }

  @override
  String hoursAgo(int count) {
    return '$count saat önce';
  }

  @override
  String daysAgo(int count) {
    return '$count gün önce';
  }

  @override
  String get editBook => 'Düzenle';

  @override
  String get deleteBook => 'Kitabı sil';

  @override
  String get scanPages => 'Sayfa tara';

  @override
  String get deleteBookTitle => 'Kitap silinsin mi?';

  @override
  String deleteBookMessage(String title) {
    return '\"$title\" ve kapak fotoğrafları silinecek. Bu işlem geri alınamaz.';
  }

  @override
  String get cancel => 'Vazgeç';

  @override
  String get delete => 'Sil';

  @override
  String get save => 'Kaydet';

  @override
  String get bookTitle => 'Başlık';

  @override
  String get bookAuthor => 'Yazar';

  @override
  String get bookLanguage => 'Kitap dili';

  @override
  String get titleRequired => 'Başlık gerekli';

  @override
  String get totalPagesOptional => 'Toplam sayfa (isteğe bağlı)';

  @override
  String get totalPagesHelp =>
      'Kitabın basılı sayfa sayısı; tarama ilerlemesini göstermek için.';

  @override
  String totalPagesValue(int count) {
    return '$count sayfa';
  }

  @override
  String get stepFrontCover => 'Ön kapak';

  @override
  String get stepBackCover => 'Arka kapak';

  @override
  String get stepInfo => 'Kitap bilgileri';

  @override
  String get skip => 'Atla';

  @override
  String get continueLabel => 'Devam';

  @override
  String get pointAtFrontCover => 'Kameranı kitabın ön kapağına tut.';

  @override
  String get pointAtBackCover =>
      'Arka kapağı çekmek istersen kameraya tut, istemezsen Atla.';

  @override
  String get pointAtPage => 'Kamerayı sayfaya tut.';

  @override
  String get holdStill => 'Sabit tut, otomatik çekiliyor…';

  @override
  String get pageDetected => 'Kenarlar bulundu.';

  @override
  String get readingCover => 'Kapaktaki yazılar okunuyor…';

  @override
  String get suggestionHint =>
      'Başlık ve yazar kapaktan önerildi, gerekirse düzelt.';

  @override
  String get bookNotFound => 'Kitap bulunamadı.';

  @override
  String get addBackCover => 'Arka kapak ekle';

  @override
  String get retakeBackCover => 'Arka kapağı yeniden çek';

  @override
  String get tabPages => 'Sayfalar';

  @override
  String get tabContents => 'İçindekiler';

  @override
  String get tabHighlights => 'Vurgular';

  @override
  String get pagesEmptyTitle => 'Henüz sayfa yok';

  @override
  String get pagesEmptyMessage =>
      'Kameranı sayfalara tutarak kitabı taramaya başla.';

  @override
  String get contentsEmptyTitle => 'İçindekiler yok';

  @override
  String get contentsEmptyMessage =>
      'Henüz bölüm bulunamadı. Bölümler, işaretlediğin içindekiler sayfasından ya da taranan bölüm açılış sayfalarından çıkarılır. İçindekiler sayfasını Sayfalar sekmesinde uzun basarak işaretleyebilirsin.';

  @override
  String get highlightsEmptyTitle => 'Vurgu yok';

  @override
  String get highlightsEmptyMessage =>
      'Okurken vurguladığın yerler burada toplanacak. Bir kelimeye uzun basıp Vurgula\'ya dokunarak vurgulayabilirsin.';

  @override
  String get startReading => 'Okumaya başla';

  @override
  String get continueReading => 'Devam et';

  @override
  String get languageSection => 'Dil';

  @override
  String get uiLanguage => 'Arayüz dili';

  @override
  String get systemLanguage => 'Telefonun dili';

  @override
  String get defaultBookLanguage => 'Varsayılan kitap dili';

  @override
  String get targetLanguage => 'Hedef dil';

  @override
  String get targetLanguageHelp => 'anlam ve çeviriler';

  @override
  String get licenses => 'Lisanslar';

  @override
  String get swapTitleAuthor => 'Başlık ↔ yazar';

  @override
  String get undoLastPageTitle => 'Son çekilen sayfa silinsin mi?';

  @override
  String get undo => 'Geri al';

  @override
  String get done => 'Tamamlandı';

  @override
  String get ok => 'Tamam';

  @override
  String scanCounter(int session, int total) {
    return 'Bu oturumda $session · toplam $total';
  }

  @override
  String scanSummaryTitle(int count) {
    return '$count sayfa eklendi';
  }

  @override
  String scanSummaryPending(int count) {
    return '$count sayfanın metni hâlâ okunuyor, arka planda bitecek.';
  }

  @override
  String scanSummaryFailed(int count) {
    return '$count sayfa okunamadı; Sayfalar sekmesinde işaretli.';
  }

  @override
  String get scanSummaryAllRead => 'Bütün sayfaların metni okundu.';

  @override
  String get ocrPending => 'Metin okunuyor…';

  @override
  String get ocrFailed => 'Bu sayfanın metni okunamadı.';

  @override
  String get deletePageTitle => 'Sayfa silinsin mi?';

  @override
  String pageNumber(int number) {
    return 'Sayfa $number';
  }

  @override
  String pageOrder(int index) {
    return '$index. sayfa (numarasız)';
  }

  @override
  String get editPageNumber => 'Sayfa numarasını düzenle';

  @override
  String get rereadPage => 'Yeniden oku';

  @override
  String get imageTab => 'Görüntü';

  @override
  String get textTab => 'Metin';

  @override
  String get saveText => 'Metni kaydet';

  @override
  String scannedCount(int count) {
    return '$count sayfa tarandı';
  }

  @override
  String scannedOfTotal(int count, int total) {
    return '$count / $total tarandı';
  }

  @override
  String get spreadHint =>
      'Açık kitabı iki sayfa birden kılavuza sığdır, ortadaki çizgi cilde gelsin.';

  @override
  String get singlePage => 'Tek sayfa';

  @override
  String get twoPages => 'Çift sayfa';

  @override
  String get editPageNumberHelp =>
      'Numarası okunamayan sonraki sayfalar bu numaradan devam eder. Boş bırakırsan numara sayfadan okunur.';

  @override
  String get markFirstPage => 'Kitabın ilk sayfası yap';

  @override
  String get markFirstPageHelp =>
      'Bu sayfa 1 olur, sonrakiler sırayla numaralanır';

  @override
  String get markToc => 'İçindekiler sayfası';

  @override
  String get markTocHelp => 'Bölümler İçindekiler sekmesinde listelenir';

  @override
  String get tocBadge => 'İçindekiler';

  @override
  String get pagesHint =>
      'İpucu: sayfaya uzun basarak yeniden çekebilir, işaretleyebilir, taşıyabilir ya da silebilirsin.';

  @override
  String get notScanned => 'Taranmadı';

  @override
  String get read => 'Oku';

  @override
  String get readerModePaged => 'Sayfa sayfa';

  @override
  String get readerModeScroll => 'Kaydırmalı';

  @override
  String get appearance => 'Görünüm';

  @override
  String get fontSize => 'Yazı boyutu';

  @override
  String get lineSpacing => 'Satır aralığı';

  @override
  String get font => 'Yazı tipi';

  @override
  String get fontSystem => 'Sistem';

  @override
  String get themeLight => 'Açık';

  @override
  String get themeSepia => 'Sepya';

  @override
  String get themeDark => 'Koyu';

  @override
  String get bookmarks => 'Yer imleri';

  @override
  String get bookmarkAdded => 'Yer imi eklendi';

  @override
  String get bookmarkRemoved => 'Yer imi kaldırıldı';

  @override
  String get addNote => 'Not ekle';

  @override
  String get editNote => 'Notu düzenle';

  @override
  String get bookmarkNote => 'Not';

  @override
  String get bookmarksEmpty =>
      'Henüz yer imi yok. Okurken üstteki işaret simgesiyle ekleyebilirsin.';

  @override
  String get pageBeingRead => 'Bu sayfanın metni hâlâ okunuyor…';

  @override
  String get pageReadFailed =>
      'Bu sayfanın metni okunamadı. Sayfalar sekmesinden yeniden okutabilirsin.';

  @override
  String get noReadablePages => 'Okunacak sayfa yok. Önce sayfa tara.';

  @override
  String pagePosition(int current, int total) {
    return '$current / $total';
  }

  @override
  String get previousPage => 'Önceki sayfa';

  @override
  String get nextPage => 'Sonraki sayfa';

  @override
  String get bookDetails => 'Kitap detayı';

  @override
  String get backToPrevious => 'Önceki konuma dön';

  @override
  String get retakePage => 'Yeniden çek';

  @override
  String get retakePageHelp => 'Fotoğraf değişir, metin yeniden okunur';

  @override
  String get turnPageHint =>
      'Çekildi. Sonraki sayfaya geç, sayfa sabit kalınca kendiliğinden çekilir.';

  @override
  String get editText => 'Metni düzelt';

  @override
  String get autoCapture => 'Otomatik';

  @override
  String get copied => 'Kopyalandı';

  @override
  String get removeHighlight => 'Vurguyu kaldır';

  @override
  String get highlightOptions => 'Seçenekler';

  @override
  String get copy => 'Kopyala';

  @override
  String get pronounce => 'Telaffuz';

  @override
  String formOf(String word, String lemma) {
    return '$word → $lemma';
  }

  @override
  String get examples => 'Örnek cümleler';

  @override
  String get dictionaryPairMissing =>
      'Bu dil çifti için gömülü sözlük henüz yok.';

  @override
  String get wordNotFound => 'Bu kelime sözlükte bulunamadı.';

  @override
  String get openSystemDictionary => 'iOS sözlüğünde ara';

  @override
  String get inYourCards => 'Kartlarında var';

  @override
  String get posNoun => 'isim';

  @override
  String get posVerb => 'fiil';

  @override
  String get posAdj => 'sıfat';

  @override
  String get posAdv => 'zarf';

  @override
  String get posPron => 'zamir';

  @override
  String get posPrep => 'edat';

  @override
  String get posConj => 'bağlaç';

  @override
  String get posIntj => 'ünlem';

  @override
  String get posDet => 'belirteç';

  @override
  String get posNum => 'sayı';

  @override
  String get posName => 'özel ad';

  @override
  String get posPhrase => 'deyim';

  @override
  String get lookUp => 'Sözlük';

  @override
  String lookUpWord(String word) {
    return '“$word” sözlükte';
  }

  @override
  String get savedMeaning => 'Kaydettiğin anlam';

  @override
  String get pickMeaningHint =>
      'Kartta görmek istediğin anlamlara ve bir örneğe dokunarak seç. Kendi eklediklerin kartta en üstte durur.';

  @override
  String get removeSaved => 'Kaydı kaldır';

  @override
  String get saveWord => 'Kartlara ekle';

  @override
  String get updateSaved => 'Kaydı güncelle';

  @override
  String get tabWords => 'Kelimeler';

  @override
  String get statusNew => 'Yeni';

  @override
  String get statusLearning => 'Öğreniyor';

  @override
  String get statusKnown => 'Öğrendim';

  @override
  String get statusAll => 'Tümü';

  @override
  String get searchWords => 'Kelime ya da anlam ara';

  @override
  String get allBooks => 'Tüm kitaplar';

  @override
  String nextReview(String date) {
    return 'sonraki tekrar $date';
  }

  @override
  String get goToPage => 'Sayfaya git';

  @override
  String get study => 'Çalış';

  @override
  String get againSoon => 'az sonra';

  @override
  String inDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gün',
      one: '1 gün',
    );
    return '$_temp0';
  }

  @override
  String cardsLeft(int count) {
    return '$count kart kaldı';
  }

  @override
  String get showAnswer => 'Cevabı göster';

  @override
  String get gradeAgain => 'Bilemedim';

  @override
  String get gradeHard => 'Zorlandım';

  @override
  String get gradeGood => 'Bildim';

  @override
  String get nothingDue => 'Bugünlük tekrar yok';

  @override
  String get studyDone => 'Bugünlük bitti!';

  @override
  String dueToday(int count) {
    return 'Bugün $count kart';
  }

  @override
  String get addOwnMeaning => 'Anlamı kendin ekle';

  @override
  String get meaningLabel => 'Anlam';

  @override
  String get meaningHelper => 'Birden çok anlamı virgülle ayır.';

  @override
  String get addToDictionary => 'Sözlüğe ekle';

  @override
  String get translationNeedsDownload =>
      'Çeviri için dil paketi indirilmeli (Ayarlar › Uygulamalar › Çeviri › İndirilen Diller).';

  @override
  String get translationUnavailable => 'Bu cihazda çeviri yapılamadı.';

  @override
  String get systemDictionaryHint =>
      'iOS sözlüğünü yalnızca gösterebiliyoruz; oradaki anlamı uygulamaya aktaramıyoruz. Bulduğun anlamı \"Anlamı kendin ekle\" ile yazabilirsin.';

  @override
  String get posUser => 'senin eklediğin';

  @override
  String get cardsSection => 'Kartlar';

  @override
  String get dailyGoal => 'Günlük hedef';

  @override
  String dailyGoalValue(int count) {
    return '$count kart';
  }

  @override
  String get dailyReminder => 'Günlük hatırlatma';

  @override
  String get dailyReminderHelp => 'Tekrarı gelen kart varsa bildirim gönderir';

  @override
  String get reminderTime => 'Hatırlatma saati';

  @override
  String get reminderPermissionDenied =>
      'Bildirim izni verilmedi. iOS Ayarlar › LingoWorm › Bildirimler\'den açabilirsin.';

  @override
  String get reminderTitle => 'Kelime tekrarı';

  @override
  String reminderBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bugün $count kartın var.',
      one: 'Bugün 1 kartın var.',
    );
    return '$_temp0';
  }

  @override
  String goalProgress(int done, int goal) {
    return 'Bugünkü hedef: $done / $goal';
  }

  @override
  String get dataSection => 'Veriler';

  @override
  String get exportCards => 'Kartları dışa aktar';

  @override
  String get exportCardsHelp => 'Anki ya da tablo (CSV) olarak';

  @override
  String get exportAnki => 'Anki için';

  @override
  String get exportAnkiHelp =>
      'Anki\'de Dosya › İçe Aktar ile açılır; ön yüz kelime ve cümle, arka yüz anlam';

  @override
  String get exportCsv => 'Tablo (CSV)';

  @override
  String get exportCsvHelp => 'Excel, Numbers ya da Google Sheets';

  @override
  String get backup => 'Yedekle';

  @override
  String get backupHelp =>
      'Kitaplar, sayfa görüntüleri, vurgular ve kartlar tek dosyada';

  @override
  String get backupPreparing => 'Yedek hazırlanıyor…';

  @override
  String get backupFailed => 'Yedek oluşturulamadı.';

  @override
  String get restore => 'Yedekten geri yükle';

  @override
  String get restoreHelp => 'Daha önce aldığın bir yedeği seç';

  @override
  String get restoreWarning =>
      'Geri yükleme şu anki bütün kitapları, vurguları ve kartları yedektekilerle değiştirir. Emin değilsen önce yedek al.';

  @override
  String get restoreChooseFile => 'Dosya seç';

  @override
  String get restoreInvalid => 'Bu dosya bir LingoWorm yedeği değil.';

  @override
  String get restoreReadyTitle => 'Yedek hazır';

  @override
  String get restoreReady =>
      'Geri yüklemeyi bitirmek için uygulamayı tamamen kapatıp yeniden aç (uygulama değiştiriciden yukarı kaydır).';

  @override
  String get highlightAction => 'Vurgula';

  @override
  String get comparePageImage => 'Sayfanın görüntüsü';

  @override
  String get close => 'Kapat';

  @override
  String get imageMissing => 'Bu sayfanın görüntüsü yok.';

  @override
  String get onlineFailed => 'İnternete bağlanılamadı.';

  @override
  String get onlineNothing =>
      'İnternette çeviri bulunamadı; anlamı kendin yazabilirsin.';

  @override
  String get searchWeb => 'Web\'de bak';

  @override
  String get translation => 'Çeviri';

  @override
  String get translatedOnline => 'İnternetten çevrildi';

  @override
  String get translatedOnDevice => 'Cihazda çevrildi';

  @override
  String get translationNeedsDownloadShort =>
      'Cihazda çeviri için dil paketi indirilmeli.';

  @override
  String get downloadLanguage => 'Dil paketini indir';

  @override
  String get translateOnline => 'İnternetten çevir';

  @override
  String get searchInBook => 'Kitapta ara';

  @override
  String get noSearchResults => 'Sonuç yok';

  @override
  String searchResults(int count) {
    return '$count sonuç';
  }

  @override
  String get readingSection => 'Okuma';

  @override
  String get readingDefaultsHelp =>
      'Yazı tipi, boyut, tema ve okuma biçimi; tüm kitaplarda geçerli';

  @override
  String get scanSection => 'Tarama';

  @override
  String get autoCaptureSetting => 'Otomatik çekim';

  @override
  String get scanSteadiness => 'Çekim hassasiyeti';

  @override
  String get steadinessFast => 'Hızlı';

  @override
  String get steadinessNormal => 'Normal';

  @override
  String get steadinessCareful => 'Dikkatli (sayfa tam durunca)';

  @override
  String get spreadScanSetting => 'Çift sayfa';

  @override
  String get keepPageImages => 'Sayfa fotoğraflarını sakla';

  @override
  String get keepPageImagesHelp =>
      'Kapalıysa metin okununca fotoğraf silinir; yer açar ama sayfanın görüntüsüne bakılamaz';

  @override
  String wordCount(int count) {
    return '$count kelime';
  }

  @override
  String highlightCount(int count) {
    return '$count vurgu';
  }

  @override
  String get download => 'İndir';

  @override
  String get offlineModelTitle => 'İnternetsiz çeviri';

  @override
  String get offlineModelBody =>
      'Apple Çeviri bu cihazda kullanılamıyor. Google\'ın cihaz içi çeviri modelini indirebilirsin (dil başına yaklaşık 30 MB, bir kez internet gerekir). Sonra çeviri internetsiz çalışır.';

  @override
  String get offlineModelDownloading => 'Çeviri modeli indiriliyor…';

  @override
  String get cardMeaningTitle => 'Çeviri ve anlam';

  @override
  String get cardMeaningHelp => 'Önerilere dokununca anlamın başına eklenir.';

  @override
  String get translateOnDevice => 'Cihazda çevir';

  @override
  String get alsoAddToDictionary => 'Seçtiğin çevirileri sözlüğe de ekle';

  @override
  String get translateCard => 'Çeviri ekle';

  @override
  String get spreadScanHelp => 'Açık kitabın iki sayfası tek çekimde';

  @override
  String streakDays(int count) {
    return '$count gün seri';
  }

  @override
  String bestStreak(int count) {
    return 'En uzun seri: $count gün';
  }

  @override
  String get streakStartHint =>
      'Bugün en az bir dakika oku ya da kart çalış, seri başlasın.';

  @override
  String get thisWeek => 'Bu hafta';

  @override
  String get minutesRead => 'dk okuma';

  @override
  String get cardsStudied => 'kart';

  @override
  String get activeDays => 'etkin gün';

  @override
  String get promptReverse => 'Bu anlamdaki kelime ne?';

  @override
  String get promptCloze => 'Boşluğa gelen kelime ne?';

  @override
  String get promptListening => 'Dinle: kelime ne, anlamı ne?';

  @override
  String get listenAgain => 'Yeniden dinle';

  @override
  String get studyCardTypes => 'Kart türleri';

  @override
  String get cardTypeClassic => 'Kelimeden anlam';

  @override
  String get cardTypeReverse => 'Anlamdan kelime';

  @override
  String get cardTypeCloze => 'Cümlede boşluk doldurma';

  @override
  String get cardTypeListening => 'Dinleyip bulma';

  @override
  String get studyCardTypesHelp =>
      'Her kart tekrarda seçili türler arasında sırayla sorulur.';

  @override
  String get chapterWords => 'Bölüm kelimeleri';

  @override
  String chapterWordsHelp(int count) {
    return 'Bu bölümde geçen, yaygın olmayan ve kartlarında bulunmayan $count kelime. En sık geçenler üstte.';
  }

  @override
  String get chapterWordsEmpty =>
      'Bu bölümde kartlarına eklenecek yeni kelime bulunamadı.';

  @override
  String get selectAll => 'Tümünü seç';

  @override
  String get selectNone => 'Seçimi kaldır';

  @override
  String addSelectedToCards(int count) {
    return 'Kartlara ekle ($count)';
  }

  @override
  String wordsAddedToCards(int count) {
    return '$count kelime kartlara eklendi';
  }

  @override
  String get voice => 'Ses';

  @override
  String get voiceHelp => 'Telaffuz ve sesli okuma için';

  @override
  String get voiceAuto => 'Otomatik (yüklü en iyi ses)';

  @override
  String get voiceQualityPremium => 'Premium';

  @override
  String get voiceQualityEnhanced => 'Gelişmiş';

  @override
  String get voiceQualityDefault => 'Standart';

  @override
  String get voiceDownloadHint =>
      'Daha doğal sesler için iPhone\'da Ayarlar › Erişilebilirlik › Seslendirilen İçerik › Sesler › English bölümünden Premium ya da Gelişmiş bir ses indir (ör. Ava, Zoe, Evan). İndirdikten sonra burada görünür.';

  @override
  String get voicePreviewText => 'The quick brown fox jumps over the lazy dog.';

  @override
  String get listen => 'Dinle';

  @override
  String get readingRate => 'Okuma hızı';

  @override
  String get noVoices => 'Bu dil için ses bulunamadı.';

  @override
  String get readAloud => 'Sesli oku';

  @override
  String get stopReading => 'Okumayı durdur';

  @override
  String percentShort(int percent) {
    return '%$percent';
  }

  @override
  String get readFromHere => 'Buradan oku';

  @override
  String get pronunciationPractice => 'Telaffuz alıştırması';

  @override
  String get practicePronunciation => 'Telaffuzunu dene';

  @override
  String get speakNow => 'Oku';

  @override
  String get listeningNow => 'Dinliyorum…';

  @override
  String get tryAgain => 'Yeniden dene';

  @override
  String heardText(String text) {
    return 'Duyulan: $text';
  }

  @override
  String scoreCorrect(int percent) {
    return '%$percent doğru';
  }

  @override
  String get scoreGreat => 'Harika!';

  @override
  String get scoreGood =>
      'Kırmızı kelimelere dokunup nasıl okunduğunu dinle, sonra yeniden dene.';

  @override
  String get scoreRetry => 'Önce Dinle ile metni dinleyip yeniden dene.';

  @override
  String get micPermissionNeeded =>
      'Mikrofon ve konuşma tanıma izni gerekli. iPhone Ayarlar › LingoWorm bölümünden izin verebilirsin.';

  @override
  String get recognitionUnavailable =>
      'Bu dil için konuşma tanıma şu an kullanılamıyor.';

  @override
  String get stepSpine => 'Sırt';

  @override
  String get pointAtSpine =>
      'Kitabın sırtını çek. Kitabı düz bir zemine yatır ya da raftan çıkarıp tut; sırt kadrajda dik ya da yatay durabilir.';

  @override
  String get spineFoundHint =>
      'Sırt bulundu. Köşeler yanlışsa sürükleyerek düzelt.';

  @override
  String get spineAdjustHint =>
      'Sırt bulunamadı. Dört köşeyi sırtın köşelerine sürükle.';

  @override
  String get spineStepInfo =>
      'Sırt fotoğrafı, kitaplığın raf görünümünde kitabın raftaki görüntüsü olur. Çekmezsen sırt kapağın renginden üretilir.';

  @override
  String get takeSpinePhoto => 'Sırtı çek';

  @override
  String get addSpine => 'Sırt fotoğrafı ekle';

  @override
  String get retakeSpine => 'Sırt fotoğrafını yeniden çek';

  @override
  String get faceFront => 'Ön';

  @override
  String get faceBack => 'Arka';

  @override
  String get libraryViewMode => 'Görünüm';

  @override
  String get viewGrid => 'Izgara';

  @override
  String get viewList => 'Liste';

  @override
  String get viewShelf => 'Raf';

  @override
  String get addShelf => 'Raf ekle';

  @override
  String get removeShelf => 'Rafı kaldır';

  @override
  String get shelfRemoved => 'Raf kaldırıldı';

  @override
  String get shelfScan => 'Raftan ekle';

  @override
  String get shelfScanHint => 'Rafı karşıdan çek; sırt yazıları okunabilsin';

  @override
  String get findingSpines => 'Sırtlar aranıyor…';

  @override
  String get noSpinesFound =>
      'Sırt bulunamadı. Rafı karşıdan, yazılar okunacak kadar yakından çek.';

  @override
  String get shelfScanReviewHint =>
      'Adları kontrol et. Sırta dokunarak kenarlarını düzeltebilirsin.';

  @override
  String alreadyInLibrary(String title) {
    return 'Kitaplıkta var: $title';
  }

  @override
  String get coverLookupSearching => 'İnternette aranıyor…';

  @override
  String get coverLookupIsThis => 'Bu kitap mı?';

  @override
  String get coverLookupUseCover => 'Kapağı kullan';

  @override
  String get coverLookupApplyInfo => 'Adı ve yazarı bununla değiştir';

  @override
  String get onlineCoverLookup => 'Raf taramasında kapak ara';

  @override
  String get onlineCoverLookupHelp =>
      'Sırttan okunan ad ve yazar Open Library ve Google Books\'ta aranır; yalnız bunlar gönderilir';

  @override
  String get internetSection => 'İnternet';

  @override
  String get internetFeatures => 'İnternet özellikleri';

  @override
  String get internetFeaturesHelp =>
      'Kapalıyken web\'de bakma, internetten anlam ve çeviri bulma, raf taramasında kapak arama gizlenir. Çocuklar kullanırken kapatabilirsin.';

  @override
  String get internetPinSet => 'İnternet PIN\'i belirle';

  @override
  String get internetPinSetHelp =>
      'İnternet özelliklerini yeniden açmak için bu PIN sorulur.';

  @override
  String get internetPinEnter => 'İnternet PIN\'i';

  @override
  String get internetPinLabel => 'PIN (4-8 rakam)';

  @override
  String get internetPinRepeat => 'PIN\'i tekrar yaz';

  @override
  String get internetPinMismatch => 'PIN\'ler aynı değil';

  @override
  String get internetPinWrong => 'PIN yanlış';

  @override
  String get internetPinChange => 'İnternet PIN\'ini değiştir';

  @override
  String get otherCovers => 'Diğer kapaklar';

  @override
  String get otherCoversNone => 'Başka kapak bulunamadı';

  @override
  String get otherCoversFailed =>
      'Kapaklar alınamadı. İnternet bağlantını kontrol et.';

  @override
  String get coverDownloadFailed => 'Kapak indirilemedi';

  @override
  String get fetchCover => 'İnternetten getir';

  @override
  String get coverNotFound => 'İnternette bu kitabın kapağı bulunamadı';

  @override
  String get fetchCoverOnline => 'Kapağı internetten getir';

  @override
  String get addFrontCover => 'Ön kapak ekle';

  @override
  String get retakeFrontCover => 'Ön kapağı yeniden çek';

  @override
  String get retakeCover => 'Kapağı yeniden çek';

  @override
  String get pickFrontCover => 'Kapağı seç';

  @override
  String get pickBackCover => 'Arka kapak da bulundu: istersen seç';

  @override
  String get bookPhotos => 'Fotoğraflar';

  @override
  String get googleBooksKey => 'Google Books anahtarı';

  @override
  String googleBooksKeySaved(String end) {
    return 'Kayıtlı (••••$end)';
  }

  @override
  String get googleBooksKeyNone =>
      'Yok: Türkçe kitaplarda daha az kapak bulunur';

  @override
  String addToShelfCount(int count) {
    return 'Rafa ekle ($count)';
  }

  @override
  String booksAddedToShelf(int count) {
    return '$count kitap rafa eklendi';
  }

  @override
  String get adjustSpine => 'Sırtı düzelt';

  @override
  String get completeBook => 'Eksikleri tamamla';

  @override
  String get addBackCoverLabel => 'Arka kapağı ekle';

  @override
  String get pickFromGallery => 'Galeriden seç';

  @override
  String get shelfTheme => 'Raf teması';

  @override
  String get themeWalnut => 'Ceviz';

  @override
  String get themeOak => 'Açık meşe';

  @override
  String get themeWhite => 'Beyaz';

  @override
  String get sortShelves => 'Rafları sırala';

  @override
  String get shelfSearch => 'Rafta ara';

  @override
  String get shelfSearchHint => 'Kitap adı ya da yazar';

  @override
  String get sortByTitle => 'Ada göre';

  @override
  String get sortByAuthor => 'Yazara göre';

  @override
  String get sortByAdded => 'Eklenme sırasına göre';

  @override
  String get shelvesSorted => 'Raflar sıralandı';

  @override
  String get aboutSection => 'Hakkında';

  @override
  String get swipeHint => 'Sağa: bildim · Sola: bilemedim · Yukarı: zorlandım';

  @override
  String bestCombo(int count) {
    return 'En uzun kombo ×$count';
  }

  @override
  String learnedThisSession(int count) {
    return 'Öğrendiğin kelimeler ($count)';
  }

  @override
  String get levelA1 => 'Başlangıç';

  @override
  String get levelA2 => 'Temel';

  @override
  String get levelB1 => 'Orta';

  @override
  String get levelB2 => 'Orta üstü';

  @override
  String get levelC1 => 'İleri';

  @override
  String get levelC2 => 'Ustalık';

  @override
  String get levelOff => 'Seviyeler kapalı';

  @override
  String get wordLevels => 'Kelime seviyeleri';

  @override
  String get wordLevelsHint =>
      'Seçilen ve üstündeki seviyelerdeki kelimeler renklenir';

  @override
  String get bookLevel => 'Kitabın seviyesi';

  @override
  String get bookLevelHint => 'Kelimelerin %95\'i bu seviyede ya da altında';

  @override
  String get goalDoneToday => 'Bugünkü hedef tamam';

  @override
  String goalCardsLeft(int count) {
    return 'Hedefe $count kart kaldı';
  }

  @override
  String get goalDays => 'Hedef tutan gün';

  @override
  String get goalReached => 'Günlük hedefe ulaştın!';

  @override
  String get themeAuto => 'Rafa uy';

  @override
  String get appTheme => 'Tema';

  @override
  String get appThemeHint => 'Raf teması bütün uygulamanın renklerini belirler';

  @override
  String get badgesTitle => 'Rozetler';

  @override
  String badgesSummary(int earned, int total) {
    return 'Rozetler · $earned / $total';
  }

  @override
  String badgeEarnedOn(String date) {
    return 'Kazanıldı · $date';
  }

  @override
  String get newBadge => 'Yeni rozet!';

  @override
  String newBadges(int count) {
    return '$count yeni rozet!';
  }

  @override
  String get seeBadges => 'Rozetlere bak';

  @override
  String get badgeStreak7 => 'Bir hafta';

  @override
  String get badgeStreak7Desc => '7 gün üst üste oku ya da kart çalış';

  @override
  String get badgeStreak30 => 'Bir ay';

  @override
  String get badgeStreak30Desc => '30 gün üst üste oku ya da kart çalış';

  @override
  String get badgeLearned100 => 'Yüz kelime';

  @override
  String get badgeLearned100Desc => '100 kelimeyi öğren';

  @override
  String get badgeLearned500 => 'Beş yüz kelime';

  @override
  String get badgeLearned500Desc => '500 kelimeyi öğren';

  @override
  String get badgeGoal7 => 'Hedef avcısı';

  @override
  String get badgeGoal7Desc => 'Günlük kart hedefini 7 gün tuttur';

  @override
  String get badgeRead10h => 'Kitap kurdu';

  @override
  String get badgeRead10hDesc => 'Toplam 10 saat oku';

  @override
  String get badgeBookFinished => 'Son sayfa';

  @override
  String get badgeBookFinishedDesc => 'Bir kitabı sonuna kadar oku';

  @override
  String get badgeBookMastered => 'Kitabın kelimeleri';

  @override
  String get badgeBookMasteredDesc =>
      'Bir kitabın bütün kartlarını öğren (en az 10 kart)';

  @override
  String get badgeCombo20 => 'Yirmilik kombo';

  @override
  String get badgeCombo20Desc => 'Tek oturumda 20 kartı art arda bil';

  @override
  String get badgeShelfScan => 'Raf kaşifi';

  @override
  String get badgeShelfScanDesc => 'Raf fotoğrafından kitap ekle';

  @override
  String get quickRound => 'Hızlı tur';

  @override
  String quickRoundCount(int count) {
    return '$count kart';
  }

  @override
  String get quickRoundOver => 'Süre doldu!';

  @override
  String get quickRoundCards => 'Kart';

  @override
  String get quickRoundCombo => 'En uzun kombo';

  @override
  String get quickRoundAccuracy => 'İsabet';

  @override
  String get quickRoundAgain => 'Tekrar';

  @override
  String get addMeaning => 'Anlam ekle';

  @override
  String meaningRemoved(String meaning) {
    return '“$meaning” silindi';
  }

  @override
  String get edit => 'Düzenle';

  @override
  String get yourHint => 'İpucun';

  @override
  String get addHint => 'Kendi ipucunu yaz';

  @override
  String get hintHelper =>
      'Kelimeyi sana hatırlatacak bir not: benzetme, çağrışım, küçük bir hikâye.';

  @override
  String get showHint => 'İpucunu göster';

  @override
  String get translating => 'Çeviri aranıyor…';

  @override
  String get correctText => 'Metni düzelt';

  @override
  String get textCorrected => 'Metin düzeltildi';

  @override
  String get standMode => 'Stand modu';

  @override
  String get standHintStart => 'Kitabı çerçeveye yerleştir';

  @override
  String get standHintTurn => 'Çekildi. Sayfayı çevir';

  @override
  String get standHintMoving => 'Sayfa çevriliyor…';

  @override
  String get standHintSettling => 'Sayfanın oturması bekleniyor…';

  @override
  String get standHintHand => 'Elini sayfadan çek';

  @override
  String get standHintSteady => 'Sabit, çekiliyor…';

  @override
  String get standHintSame => 'Bu sayfa çekildi. Sayfayı çevir';

  @override
  String get standHintCapturing => 'Çekiliyor…';

  @override
  String get standIntroTitle => 'Stand modu nasıl kullanılır?';

  @override
  String get standIntroWarning =>
      'Telefon bir standa, tripoda ya da sabit bir yere tutturulmuş olmalı. Elde tutarken bu mod çalışmaz, normal taramayı kullan.';

  @override
  String get standIntroStep1 =>
      'Telefonu kitabın tam üstüne, ekranı yukarı bakacak biçimde sabitle.';

  @override
  String get standIntroStep2 =>
      'Kitabı açıp iki sayfayı (ya da tek sayfayı) görüntüye sığdır.';

  @override
  String get standIntroStep3 =>
      'Sayfayı çevir ve elini sayfadan çek. Sayfa oturunca kendiliğinden çekilir.';

  @override
  String get standIntroStep4 =>
      'Kısa sesi duyunca sonraki sayfaya geç. Bulanık çıkarsa uyarı sesiyle yeniden çekilir.';

  @override
  String get standIntroStart => 'Başla';

  @override
  String get standIntroAnimation =>
      'Gösterim: sayfa çevrilir, el çekilir, telefon kendiliğinden çeker';

  @override
  String get markReadingPlace => 'Burada kaldım';

  @override
  String get removeReadingPlace => 'Kaldığım yer işaretini kaldır';

  @override
  String get readingPlace => 'Kaldığım yer';

  @override
  String readingPlaceMarked(String word) {
    return 'Kaldığın yer işaretlendi: $word';
  }

  @override
  String get readingPlaceRemoved => 'Kaldığın yer işareti kaldırıldı';

  @override
  String get standHintNoPage => 'Karede sayfa yok, kitabı yerleştir';

  @override
  String get movePage => 'Yerini değiştir';

  @override
  String get movePageHelp => 'Sonra sayfanın geleceği yere dokun.';

  @override
  String movePageTarget(String page) {
    return '$page nereye gelsin? Oradaki sayfaya dokun.';
  }

  @override
  String get firstPageBadge => 'İlk sayfa';

  @override
  String get storageSection => 'Depolama';

  @override
  String get storageBooks => 'Kitapların kapladığı alan';

  @override
  String storageOriginals(String size) {
    return '$size orijinal sayfa fotoğrafı';
  }

  @override
  String get compressPages => 'Var olan sayfaları sıkıştır';

  @override
  String get compressPagesHelp =>
      'Sayfa fotoğraflarını okunaklı kalacak kadar küçültür. Orijinaller ayrıca saklanır; yer, onları silince açılır';

  @override
  String compressPagesProgress(int done, int total) {
    return '$done / $total sayfa';
  }

  @override
  String compressPagesDone(int count) {
    return '$count sayfa sıkıştırıldı';
  }

  @override
  String compressPagesFailed(int count) {
    return '$count sayfa sıkıştırılamadı; fotoğrafları olduğu gibi duruyor';
  }

  @override
  String get deleteOriginals => 'Orijinal fotoğrafları sil';

  @override
  String deleteOriginalsHelp(String size) {
    return '$size yer açar; sıkıştırılmış fotoğraflar kalır';
  }

  @override
  String get deleteOriginalsTitle => 'Orijinal fotoğraflar silinsin mi?';

  @override
  String deleteOriginalsWarning(String size) {
    return '$size yer açılır. Sayfaların sıkıştırılmış fotoğrafları kalır ama tam boy olanlar geri getirilemez; kırpılmış sayfalar da çekildiği hâline döndürülemez.';
  }

  @override
  String get tidyPages => 'Sayfaları düzenle';

  @override
  String get tidyPagesHelp =>
      'Yeni taranan sayfada yazının dışı kesilir, sayfa düzleştirilir ve kâğıt rengi kenarlıkla aynı boyuta getirilir';

  @override
  String get tidyExisting => 'Var olan sayfaları düzenle';

  @override
  String get tidyExistingHelp =>
      'Daha önce taranmış sayfaları kırpar ve düzleştirir; metin değişmez';

  @override
  String get tidyExistingIntro =>
      'Kitabı seç. Metin, vurgular ve kartlar değişmez; ilk fotoğraflar saklanır ve geri alınabilir. Uygulama açık kalmalı; yarıda kalırsa yeniden başlatınca kaldığı yerden sürer.';

  @override
  String get tidyAllBooks => 'Bütün kitaplar';

  @override
  String tidyBookStatus(int done, int total) {
    return '$done / $total sayfa düzenli';
  }

  @override
  String tidyExistingDone(int count) {
    return '$count sayfa düzenlendi';
  }

  @override
  String tidyExistingLeft(int count) {
    return '$count sayfa uygun değil (az yazı ya da resim); olduğu gibi duruyor';
  }

  @override
  String tidyExistingFailed(int count) {
    return '$count sayfada hata çıktı; yeniden denenebilir';
  }

  @override
  String get tidyStop => 'Durdur';

  @override
  String get undoTidy => 'Düzenlemeyi geri al';

  @override
  String get undoTidyHelp => 'Fotoğraf çekildiği hâline döner; metin değişmez';

  @override
  String undoTidyDone(int count) {
    return '$count sayfa çekildiği hâline döndü';
  }

  @override
  String undoTidyLeft(int count) {
    return '$count sayfanın orijinal fotoğrafı yok; düzenli hâli duruyor';
  }

  @override
  String get undoTidyFailed => 'Geri alınamadı: orijinal fotoğraf yok';

  @override
  String get tidyPage => 'Kırp ve düzleştir';

  @override
  String get tidyPageHelp =>
      'Yazının dışını keser; metin değişmez, geri alınabilir';

  @override
  String get tidyPageFailed =>
      'Bu sayfa düzenlenemedi (az yazı, resim ya da hata); olduğu gibi duruyor';

  @override
  String get pageReadBadge => 'Okundu';

  @override
  String get markPageUnread => 'Okunmadı olarak işaretle';

  @override
  String get markPageUnreadHelp => 'Sayfa yeniden okununca sayılır';

  @override
  String get shareBook => 'Kitabı paylaş';

  @override
  String get shareBookPreparing => 'Kitap dosyası hazırlanıyor…';

  @override
  String get shareBookFailed => 'Kitap dosyası hazırlanamadı.';

  @override
  String get importBook => 'Kitap içe aktar';

  @override
  String get importBookHelp =>
      'Biri “Kitabı paylaş” ile kitap gönderdiyse o dosyayı seç';

  @override
  String get importBookWorking => 'Kitap ekleniyor…';

  @override
  String get importBookInvalid =>
      'Bu dosya paylaşılmış bir LingoWorm kitabı değil.';

  @override
  String get importBookFailed => 'Kitap eklenemedi.';

  @override
  String importBookDone(String title) {
    return '“$title” kitaplığa eklendi';
  }

  @override
  String get importBookOpen => 'Aç';

  @override
  String get scanMarks => 'Çizilmiş yerleri vurgula';

  @override
  String get scanMarksHelp =>
      'Sayfa fotoğraflarında fosforlu kalemle boyanmış ya da altı çizilmiş yerler aranıyor; bulunanlar vurgu olur.';

  @override
  String get scanMarksNone => 'Çizilmiş yer bulunamadı';

  @override
  String scanMarksProgress(int done, int total) {
    return '$done / $total sayfa';
  }

  @override
  String scanMarksDone(int count) {
    return '$count vurgu eklendi';
  }

  @override
  String get viewRoom => 'Oda';

  @override
  String get roomMarket => 'Dekorasyon marketi';

  @override
  String roomCoins(int count) {
    return '$count jeton';
  }

  @override
  String get roomCoinsHelp =>
      'Okuduğun her dakika 1, öğrendiğin her kelime 5, bitirdiğin her kitap 100, en uzun serinin her günü 10 jeton getirir.';

  @override
  String roomBuy(int price) {
    return '$price jeton';
  }

  @override
  String get roomPlace => 'Yerleştir';

  @override
  String get roomStore => 'Kaldır';

  @override
  String get roomTime => 'Günün saati';

  @override
  String get roomTimeNow => 'Şu an';

  @override
  String get roomTimePlay => 'Bir günü oynat';

  @override
  String get roomTimeHint =>
      'Güneş, saate ve mevsime göre pencereden girer. Saati kaydırıp günün her anını görebilirsin.';

  @override
  String get roomLamps => 'Lambalar';

  @override
  String get roomLampsAuto => 'Otomatik';

  @override
  String get roomLampsOn => 'Açık';

  @override
  String get roomLampsOff => 'Kapalı';

  @override
  String get roomBackToRoom => 'Odaya dön';

  @override
  String roomOverflow(int count) {
    return '$count kitap kitaplığa sığmadı';
  }

  @override
  String get decorDesk => 'Çalışma masası';

  @override
  String get decorDeskLamp => 'Masa lambası';

  @override
  String get decorArmchair => 'Okuma koltuğu';

  @override
  String get decorFloorLamp => 'Lambader';

  @override
  String get decorMonstera => 'Deve tabanı';

  @override
  String get decorFicus => 'Kauçuk ağacı';

  @override
  String get decorRugWarm => 'Kiremit halı';

  @override
  String get decorRugBlue => 'Lacivert halı';

  @override
  String get decorCurtains => 'Keten perde';

  @override
  String get decorBlinds => 'Jaluzi';

  @override
  String get decorPoster => 'Dağ posteri';

  @override
  String get decorWallClock => 'Duvar saati';

  @override
  String get decorTrailingPlant => 'Sarmaşık saksı';

  @override
  String get decorGlobe => 'Dünya küresi';

  @override
  String get decorSmallPlant => 'Küçük saksı';

  @override
  String get decorShell => 'Deniz kabuğu';

  @override
  String get decorTableClock => 'Masa saati';

  @override
  String get decorShelfLights => 'Raf ışıkları';

  @override
  String get decorFairyLights => 'Peri ışıkları';

  @override
  String get roomMove => 'Yerini değiştir';

  @override
  String roomPick(String item) {
    return '$item: yerini seç';
  }

  @override
  String get roomBrightness => 'Oda ışığı';

  @override
  String get roomWhereDesk => 'Sol duvarın dibine';

  @override
  String get roomWhereFloor => 'Yere: köşe, pencere yanı, ön taraf';

  @override
  String get roomWhereSeat => 'Yere: halının iki yanı';

  @override
  String get roomWhereRug => 'Odanın ortasına';

  @override
  String get roomWhereWindow => 'Pencereye';

  @override
  String get roomWhereWall => 'Duvara';

  @override
  String get roomWhereSmall =>
      'Kitaplığın üstü ya da gözleri, masa, pencere önü';

  @override
  String get roomWhereShelfLights => 'Kitaplığın gözlerine';

  @override
  String get roomWhereFairy => 'Arka duvarın üstüne';

  @override
  String get roomMarketCases => 'Kitaplık';

  @override
  String get roomMarketRoom => 'Oda';

  @override
  String get roomSecModels => 'Kitaplık modelleri';

  @override
  String get roomSecFinishes => 'Renkler';

  @override
  String get roomSecCaseDecor => 'Kitaplık süsleri ve ışığı';

  @override
  String get roomSecFurniture => 'Mobilya';

  @override
  String get roomSecLighting => 'Aydınlatma';

  @override
  String get roomSecPlants => 'Bitkiler';

  @override
  String get roomSecWindow => 'Pencere';

  @override
  String get decorChandCrystal => 'Kristal avize';

  @override
  String get decorChandGlobes => 'Küre avize';

  @override
  String get decorChandSputnik => 'Sputnik avize';

  @override
  String get decorChandLantern => 'Fener avize';

  @override
  String get decorChandRing => 'Ahşap halka avize';

  @override
  String get decorChandRattan => 'Hasır avize';

  @override
  String get decorChandLinear => 'Çubuk avize';

  @override
  String get decorChandCluster => 'Sarkıt avize';

  @override
  String get decorChandDrum => 'Kumaş abajurlu avize';

  @override
  String get decorChandCage => 'Kafes avize';

  @override
  String get floorOak => 'Açık meşe parke';

  @override
  String get floorWalnut => 'Ceviz parke';

  @override
  String get floorHerringbone => 'Balık sırtı parke';

  @override
  String get floorGreyTile => 'Gri fayans';

  @override
  String get floorMarble => 'Beyaz mermer';

  @override
  String get floorChecker => 'Dama fayans';

  @override
  String get floorTerracotta => 'Kiremit fayans';

  @override
  String get roomWhereCeiling => 'Tavana';

  @override
  String get roomSecFloors => 'Zemin';

  @override
  String get roomSecWall => 'Duvar';

  @override
  String get roomUse => 'Kullan';

  @override
  String get roomInUse => 'Kullanımda';

  @override
  String get caseClassic => 'Klasik kitaplık';

  @override
  String get caseThin => 'İnce kitaplık';

  @override
  String get caseShort => 'Kısa kitaplık';

  @override
  String get caseWall => 'Duvar rafı';

  @override
  String get caseTall => 'Uzun kitaplık';

  @override
  String get caseWide => 'Geniş kitaplık';

  @override
  String get caseGlass => 'Cam raflı kitaplık';

  @override
  String get caseClassicHint => 'Standart boy ve en';

  @override
  String get caseThinHint => 'Dar, köşeye sığar';

  @override
  String get caseShortHint => 'Alçak, üstü süs yeri';

  @override
  String get caseWallHint => 'Duvara asılı yüzen raflar';

  @override
  String get caseTallHint => 'Tavana yakın, çok raf';

  @override
  String get caseWideHint => '1,5 m geniş, çok kitap';

  @override
  String get caseGlassHint => 'Cam raflar, ince çerçeve';

  @override
  String get finishOak => 'Açık meşe';

  @override
  String get finishWalnut => 'Ceviz';

  @override
  String get finishWhite => 'Beyaz';

  @override
  String get finishBlack => 'Siyah';

  @override
  String get finishSage => 'Adaçayı';

  @override
  String get finishNavy => 'Lacivert';

  @override
  String get finishRose => 'Pudra pembesi';
}
