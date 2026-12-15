// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'LingoWorm';

  @override
  String cameraError(String details) {
    return 'Could not open the camera: $details';
  }

  @override
  String captureFailed(String details) {
    return 'Capture failed: $details';
  }

  @override
  String ocrStats(int last, int avg) {
    return 'OCR: $last ms (avg $avg ms)';
  }

  @override
  String analysisRate(String fps) {
    return 'Analysis: $fps fps';
  }

  @override
  String framesAnalyzed(int count) {
    return 'Frames: $count';
  }

  @override
  String lastCapture(int ms) {
    return 'Last capture: $ms ms';
  }

  @override
  String get pointCameraHint => 'Fit the page inside the white frame…';

  @override
  String get pause => 'Freeze';

  @override
  String get resume => 'Resume';

  @override
  String get takePhoto => 'Take photo';

  @override
  String get copyText => 'Copy text';

  @override
  String get noTextFound => '(No text found)';

  @override
  String pageDetection(String state, int ms) {
    return 'Page: $state ($ms ms)';
  }

  @override
  String get pageFound => 'found';

  @override
  String get pageNotFound => 'Page not found.';

  @override
  String frameSize(String size) {
    return 'Frame size: $size';
  }

  @override
  String get pageTab => 'Page';

  @override
  String pageCorrected(int ms) {
    return 'Page found and flattened ($ms ms).';
  }

  @override
  String get pageNotCorrected =>
      'Page edges not found, read the original photo.';

  @override
  String get navLibrary => 'Library';

  @override
  String get navCards => 'Cards';

  @override
  String get navSettings => 'Settings';

  @override
  String get addBook => 'Add book';

  @override
  String get addBookConfirm => 'Add book';

  @override
  String get libraryEmptyTitle => 'Your library is empty';

  @override
  String get libraryEmptyMessage => 'Tap the + button to add your first book.';

  @override
  String get cardsEmptyTitle => 'No cards yet';

  @override
  String get cardsEmptyMessage =>
      'Tap a word while reading and save its meaning to study it here.';

  @override
  String get scanStatusNone => 'Not scanned yet';

  @override
  String get scanStatusScanning => 'Scanning';

  @override
  String get scanStatusDone => 'Scan complete';

  @override
  String get neverRead => 'Not read yet';

  @override
  String get justNow => 'Just now';

  @override
  String minutesAgo(int count) {
    return '$count min ago';
  }

  @override
  String hoursAgo(int count) {
    return '$count h ago';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String get editBook => 'Edit';

  @override
  String get deleteBook => 'Delete book';

  @override
  String get scanPages => 'Scan pages';

  @override
  String get deleteBookTitle => 'Delete this book?';

  @override
  String deleteBookMessage(String title) {
    return '\"$title\" and its cover photos will be deleted. This can\'t be undone.';
  }

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get save => 'Save';

  @override
  String get bookTitle => 'Title';

  @override
  String get bookAuthor => 'Author';

  @override
  String get bookLanguage => 'Book language';

  @override
  String get titleRequired => 'Title is required';

  @override
  String get totalPagesOptional => 'Total pages (optional)';

  @override
  String get totalPagesHelp =>
      'Printed page count, used to show scan progress.';

  @override
  String totalPagesValue(int count) {
    return '$count pages';
  }

  @override
  String get stepFrontCover => 'Front cover';

  @override
  String get stepBackCover => 'Back cover';

  @override
  String get stepInfo => 'Book details';

  @override
  String get skip => 'Skip';

  @override
  String get continueLabel => 'Continue';

  @override
  String get pointAtFrontCover => 'Point the camera at the front cover.';

  @override
  String get pointAtBackCover =>
      'Point at the back cover if you want to keep it, or tap Skip.';

  @override
  String get pointAtPage => 'Point the camera at the page.';

  @override
  String get holdStill => 'Hold still, capturing…';

  @override
  String get pageDetected => 'Edges found.';

  @override
  String get readingCover => 'Reading the cover…';

  @override
  String get suggestionHint =>
      'Title and author were suggested from the cover; fix them if needed.';

  @override
  String get bookNotFound => 'Book not found.';

  @override
  String get addBackCover => 'Add back cover';

  @override
  String get retakeBackCover => 'Retake back cover';

  @override
  String get tabPages => 'Pages';

  @override
  String get tabContents => 'Contents';

  @override
  String get tabHighlights => 'Highlights';

  @override
  String get pagesEmptyTitle => 'No pages yet';

  @override
  String get pagesEmptyMessage =>
      'Point the camera at the pages to start scanning this book.';

  @override
  String get contentsEmptyTitle => 'No contents';

  @override
  String get contentsEmptyMessage =>
      'No chapters found yet. Chapters come from the contents page you mark or from scanned chapter opening pages. Mark the contents page by long-pressing it in the Pages tab.';

  @override
  String get highlightsEmptyTitle => 'No highlights';

  @override
  String get highlightsEmptyMessage =>
      'Your highlights will gather here. Long-press a word and tap Highlight.';

  @override
  String get startReading => 'Start reading';

  @override
  String get continueReading => 'Continue';

  @override
  String get languageSection => 'Language';

  @override
  String get uiLanguage => 'App language';

  @override
  String get systemLanguage => 'Phone language';

  @override
  String get defaultBookLanguage => 'Default book language';

  @override
  String get targetLanguage => 'Target language';

  @override
  String get targetLanguageHelp => 'meanings and translations';

  @override
  String get licenses => 'Licenses';

  @override
  String get swapTitleAuthor => 'Title ↔ author';

  @override
  String get undoLastPageTitle => 'Delete the last captured page?';

  @override
  String get undo => 'Undo';

  @override
  String get done => 'Done';

  @override
  String get ok => 'OK';

  @override
  String scanCounter(int session, int total) {
    return '$session this session · $total total';
  }

  @override
  String scanSummaryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages added',
      one: '1 page added',
    );
    return '$_temp0';
  }

  @override
  String scanSummaryPending(int count) {
    return '$count pages are still being read in the background.';
  }

  @override
  String scanSummaryFailed(int count) {
    return '$count pages couldn\'t be read; they\'re marked in the Pages tab.';
  }

  @override
  String get scanSummaryAllRead => 'All pages have been read.';

  @override
  String get ocrPending => 'Reading text…';

  @override
  String get ocrFailed => 'This page\'s text couldn\'t be read.';

  @override
  String get deletePageTitle => 'Delete this page?';

  @override
  String pageNumber(int number) {
    return 'Page $number';
  }

  @override
  String pageOrder(int index) {
    return 'Page #$index (no number)';
  }

  @override
  String get editPageNumber => 'Edit page number';

  @override
  String get rereadPage => 'Read again';

  @override
  String get imageTab => 'Image';

  @override
  String get textTab => 'Text';

  @override
  String get saveText => 'Save text';

  @override
  String scannedCount(int count) {
    return '$count pages scanned';
  }

  @override
  String scannedOfTotal(int count, int total) {
    return '$count / $total scanned';
  }

  @override
  String get spreadHint =>
      'Fit both open pages inside the guide, with the dashed line on the spine.';

  @override
  String get singlePage => 'One page';

  @override
  String get twoPages => 'Two pages';

  @override
  String get editPageNumberHelp =>
      'Following pages without a readable number continue from this one. Leave empty to read it from the page.';

  @override
  String get markFirstPage => 'Make first page of the book';

  @override
  String get markFirstPageHelp =>
      'This page becomes 1, the rest follow in order';

  @override
  String get markToc => 'Contents page';

  @override
  String get markTocHelp => 'Chapters are listed in the Contents tab';

  @override
  String get tocBadge => 'Contents';

  @override
  String get pagesHint =>
      'Tip: long-press a page to retake, mark, move or delete it.';

  @override
  String get notScanned => 'Not scanned';

  @override
  String get read => 'Read';

  @override
  String get readerModePaged => 'Page by page';

  @override
  String get readerModeScroll => 'Continuous';

  @override
  String get appearance => 'Appearance';

  @override
  String get fontSize => 'Font size';

  @override
  String get lineSpacing => 'Line spacing';

  @override
  String get font => 'Font';

  @override
  String get fontSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeSepia => 'Sepia';

  @override
  String get themeDark => 'Dark';

  @override
  String get bookmarks => 'Bookmarks';

  @override
  String get bookmarkAdded => 'Bookmark added';

  @override
  String get bookmarkRemoved => 'Bookmark removed';

  @override
  String get addNote => 'Add note';

  @override
  String get editNote => 'Edit note';

  @override
  String get bookmarkNote => 'Note';

  @override
  String get bookmarksEmpty =>
      'No bookmarks yet. Add one with the bookmark icon at the top while reading.';

  @override
  String get pageBeingRead => 'This page\'s text is still being read…';

  @override
  String get pageReadFailed =>
      'This page\'s text could not be read. Read it again from the Pages tab.';

  @override
  String get noReadablePages => 'Nothing to read yet. Scan some pages first.';

  @override
  String pagePosition(int current, int total) {
    return '$current / $total';
  }

  @override
  String get previousPage => 'Previous page';

  @override
  String get nextPage => 'Next page';

  @override
  String get bookDetails => 'Book details';

  @override
  String get backToPrevious => 'Back to where I was';

  @override
  String get retakePage => 'Retake';

  @override
  String get retakePageHelp => 'Replaces the photo and reads the text again';

  @override
  String get turnPageHint =>
      'Captured. Turn the page; it captures on its own once the page holds still.';

  @override
  String get editText => 'Fix text';

  @override
  String get autoCapture => 'Auto';

  @override
  String get copied => 'Copied';

  @override
  String get removeHighlight => 'Remove highlight';

  @override
  String get highlightOptions => 'Options';

  @override
  String get copy => 'Copy';

  @override
  String get pronounce => 'Pronounce';

  @override
  String formOf(String word, String lemma) {
    return '$word → $lemma';
  }

  @override
  String get examples => 'Examples';

  @override
  String get dictionaryPairMissing =>
      'There is no built-in dictionary for this language pair yet.';

  @override
  String get wordNotFound => 'This word is not in the dictionary.';

  @override
  String get openSystemDictionary => 'Look up in iOS dictionary';

  @override
  String get inYourCards => 'In your cards';

  @override
  String get posNoun => 'noun';

  @override
  String get posVerb => 'verb';

  @override
  String get posAdj => 'adjective';

  @override
  String get posAdv => 'adverb';

  @override
  String get posPron => 'pronoun';

  @override
  String get posPrep => 'preposition';

  @override
  String get posConj => 'conjunction';

  @override
  String get posIntj => 'interjection';

  @override
  String get posDet => 'determiner';

  @override
  String get posNum => 'number';

  @override
  String get posName => 'proper noun';

  @override
  String get posPhrase => 'phrase';

  @override
  String get lookUp => 'Dictionary';

  @override
  String lookUpWord(String word) {
    return 'Look up “$word”';
  }

  @override
  String get savedMeaning => 'Your saved meaning';

  @override
  String get pickMeaningHint =>
      'Tap the meanings and an example you want on the card. The ones you added come first.';

  @override
  String get removeSaved => 'Remove';

  @override
  String get saveWord => 'Add to cards';

  @override
  String get updateSaved => 'Update';

  @override
  String get tabWords => 'Words';

  @override
  String get statusNew => 'New';

  @override
  String get statusLearning => 'Learning';

  @override
  String get statusKnown => 'Known';

  @override
  String get statusAll => 'All';

  @override
  String get searchWords => 'Search words or meanings';

  @override
  String get allBooks => 'All books';

  @override
  String nextReview(String date) {
    return 'next review $date';
  }

  @override
  String get goToPage => 'Go to page';

  @override
  String get study => 'Study';

  @override
  String get againSoon => 'soon';

  @override
  String inDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String cardsLeft(int count) {
    return '$count cards left';
  }

  @override
  String get showAnswer => 'Show answer';

  @override
  String get gradeAgain => 'Forgot';

  @override
  String get gradeHard => 'Hard';

  @override
  String get gradeGood => 'Knew it';

  @override
  String get nothingDue => 'No reviews for today';

  @override
  String get studyDone => 'Done for today!';

  @override
  String dueToday(int count) {
    return '$count cards today';
  }

  @override
  String get addOwnMeaning => 'Add your own meaning';

  @override
  String get meaningLabel => 'Meaning';

  @override
  String get meaningHelper => 'Separate meanings with commas.';

  @override
  String get addToDictionary => 'Add to dictionary';

  @override
  String get translationNeedsDownload =>
      'Download the language for translation first (Settings › Apps › Translate › Downloaded Languages).';

  @override
  String get translationUnavailable =>
      'Translation isn\'t available on this device.';

  @override
  String get systemDictionaryHint =>
      'The iOS dictionary can only be shown, not read by the app. Type the meaning you find with \"Add your own meaning\".';

  @override
  String get posUser => 'added by you';

  @override
  String get cardsSection => 'Cards';

  @override
  String get dailyGoal => 'Daily goal';

  @override
  String dailyGoalValue(int count) {
    return '$count cards';
  }

  @override
  String get dailyReminder => 'Daily reminder';

  @override
  String get dailyReminderHelp => 'Notifies you when cards are due';

  @override
  String get reminderTime => 'Reminder time';

  @override
  String get reminderPermissionDenied =>
      'Notifications are not allowed. Turn them on in iOS Settings › LingoWorm › Notifications.';

  @override
  String get reminderTitle => 'Word review';

  @override
  String reminderBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You have $count cards today.',
      one: 'You have 1 card today.',
    );
    return '$_temp0';
  }

  @override
  String goalProgress(int done, int goal) {
    return 'Today\'s goal: $done / $goal';
  }

  @override
  String get dataSection => 'Data';

  @override
  String get exportCards => 'Export cards';

  @override
  String get exportCardsHelp => 'For Anki or as a spreadsheet (CSV)';

  @override
  String get exportAnki => 'For Anki';

  @override
  String get exportAnkiHelp =>
      'Open in Anki with File › Import; front is the word and sentence, back is the meaning';

  @override
  String get exportCsv => 'Spreadsheet (CSV)';

  @override
  String get exportCsvHelp => 'Excel, Numbers or Google Sheets';

  @override
  String get backup => 'Back up';

  @override
  String get backupHelp =>
      'Books, page images, highlights and cards in one file';

  @override
  String get backupPreparing => 'Preparing backup…';

  @override
  String get backupFailed => 'Could not create the backup.';

  @override
  String get restore => 'Restore from backup';

  @override
  String get restoreHelp => 'Choose a backup you made earlier';

  @override
  String get restoreWarning =>
      'Restoring replaces all current books, highlights and cards with the ones in the backup. Back up first if unsure.';

  @override
  String get restoreChooseFile => 'Choose file';

  @override
  String get restoreInvalid => 'This file is not a LingoWorm backup.';

  @override
  String get restoreReadyTitle => 'Backup ready';

  @override
  String get restoreReady =>
      'Fully close and reopen the app to finish restoring (swipe it up in the app switcher).';

  @override
  String get highlightAction => 'Highlight';

  @override
  String get comparePageImage => 'Page image';

  @override
  String get close => 'Close';

  @override
  String get imageMissing => 'This page has no image.';

  @override
  String get onlineFailed => 'Could not connect to the internet.';

  @override
  String get onlineNothing =>
      'No translation found online; you can type the meaning yourself.';

  @override
  String get searchWeb => 'Look up on web';

  @override
  String get translation => 'Translation';

  @override
  String get translatedOnline => 'Translated online';

  @override
  String get translatedOnDevice => 'Translated on device';

  @override
  String get translationNeedsDownloadShort =>
      'Download the language to translate on device.';

  @override
  String get downloadLanguage => 'Download language';

  @override
  String get translateOnline => 'Translate online';

  @override
  String get searchInBook => 'Search in book';

  @override
  String get noSearchResults => 'No results';

  @override
  String searchResults(int count) {
    return '$count results';
  }

  @override
  String get readingSection => 'Reading';

  @override
  String get readingDefaultsHelp =>
      'Font, size, theme and reading mode for all books';

  @override
  String get scanSection => 'Scanning';

  @override
  String get autoCaptureSetting => 'Auto capture';

  @override
  String get scanSteadiness => 'Capture sensitivity';

  @override
  String get steadinessFast => 'Fast';

  @override
  String get steadinessNormal => 'Normal';

  @override
  String get steadinessCareful => 'Careful (waits until the page is still)';

  @override
  String get spreadScanSetting => 'Two pages';

  @override
  String get keepPageImages => 'Keep page photos';

  @override
  String get keepPageImagesHelp =>
      'When off, photos are deleted once the text is read; saves space but you can\'t view the page image';

  @override
  String wordCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count words',
      one: '1 word',
    );
    return '$_temp0';
  }

  @override
  String highlightCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count highlights',
      one: '1 highlight',
    );
    return '$_temp0';
  }

  @override
  String get download => 'Download';

  @override
  String get offlineModelTitle => 'Offline translation';

  @override
  String get offlineModelBody =>
      'Apple Translate isn\'t available on this device. You can download Google\'s on-device translation model (about 30 MB per language, internet needed once). Translation then works offline.';

  @override
  String get offlineModelDownloading => 'Downloading translation model…';

  @override
  String get cardMeaningTitle => 'Translation and meaning';

  @override
  String get cardMeaningHelp =>
      'Tap a suggestion to add it to the start of the meaning.';

  @override
  String get translateOnDevice => 'Translate on device';

  @override
  String get alsoAddToDictionary =>
      'Also add the chosen translations to the dictionary';

  @override
  String get translateCard => 'Add translation';

  @override
  String get spreadScanHelp => 'Both pages of an open book in one capture';

  @override
  String streakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count-day streak',
      one: '1-day streak',
    );
    return '$_temp0';
  }

  @override
  String bestStreak(int count) {
    return 'Longest streak: $count days';
  }

  @override
  String get streakStartHint =>
      'Read for a minute or study a card today to start a streak.';

  @override
  String get thisWeek => 'This week';

  @override
  String get minutesRead => 'min read';

  @override
  String get cardsStudied => 'cards';

  @override
  String get activeDays => 'active days';

  @override
  String get promptReverse => 'Which word means this?';

  @override
  String get promptCloze => 'Which word fills the blank?';

  @override
  String get promptListening => 'Listen: what\'s the word and its meaning?';

  @override
  String get listenAgain => 'Listen again';

  @override
  String get studyCardTypes => 'Card types';

  @override
  String get cardTypeClassic => 'Word to meaning';

  @override
  String get cardTypeReverse => 'Meaning to word';

  @override
  String get cardTypeCloze => 'Fill the blank in the sentence';

  @override
  String get cardTypeListening => 'Listen and recall';

  @override
  String get studyCardTypesHelp =>
      'Each review asks the card in one of the chosen types, in turn.';

  @override
  String get chapterWords => 'Chapter words';

  @override
  String chapterWordsHelp(int count) {
    return '$count less common words in this chapter that aren\'t in your cards. Most frequent first.';
  }

  @override
  String get chapterWordsEmpty => 'No new words to add from this chapter.';

  @override
  String get selectAll => 'Select all';

  @override
  String get selectNone => 'Clear selection';

  @override
  String addSelectedToCards(int count) {
    return 'Add to cards ($count)';
  }

  @override
  String wordsAddedToCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count words added to cards',
      one: '1 word added to cards',
    );
    return '$_temp0';
  }

  @override
  String get voice => 'Voice';

  @override
  String get voiceHelp => 'For pronunciation and reading aloud';

  @override
  String get voiceAuto => 'Automatic (best installed voice)';

  @override
  String get voiceQualityPremium => 'Premium';

  @override
  String get voiceQualityEnhanced => 'Enhanced';

  @override
  String get voiceQualityDefault => 'Standard';

  @override
  String get voiceDownloadHint =>
      'For more natural voices, download a Premium or Enhanced voice in iPhone Settings › Accessibility › Spoken Content › Voices › English (e.g. Ava, Zoe, Evan). It will show up here afterwards.';

  @override
  String get voicePreviewText => 'The quick brown fox jumps over the lazy dog.';

  @override
  String get listen => 'Listen';

  @override
  String get readingRate => 'Reading speed';

  @override
  String get noVoices => 'No voices found for this language.';

  @override
  String get readAloud => 'Read aloud';

  @override
  String get stopReading => 'Stop reading';

  @override
  String percentShort(int percent) {
    return '$percent%';
  }

  @override
  String get readFromHere => 'Read from here';

  @override
  String get pronunciationPractice => 'Pronunciation practice';

  @override
  String get practicePronunciation => 'Practice pronunciation';

  @override
  String get speakNow => 'Read';

  @override
  String get listeningNow => 'Listening…';

  @override
  String get tryAgain => 'Try again';

  @override
  String heardText(String text) {
    return 'Heard: $text';
  }

  @override
  String scoreCorrect(int percent) {
    return '$percent% correct';
  }

  @override
  String get scoreGreat => 'Great!';

  @override
  String get scoreGood => 'Tap the red words to hear them, then try again.';

  @override
  String get scoreRetry => 'Listen to the text first, then try again.';

  @override
  String get micPermissionNeeded =>
      'Microphone and speech recognition permission is needed. You can allow it in iPhone Settings › LingoWorm.';

  @override
  String get recognitionUnavailable =>
      'Speech recognition isn\'t available for this language right now.';

  @override
  String get stepSpine => 'Spine';

  @override
  String get pointAtSpine =>
      'Photograph the book\'s spine. Lay the book flat or hold it out of the shelf; the spine can be upright or sideways.';

  @override
  String get spineFoundHint => 'Spine found. Drag the corners if they\'re off.';

  @override
  String get spineAdjustHint =>
      'Spine not found. Drag the four corners onto the spine\'s corners.';

  @override
  String get spineStepInfo =>
      'The spine photo is how the book looks on the shelf view. If you skip it, a spine is made from the cover\'s color.';

  @override
  String get takeSpinePhoto => 'Take spine photo';

  @override
  String get addSpine => 'Add spine photo';

  @override
  String get retakeSpine => 'Retake spine photo';

  @override
  String get faceFront => 'Front';

  @override
  String get faceBack => 'Back';

  @override
  String get libraryViewMode => 'View';

  @override
  String get viewGrid => 'Grid';

  @override
  String get viewList => 'List';

  @override
  String get viewShelf => 'Shelf';

  @override
  String get addShelf => 'Add shelf';

  @override
  String get removeShelf => 'Remove shelf';

  @override
  String get shelfRemoved => 'Shelf removed';

  @override
  String get shelfScan => 'Add from shelf';

  @override
  String get shelfScanHint =>
      'Photograph the shelf head-on so spine text is readable';

  @override
  String get findingSpines => 'Finding spines…';

  @override
  String get noSpinesFound =>
      'No spines found. Photograph the shelf head-on, close enough to read the text.';

  @override
  String get shelfScanReviewHint =>
      'Check the titles. Tap a spine to adjust its edges.';

  @override
  String alreadyInLibrary(String title) {
    return 'Already in library: $title';
  }

  @override
  String get coverLookupSearching => 'Searching online…';

  @override
  String get coverLookupIsThis => 'Is this the book?';

  @override
  String get coverLookupUseCover => 'Use cover';

  @override
  String get coverLookupApplyInfo => 'Use this title and author';

  @override
  String get onlineCoverLookup => 'Find covers when scanning a shelf';

  @override
  String get onlineCoverLookupHelp =>
      'The title and author read from the spine are searched on Open Library and Google Books; nothing else is sent';

  @override
  String get internetSection => 'Internet';

  @override
  String get internetFeatures => 'Internet features';

  @override
  String get internetFeaturesHelp =>
      'When off, web lookup, online meanings and translations, and cover search when scanning a shelf are hidden. You can turn this off when children use the app.';

  @override
  String get internetPinSet => 'Set internet PIN';

  @override
  String get internetPinSetHelp =>
      'This PIN is asked to turn internet features back on.';

  @override
  String get internetPinEnter => 'Internet PIN';

  @override
  String get internetPinLabel => 'PIN (4–8 digits)';

  @override
  String get internetPinRepeat => 'Repeat PIN';

  @override
  String get internetPinMismatch => 'The PINs don\'t match';

  @override
  String get internetPinWrong => 'Wrong PIN';

  @override
  String get internetPinChange => 'Change internet PIN';

  @override
  String get otherCovers => 'Other covers';

  @override
  String get otherCoversNone => 'No other covers found';

  @override
  String get otherCoversFailed =>
      'Couldn\'t load the covers. Check your internet connection.';

  @override
  String get coverDownloadFailed => 'Couldn\'t download the cover';

  @override
  String get fetchCover => 'Get online';

  @override
  String get coverNotFound => 'Couldn\'t find a cover for this book online';

  @override
  String get fetchCoverOnline => 'Find cover online';

  @override
  String get addFrontCover => 'Add front cover';

  @override
  String get retakeFrontCover => 'Retake front cover';

  @override
  String get retakeCover => 'Retake cover';

  @override
  String get pickFrontCover => 'Choose the cover';

  @override
  String get pickBackCover => 'A back cover was found too: pick it if you like';

  @override
  String get bookPhotos => 'Photos';

  @override
  String get googleBooksKey => 'Google Books key';

  @override
  String googleBooksKeySaved(String end) {
    return 'Saved (••••$end)';
  }

  @override
  String get googleBooksKeyNone =>
      'None: fewer covers are found for Turkish books';

  @override
  String addToShelfCount(int count) {
    return 'Add to shelf ($count)';
  }

  @override
  String booksAddedToShelf(int count) {
    return '$count books added to the shelf';
  }

  @override
  String get adjustSpine => 'Adjust spine';

  @override
  String get completeBook => 'Complete missing parts';

  @override
  String get addBackCoverLabel => 'Add back cover';

  @override
  String get pickFromGallery => 'Choose from library';

  @override
  String get shelfTheme => 'Shelf theme';

  @override
  String get themeWalnut => 'Walnut';

  @override
  String get themeOak => 'Light oak';

  @override
  String get themeWhite => 'White';

  @override
  String get sortShelves => 'Sort shelves';

  @override
  String get shelfSearch => 'Search the shelf';

  @override
  String get shelfSearchHint => 'Title or author';

  @override
  String get sortByTitle => 'By title';

  @override
  String get sortByAuthor => 'By author';

  @override
  String get sortByAdded => 'By date added';

  @override
  String get shelvesSorted => 'Shelves sorted';

  @override
  String get aboutSection => 'About';

  @override
  String get swipeHint => 'Right: knew it · Left: didn\'t · Up: hard';

  @override
  String bestCombo(int count) {
    return 'Best combo ×$count';
  }

  @override
  String learnedThisSession(int count) {
    return 'Words learned ($count)';
  }

  @override
  String get levelA1 => 'Beginner';

  @override
  String get levelA2 => 'Elementary';

  @override
  String get levelB1 => 'Intermediate';

  @override
  String get levelB2 => 'Upper intermediate';

  @override
  String get levelC1 => 'Advanced';

  @override
  String get levelC2 => 'Proficient';

  @override
  String get levelOff => 'Levels off';

  @override
  String get wordLevels => 'Word levels';

  @override
  String get wordLevelsHint =>
      'Words at the chosen level and above are coloured';

  @override
  String get bookLevel => 'Book level';

  @override
  String get bookLevelHint => '95% of the words are at this level or below';

  @override
  String get goalDoneToday => 'Today\'s goal done';

  @override
  String goalCardsLeft(int count) {
    return '$count cards to today\'s goal';
  }

  @override
  String get goalDays => 'Goal days';

  @override
  String get goalReached => 'Daily goal reached!';

  @override
  String get themeAuto => 'Match shelf';

  @override
  String get appTheme => 'Theme';

  @override
  String get appThemeHint =>
      'The shelf theme sets the colours of the whole app';

  @override
  String get badgesTitle => 'Badges';

  @override
  String badgesSummary(int earned, int total) {
    return 'Badges · $earned / $total';
  }

  @override
  String badgeEarnedOn(String date) {
    return 'Earned · $date';
  }

  @override
  String get newBadge => 'New badge!';

  @override
  String newBadges(int count) {
    return '$count new badges!';
  }

  @override
  String get seeBadges => 'See badges';

  @override
  String get badgeStreak7 => 'One week';

  @override
  String get badgeStreak7Desc => 'Read or study 7 days in a row';

  @override
  String get badgeStreak30 => 'One month';

  @override
  String get badgeStreak30Desc => 'Read or study 30 days in a row';

  @override
  String get badgeLearned100 => 'A hundred words';

  @override
  String get badgeLearned100Desc => 'Learn 100 words';

  @override
  String get badgeLearned500 => 'Five hundred words';

  @override
  String get badgeLearned500Desc => 'Learn 500 words';

  @override
  String get badgeGoal7 => 'Goal getter';

  @override
  String get badgeGoal7Desc => 'Meet your daily card goal on 7 days';

  @override
  String get badgeRead10h => 'Bookworm';

  @override
  String get badgeRead10hDesc => 'Read for 10 hours in total';

  @override
  String get badgeBookFinished => 'Last page';

  @override
  String get badgeBookFinishedDesc => 'Read a book to the end';

  @override
  String get badgeBookMastered => 'Every word';

  @override
  String get badgeBookMasteredDesc =>
      'Learn all of a book\'s cards (at least 10)';

  @override
  String get badgeCombo20 => 'Combo of twenty';

  @override
  String get badgeCombo20Desc => 'Know 20 cards in a row in one session';

  @override
  String get badgeShelfScan => 'Shelf explorer';

  @override
  String get badgeShelfScanDesc => 'Add books from a shelf photo';

  @override
  String get quickRound => 'Quick round';

  @override
  String quickRoundCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cards',
      one: '1 card',
    );
    return '$_temp0';
  }

  @override
  String get quickRoundOver => 'Time\'s up!';

  @override
  String get quickRoundCards => 'Cards';

  @override
  String get quickRoundCombo => 'Best combo';

  @override
  String get quickRoundAccuracy => 'Accuracy';

  @override
  String get quickRoundAgain => 'Again';

  @override
  String get addMeaning => 'Add a meaning';

  @override
  String meaningRemoved(String meaning) {
    return '“$meaning” removed';
  }

  @override
  String get edit => 'Edit';

  @override
  String get yourHint => 'Your hint';

  @override
  String get addHint => 'Write your own hint';

  @override
  String get hintHelper =>
      'A note that reminds you of the word: a comparison, an association, a tiny story.';

  @override
  String get showHint => 'Show hint';

  @override
  String get translating => 'Looking for a translation…';

  @override
  String get correctText => 'Correct the text';

  @override
  String get textCorrected => 'Text corrected';

  @override
  String get standMode => 'Stand mode';

  @override
  String get standHintStart => 'Place the book in view';

  @override
  String get standHintTurn => 'Captured. Turn the page';

  @override
  String get standHintMoving => 'Page turning…';

  @override
  String get standHintSettling => 'Waiting for the page to settle…';

  @override
  String get standHintHand => 'Move your hand off the page';

  @override
  String get standHintSteady => 'Steady, capturing…';

  @override
  String get standHintSame => 'This page is done. Turn the page';

  @override
  String get standHintCapturing => 'Capturing…';

  @override
  String get standIntroTitle => 'How to use stand mode';

  @override
  String get standIntroWarning =>
      'The phone must be fixed on a stand, tripod or other steady mount. This mode doesn\'t work handheld; use normal scanning instead.';

  @override
  String get standIntroStep1 =>
      'Fix the phone right above the book, screen facing up.';

  @override
  String get standIntroStep2 =>
      'Open the book and fit both pages (or one page) in view.';

  @override
  String get standIntroStep3 =>
      'Turn the page and take your hand off it. It captures on its own once the page settles.';

  @override
  String get standIntroStep4 =>
      'Turn to the next page when you hear the short sound. A blurry shot is retaken after a warning sound.';

  @override
  String get standIntroStart => 'Start';

  @override
  String get standIntroAnimation =>
      'Demo: the page is turned, the hand moves away, the phone captures on its own';

  @override
  String get markReadingPlace => 'I stopped here';

  @override
  String get removeReadingPlace => 'Remove reading place';

  @override
  String get readingPlace => 'My reading place';

  @override
  String readingPlaceMarked(String word) {
    return 'Reading place marked: $word';
  }

  @override
  String get readingPlaceRemoved => 'Reading place removed';

  @override
  String get standHintNoPage => 'No page in view, place the book';

  @override
  String get movePage => 'Move page';

  @override
  String get movePageHelp => 'Then tap where the page should go.';

  @override
  String movePageTarget(String page) {
    return 'Where should $page go? Tap the page in that spot.';
  }

  @override
  String get firstPageBadge => 'First page';

  @override
  String get storageSection => 'Storage';

  @override
  String get storageBooks => 'Space used by books';

  @override
  String storageOriginals(String size) {
    return '$size of original page photos';
  }

  @override
  String get compressPages => 'Compress existing pages';

  @override
  String get compressPagesHelp =>
      'Shrinks page photos while keeping them readable. Originals are kept separately; space is freed once you delete them';

  @override
  String compressPagesProgress(int done, int total) {
    return '$done / $total pages';
  }

  @override
  String compressPagesDone(int count) {
    return '$count pages compressed';
  }

  @override
  String compressPagesFailed(int count) {
    return '$count pages could not be compressed; their photos are unchanged';
  }

  @override
  String get deleteOriginals => 'Delete original photos';

  @override
  String deleteOriginalsHelp(String size) {
    return 'Frees $size; compressed photos stay';
  }

  @override
  String get deleteOriginalsTitle => 'Delete original photos?';

  @override
  String deleteOriginalsWarning(String size) {
    return 'Frees $size. The compressed page photos stay, but the full-size ones can\'t be recovered, and cropped pages can\'t go back to the photo as taken.';
  }

  @override
  String get tidyPages => 'Tidy pages';

  @override
  String get tidyPagesHelp =>
      'Newly scanned pages are cropped to the text, straightened and set to the same size with a paper-colored border';

  @override
  String get tidyExisting => 'Tidy existing pages';

  @override
  String get tidyExistingHelp =>
      'Crops and straightens pages you already scanned; the text doesn\'t change';

  @override
  String get tidyExistingIntro =>
      'Choose a book. Text, highlights and cards don\'t change; the original photos are kept and you can undo. Keep the app open; if it is interrupted, start again and it continues where it left off.';

  @override
  String get tidyAllBooks => 'All books';

  @override
  String tidyBookStatus(int done, int total) {
    return '$done / $total pages tidied';
  }

  @override
  String tidyExistingDone(int count) {
    return '$count pages tidied';
  }

  @override
  String tidyExistingLeft(int count) {
    return '$count pages left as they are (little text or a picture)';
  }

  @override
  String tidyExistingFailed(int count) {
    return '$count pages failed; you can try again';
  }

  @override
  String get tidyStop => 'Stop';

  @override
  String get undoTidy => 'Undo tidying';

  @override
  String get undoTidyHelp =>
      'Brings back the photo as it was taken; the text doesn\'t change';

  @override
  String undoTidyDone(int count) {
    return '$count pages restored';
  }

  @override
  String undoTidyLeft(int count) {
    return '$count pages have no original photo and stay tidied';
  }

  @override
  String get undoTidyFailed => 'Couldn\'t undo: the original photo is gone';

  @override
  String get tidyPage => 'Crop and straighten';

  @override
  String get tidyPageHelp =>
      'Cuts away everything around the text; the text doesn\'t change and you can undo';

  @override
  String get tidyPageFailed =>
      'This page couldn\'t be tidied (little text, a picture or an error); it stays as it is';

  @override
  String get pageReadBadge => 'Read';

  @override
  String get markPageUnread => 'Mark as unread';

  @override
  String get markPageUnreadHelp => 'Counts again once you read it';

  @override
  String get shareBook => 'Share book';

  @override
  String get shareBookPreparing => 'Preparing the book file…';

  @override
  String get shareBookFailed => 'Couldn\'t prepare the book file.';

  @override
  String get importBook => 'Import a book';

  @override
  String get importBookHelp =>
      'If someone sent you a book with “Share book”, choose that file';

  @override
  String get importBookWorking => 'Adding the book…';

  @override
  String get importBookInvalid => 'This file is not a shared LingoWorm book.';

  @override
  String get importBookFailed => 'Couldn\'t add the book.';

  @override
  String importBookDone(String title) {
    return '“$title” added to your library';
  }

  @override
  String get importBookOpen => 'Open';

  @override
  String get scanMarks => 'Highlight marked passages';

  @override
  String get scanMarksHelp =>
      'Looking for highlighter and underlined passages in the page photos; found ones become highlights.';

  @override
  String get scanMarksNone => 'No marked passages found';

  @override
  String scanMarksProgress(int done, int total) {
    return '$done / $total pages';
  }

  @override
  String scanMarksDone(int count) {
    return '$count highlights added';
  }

  @override
  String get viewRoom => 'Room';

  @override
  String get roomMarket => 'Decor shop';

  @override
  String roomCoins(int count) {
    return '$count coins';
  }

  @override
  String get roomCoinsHelp =>
      'Every minute you read earns 1 coin, every word you learn 5, every book you finish 100 and each day of your longest streak 10.';

  @override
  String roomBuy(int price) {
    return '$price coins';
  }

  @override
  String get roomPlace => 'Place';

  @override
  String get roomStore => 'Put away';

  @override
  String get roomTime => 'Time of day';

  @override
  String get roomTimeNow => 'Now';

  @override
  String get roomTimePlay => 'Play a day';

  @override
  String get roomTimeHint =>
      'Sunlight comes through the window by the hour and season. Drag the time to see any moment of the day.';

  @override
  String get roomLamps => 'Lamps';

  @override
  String get roomLampsAuto => 'Auto';

  @override
  String get roomLampsOn => 'On';

  @override
  String get roomLampsOff => 'Off';

  @override
  String get roomBackToRoom => 'Back to room';

  @override
  String roomOverflow(int count) {
    return '$count books didn\'t fit on the bookcase';
  }

  @override
  String get decorDesk => 'Desk';

  @override
  String get decorDeskLamp => 'Desk lamp';

  @override
  String get decorArmchair => 'Reading chair';

  @override
  String get decorFloorLamp => 'Floor lamp';

  @override
  String get decorMonstera => 'Monstera';

  @override
  String get decorFicus => 'Rubber plant';

  @override
  String get decorRugWarm => 'Terracotta rug';

  @override
  String get decorRugBlue => 'Navy rug';

  @override
  String get decorCurtains => 'Linen curtains';

  @override
  String get decorBlinds => 'Blinds';

  @override
  String get decorPoster => 'Mountain poster';

  @override
  String get decorWallClock => 'Wall clock';

  @override
  String get decorTrailingPlant => 'Trailing plant';

  @override
  String get decorGlobe => 'Globe';

  @override
  String get decorSmallPlant => 'Small plant';

  @override
  String get decorShell => 'Seashell';

  @override
  String get decorTableClock => 'Table clock';

  @override
  String get decorShelfLights => 'Shelf lights';

  @override
  String get decorFairyLights => 'Fairy lights';

  @override
  String get roomMove => 'Move';

  @override
  String roomPick(String item) {
    return '$item: pick a spot';
  }

  @override
  String get roomBrightness => 'Room light';

  @override
  String get roomWhereDesk => 'Against the left wall';

  @override
  String get roomWhereFloor => 'Floor: corner, by the window, front';

  @override
  String get roomWhereSeat => 'Floor: either side of the rug';

  @override
  String get roomWhereRug => 'Middle of the room';

  @override
  String get roomWhereWindow => 'On the window';

  @override
  String get roomWhereWall => 'On the wall';

  @override
  String get roomWhereSmall => 'Bookcase top or shelves, desk, window sill';

  @override
  String get roomWhereShelfLights => 'Inside the bookcase';

  @override
  String get roomWhereFairy => 'Along the back wall';

  @override
  String get roomMarketCases => 'Bookcase';

  @override
  String get roomMarketRoom => 'Room';

  @override
  String get roomSecModels => 'Bookcase models';

  @override
  String get roomSecFinishes => 'Colors';

  @override
  String get roomSecCaseDecor => 'Bookcase decor and lights';

  @override
  String get roomSecFurniture => 'Furniture';

  @override
  String get roomSecLighting => 'Lighting';

  @override
  String get roomSecPlants => 'Plants';

  @override
  String get roomSecWindow => 'Window';

  @override
  String get decorChandCrystal => 'Crystal chandelier';

  @override
  String get decorChandGlobes => 'Globe pendants';

  @override
  String get decorChandSputnik => 'Sputnik chandelier';

  @override
  String get decorChandLantern => 'Lantern pendant';

  @override
  String get decorChandRing => 'Wooden ring light';

  @override
  String get decorChandRattan => 'Rattan dome light';

  @override
  String get decorChandLinear => 'Linear bar light';

  @override
  String get decorChandCluster => 'Pendant cluster';

  @override
  String get decorChandDrum => 'Fabric drum shade';

  @override
  String get decorChandCage => 'Cage pendant';

  @override
  String get floorOak => 'Light oak parquet';

  @override
  String get floorWalnut => 'Walnut parquet';

  @override
  String get floorHerringbone => 'Herringbone parquet';

  @override
  String get floorGreyTile => 'Grey tile';

  @override
  String get floorMarble => 'White marble';

  @override
  String get floorChecker => 'Checkerboard tile';

  @override
  String get floorTerracotta => 'Terracotta tile';

  @override
  String get roomWhereCeiling => 'On the ceiling';

  @override
  String get roomSecFloors => 'Flooring';

  @override
  String get roomSecWall => 'Wall';

  @override
  String get roomUse => 'Use';

  @override
  String get roomInUse => 'In use';

  @override
  String get caseClassic => 'Classic bookcase';

  @override
  String get caseThin => 'Slim bookcase';

  @override
  String get caseShort => 'Low bookcase';

  @override
  String get caseWall => 'Wall shelves';

  @override
  String get caseTall => 'Tall bookcase';

  @override
  String get caseWide => 'Wide bookcase';

  @override
  String get caseGlass => 'Glass-shelf bookcase';

  @override
  String get caseClassicHint => 'Standard height and width';

  @override
  String get caseThinHint => 'Narrow, fits a corner';

  @override
  String get caseShortHint => 'Low, room on top';

  @override
  String get caseWallHint => 'Floating shelves on the wall';

  @override
  String get caseTallHint => 'Near the ceiling, many shelves';

  @override
  String get caseWideHint => '1.5 m wide, lots of books';

  @override
  String get caseGlassHint => 'Glass shelves, slim frame';

  @override
  String get finishOak => 'Light oak';

  @override
  String get finishWalnut => 'Walnut';

  @override
  String get finishWhite => 'White';

  @override
  String get finishBlack => 'Black';

  @override
  String get finishSage => 'Sage';

  @override
  String get finishNavy => 'Navy';

  @override
  String get finishRose => 'Blush pink';
}
