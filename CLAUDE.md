# LingoWorm (eski adı BookWorm)

Basılı kitapları iPhone kamerasıyla tarayıp telefonda okumayı sağlayan, tamamen offline bir Flutter uygulaması. Okurken vurgu, alıntı ve yer imi eklenir; bilinmeyen kelimeler gömülü sözlükten anlamıyla öğrenme kartına (SM-2) dönüşür.

Plan: https://claude.ai/artifact/KecBeF3JeB1ehTLk16PGq8 (ekranlar, veri modeli, aşamalar orada).

## Çalışma şekli

- Kullanıcı (Engin) Türkçe yazar; yanıtlar, UI metinleri ve kod yorumları Türkçe. Kod isimleri İngilizce.
- Geliştirme ve test kullanıcının Mac'inde, gerçek iPhone'da `flutter run` ile. Kamera simülatörde çalışmaz.
- Her adım kullanıcı onayından sonra commit + push edilir (github.com/enginustun/book-worm). Commit/push öncesi sor.
- Global araç kurmadan ve sistem ayarı değiştirmeden önce sor.
- Aşamalar sırayla, her biri telefonda çalışan bir sürümle biter; sonraki aşamaya onayla geçilir.

## Teknik yığın

- Flutter 3.50 / Dart 3.14, yalnızca iOS hedefi (şimdilik). Material bileşenleri `package:material_ui/material_ui.dart` üzerinden gelir (yeni Flutter düzeni).
- iOS bağımlılıkları Swift Package Manager ile; Podfile yok.
- Kamera: `camera` (`startImageStream`, iOS'ta `ImageFormatGroup.bgra8888`).
- OCR: `google_mlkit_text_recognition` (Latin). SwiftPM kurulumu için:
  - Runner'da `OTHER_LDFLAGS` içinde `-ObjC -all_load` var.
  - `ios/mlkit_bundles/LatinOCRResources.bundle` Copy Bundle Resources'ta. Paket sürümü değişirse `./scripts/download_mlkit_bundles.sh <sürüm>` ile yenile.
- Apple Vision (`ios/Runner/VisionOcrPlugin.swift`, kanal `bookworm/vision_ocr`): metin tanıma, sayfa kenarı bulma, perspektif düzeltme. Dart tarafı `lib/core/ocr/vision_ocr.dart`. Vision'a dil olarak kitap dili verilir (İngilizce kitapta tr vermek "I"yı "İ" yapar).
- OCR sonrası: `ios/Runner/OcrWordFixer.swift` kitap dilinin yazım denetimiyle (UITextChecker) karışan harfleri düzeltir (ber→her, T've→I've). `lib/core/ocr/page_text.dart` satırları paragraflara birleştirir, üst bilgiyi ve sayfa numarasını ayırır; `page_numbering.dart` numarasız sayfaların numarasını sıradan çıkarır (elle girilen numara çapa olur). Ham satırlar `pages.ocr_lines` içinde saklanır; metin kuralları değişince `PageOcrQueue.textVersion` artırılır ve sayfalar görüntü okunmadan yeniden çıkarılır.
- Durum: Riverpod 3 (`lib/core/providers.dart`, ayarlar `lib/core/settings`). Gezinme: go_router (`lib/app/router.dart`, alt menü StatefulShellRoute).
- Veritabanı: Drift (`lib/core/db/database.dart`); şema değişince `dart run build_runner build`. Dosya yolları belgeler klasörüne göre göreli tutulur (`AppFiles`).
- Widget testlerinde Drift gerçek zamanlı çalışır: `pumpAndSettle` yerine testteki `settle()` yardımcısını kullan.
- Sözlük: `assets/dict/en_tr.sqlite` (salt okunur, `sqlite3` paketiyle açılır, `lib/core/dictionary`). `python3 scripts/build_dictionary.py <ham-veri-klasörü>` ile Wiktionary (kaikki.org, İngilizce + Türkçe sürüm) ve Tatoeba'dan üretilir; ham veriler `~/projects/book-worm-dictdata/raw`. Tablolar: entries, forms (çekim → kök ve çekimin sözcük türü; yazım yanlışı, eski ve yöresel biçimler alınmaz), examples, freq (kök → yaygınlık sırası).
- Sesler ve sesli okuma: SpeechPlugin `voices`/`bestVoice` (yüklü en kaliteli ses: Premium > Gelişmiş > standart; Ayarlar > Ses ile seçilir, `Speech.voiceId`), `readAloud` okunan aralığı `onReadRange` ile Dart'a bildirir; okuma ekranında menüyle açılan oynat düğmesi (yanında ses seçimi) sayfa sayfa okur, okunan kelime mavi işaretlenir ve ekrandan taşınca yukarı kaydırılır; düğmelerin altında hız kaydırıcısı, seçim menüsünde "Buradan oku"; kalınan yer ayarlarda `read_aloud_pos_<kitapId>` (sayfaId:konum). Daha doğal ses için Kokoro (cihazda) seçeneği değerlendirildi, Engin isterse.
- Telaffuz alıştırması: `ios/Runner/PronunciationPlugin.swift` (kanal `bookworm/pronounce`, SFSpeechRecognizer, destekliyorsa cihazda; mikrofon ve konuşma tanıma izinleri Info.plist'te). Dart: `core/pronunciation/pronunciation.dart` (`compareSpeech`: kelime düzeyinde en uzun ortak dizi), pencere `features/pronunciation/pronunciation_sheet.dart`; anlam ve cümle pencerelerinden, kartlardan ve seçim menüsünden (mikrofon simgesi) açılır.
- Telaffuz ve iOS sözlüğü: `ios/Runner/SpeechPlugin.swift` (kanal `bookworm/speech`, AVSpeechSynthesizer). Dart tarafı `lib/core/dictionary/speech.dart`.
- Kullanıcı sözlüğü: `user_words` tablosu. Sözlükte olmayan ya da eksik kelimeye kullanıcı anlam ekler (elle ya da Apple Çeviri önerisiyle, `translate` / `prepareTranslation`, iOS 26+). iOS'un kendi sözlüğü (UIReferenceLibraryViewController) yalnızca gösterilebilir, içeriği okunamaz.
- İnternetten anlam: `lib/core/dictionary/online_translate.dart` (MyMemory, anahtarsız; yalnızca kullanıcı "İnternetten bul" deyince, yalnızca kelime gönderilir). "Web'de bak" Tureng'i uygulama içi Safari'de açar.
- Vurgu tek renk (yeşil). Kaydedilen kelimenin altı öğrenme durumuna göre renkli: yeni kırmızı, öğreniyor sarı, öğrendim mavi (`statusColor`).
- Okuma biçimi (kaydırmalı / sayfa sayfa) okuma ekranının üst çubuğundaki düğmeyle değişir (`reader_mode_toggle`); görünüm penceresinde değil.
- Sayfa sayfa modda sayfa yalnız kaydırarak (ya da alt çubuktaki oklarla) çevrilir, dokunmak çubukları açar. `features/reader/page_turn.dart` (`PageTurn`): `PageView` sayfaları yerinde tutar, çevrilen sayfa sol kenarı üstünde okura doğru kalkar (`turnAngle`, sağ kenar parmakla gider; perspektifte kenar önce dışa gittiğinden ilk %12 kalkış yumuşatılır, geri çevirmede zıplamaz), alttaki sayfa kenardan itibaren kırpılır ve gölge düşer.
- Anlamına bakılan kelime okuma ekranında koyu mor zemin üstünde beyaz işaretlenir (`lookedUpColor`, `markedRange`; seviye renkleri bu yüzden mor içermez, C2 bordo); pencere kapanınca 8 sn ya da bir sonraki dokunuşa kadar kalır.
- Okuma ekranında seçim: `page_text_view.dart` içindeki `_ClampingSelectionDelegate`, tutamaç metnin dışına çıkınca seçimin paragraf başına atlamasını önler.
- Etkinlik ve seri: `activity` tablosu (gün başına okuma saniyesi, çalışılan kart; şema v11). Okuma süresi `core/stats/reading_timer.dart` ile sayılır (3 dk dokunulmazsa durur). Seri ve haftalık özet `core/stats/streak.dart`, `features/stats/weekly_summary.dart` (kitaplıktaki alev düğmesi). Kitaplıktaki çubuk okuma ilerlemesi (`watchReadingProgress`).
- Kart türleri: `core/srs/card_type.dart` (kelimeden anlam, anlamdan kelime, boşluk doldurma, dinleme; Ayarlar > Kart türleri). Tür, karta uyanlar arasında tekrar sayısıyla sırayla seçilir.
- Bölüm kelimeleri: `features/chapter_words` (İçindekiler sekmesi ve okuma ekranındaki bölüm çekmecesinden). Sözlükteki `freq` tablosu (Tatoeba'dan yaygınlık sırası) ile ilk 1000 yaygın kök, özel adlar ve kartlardakiler çıkarılır.
- Kaydırmalı deste (`features/cards/swipe_deck.dart`: `SwipeCard`, `FlipCard`): sağa at bildim, sola bilemedim, yalnız yukarı zorlandım (aşağı bir şey yapmaz); cevap görülmeden de atılabilir; dokununca kart döner; düğmeler kartı o yöne uçurur; çalışma ekranında geri al (SM-2 durumu ve günün sayacı geri döner). Kombo ve oturum özeti: `features/cards/study_session.dart` (`StudySession`: bildim komboyu artırır, zorlandım bozmaz, bilemedim sıfırlar; eşikler 3, 5, 10, 20… titreşim; geri alınabilir), sayacın yanında `ComboBadge`; bitişte sayılar, en uzun kombo, süre, öğrenilen kelimeler ve `widgets/confetti.dart` (`ConfettiBurst`). Günlük hedef halkası `widgets/goal_ring.dart` (`GoalRing`; ayar `dailyGoal`, sayı `activity.cardsReviewed`, `cardsOn` / `goalMet` streak.dart'ta): kitaplıktaki alevin çevresinde, haftalık özette (hedef tutan günler işaretli), çalışma ekranının üst çubuğunda (hedef dolunca titreşim ve not) ve oturum özetinde. Plan: "Fikir: Kaydırmalı çalışma kartları" (rozetler ve hızlı tur sonraki aşamalar).
- Kart tekrarı: SM-2 (`lib/core/srs/sm2.dart`), kartta ease / interval / repetitions / lapses / dueAt. Çalışma ekranı `/study` (`features/cards/study_screen.dart`).
- "Kartlara ekle" = öğrenme kartı (`cards` tablosu, satır sınıfı `VocabCard`). Kaydedilen kelimenin aynı kökten bütün biçimleri okuma ekranında altı noktalı çizgiyle gösterilir.
- Hatırlatma: `ios/Runner/ReminderPlugin.swift` (kanal `bookworm/reminder`, UNUserNotificationCenter). `lib/core/reminder/reminder.dart` önümüzdeki 7 günün bildirimlerini o günün kart sayısıyla kurar; uygulama arka plana geçince ve ayar değişince yenilenir.
- Yedek ve dışa aktarma: `lib/core/backup` (zip: `bookworm.sqlite` VACUUM INTO kopyası + `books/` + `lingoworm_backup.json`). Geri yükleme `restore_pending/` klasörüne açılır, `main()` veritabanını açmadan önce uygular. Paylaşım menüsü ve dosya seçici `ios/Runner/FilesPlugin.swift` (kanal `bookworm/files`).
- Kitapta arama: `features/reader/book_search.dart` (sayfa metninde doğrudan arama; FTS5 gerekmedi). Bulunan yer okuma ekranında turuncu işaretlenir.
- Yedek çeviri: `lib/core/dictionary/offline_translate.dart` (google_mlkit_translation, model onayla iner). Akış `features/dictionary/translate_flow.dart`: önce Apple Çeviri, olmazsa ML Kit. Gereken `MLKitTranslate_resource.bundle` ve `MLKitXenoResources.bundle` de `ios/mlkit_bundles` içinde.
- Kart anlamı düzenleme ve çeviri: `features/cards/card_meaning_editor.dart` (çalışma ekranı ve kart ayrıntısından).
- 3B kitaplık (plan: "Fikir: 3B kitaplık görünümü"), 1. aşama: sırt fotoğrafı `books.spinePath` (şema v12; raf yeri `shelf`, `shelfOrder`). Çekim `features/spine/spine_capture.dart` (ham fotoğraf, Vision `detectSpine` ile ince dikdörtgen aranır, `corner_editor.dart` ile dört köşe elle düzeltilir, `cropQuad` dik ve düzeltilmiş kopya yazar). Sırtı olmayan kitaba `widgets/book_spine.dart` kapağın ortalama renginden sırt üretir; `spineWidthRatio` sayfa sayısından kalınlık tahmini.
- 3B kitaplık 2. aşama: `features/book3d/book_box.dart` (altı yüzlü kutu, `Transform` + perspektif; derinlik tamponu olmadığından görünen yüzler normal yönüne göre seçilip uzaktan yakına çizilir; `faceAngles`; sayfa kenarları `PageEdges`), `book3d.dart` (`Book3D`, oranlar kapak ve sırt fotoğrafından; `SpinningBook` sürükle-döndür, savrulma). Kitap ayrıntısının başında kapak kaydırması yerine `SpinningBook(autoSpin: true)`: kendiliğinden döner, tutunca durur, 2,5 sn dokunulmazsa yumuşakça sürer (süre kare zamanıyla sayılır; azaltılmış hareket ayarında dönmez); dokununca "Okumaya başla" gibi kitap açılır. "Okumaya başla / devam et" kitabı önce ön yüzüne çevirir, sonra `/read` rotasına `BookOpening` (kitabın ekrandaki yeri) ile gider: `book3d/book_open_route.dart` kitabı ekrana yaklaştırır, kapağı sırtı üstünde açar, altından okuma ekranı çıkar; geri dönüşte tersine; soldan kaydırarak geri gidilir (kenar 20 px, parmakla kapak kapanır; `_BookOpenRoute`). Başka yerlerden açılan okuma olağan geçişle.
- 3B kitaplık 3. aşama: kitaplıktaki görünüm menüsü (ızgara / liste / raf, `LibraryView.shelf`). `features/bookshelf/shelf_layout.dart` (saf mantık: `arrangeShelves` yeri kayıtlı kitapları raf ve sırasına koyar, yenileri sığdığı ilk rafa; `moveBook`, `withoutEmptyShelves`), `bookshelf_view.dart` (ahşap raflar, sırtlar; basılı tutup sürükle-bırak `LongPressDraggable` / `DragTarget`, yer `saveShelfLayout` ile `books.shelf` / `shelfOrder`). Raf sayısı ayarlarda `shelf_count` (başta 3); üstteki düğmeyle raf eklenir, boş raf kaydırılıp sil düğmesiyle ya da basılı tutularak kaldırılır (`removeShelf`, geri al `insertShelf`). Kapaksız kitaplara `fallbackBookColor`. Raf yüksekliği görünür alanın 1/2,5'i; sırt eni = boy × sırt oranı (`spineAspect`, 3B kitapla aynı sınır). Rafta kitaba dokununca `shelf_book_preview.dart` (`showShelfBook`): kitap rafındaki yerinden öne uçar, `SpinningBook(from: BookFace.spine)` ile sırttan kapağa döner, altta `widgets/book_meta.dart` (`BookMeta`, listedeki ayrıntılar), Kitap detayı ve Okumaya başla düğmeleri (ayrıntılar ekranın altına yaslanır, kitap üstte kalan alanı doldurur); kitaba dokunmak ya da Okumaya başla detaydaki gibi `openBookForReading` ile kitabı açar, önizleme altta kalır; kapanınca sırtı dönük geri uçar. Kitap raftaki açısıyla kalkar ve aynı açıya iner (`showShelfBook(angle:)`); önizlemedeyken yeri boş sayılır, komşuları boşluğa devrilir (`_gapId`, kaydedilmez), geri uçuş başlayınca (`onReturn`) kalkarlar. "Kitap detayı" ise kitabı detaydaki kitabın yerine (`detailBookCenter`) indirip söndürür; detay sayfası `FromShelfPreview` ile kaymadan belirir (`_FadeInRoute`, sonrası olağan geri kaydırma).
- 3B kitaplık 5. aşama (cila): raf menüsü (`shelf_menu`: raf ekle, rafları sırala, raf teması). Temalar `features/bookshelf/shelf_theme.dart` (`ShelfTheme` ceviz / açık meşe / beyaz / koyu, ayar `shelf_theme`; ahşapta damar çizimi). Raf görünümündeyken üst çubuk, alt menü, düğmeler ve menüler rafla kaynaşır: `shelfUiTheme` renkleri tahtadan türetir, alt menü `ShelfWood` (ahşap rengi ve damar), üst çubuk zemin renginde; kitaplık ekranında ve `home_shell.dart`'ta `AnimatedTheme`. Sıralama `sortedLayout` (ada / yazara / eklenme sırasına göre, rafları baştan doldurur, geri alınabilir). Rafın sonunda yer varsa son kitap komşusuna yaslanır; kitap diplerinde ve raf altında gölge. Kitaplar bırakıldıkları yerde durur (şema v14, `books.shelfX`, rafın iç sol kenarından; null ise soldakinin yanına dizilir). `features/bookshelf/shelf_physics.dart` (saf geometri, fizik motoru yok): `settlePositions` (dizme, taşanı içeri itme), `restPoses` (yatma yönü kitapta saklanır, şema v15 `books.shelfLean`: yatık kitap o yana yaslanmayı sürdürür, dayanağı alınınca aynı yana devrilir; dik duranlara her seferinde yeniden bakılır, yanı açıldıysa uygun yana düşer; yalnız yeni bırakılan kitap yön seçer: iki yanı da açıksa yakınlıkla ağırlıklı rastgele (`random`; uzaklık karesiyle ters orantılı), testte en yakın dayanak; komşu ondan uzağa yatıyorsa o yan daha uzak sayılır, kendisine doğru yatan komşunun boşluğuna yatmaz; birbirine doğru yatan gruplar buluşmaz, ağırlığı (`bookWeight` = boy × kalınlık) fazla olan hafifi kendi yönüne iter; belirgin eğimle (taban boşluğu boyun %3ünden fazla) yaslanan grup, bitişik dik kitapları arkalarında boşluk varsa birlikte devirir (blok grubun 4 katından ağırsa direnir); `_leanAngles` kitapları dayanaktan başlayarak sırayla yaslar, her kitabın üst köşesi dayanağın (yan tahta, dik ya da aynı yana yatık komşu) yüzüne değer; yer varsa ve eğim çoksa yan yatar), `freeSpot` (bırakılacak en yakın boş yer). Duruş değişince `_Posed` kitabı hızlanarak devirir, dayanakta hafifçe seker; bırakılan kitap önce bırakıldığı yerden düşer (`_Posed.pending`). Kaydederken bütün kitapların o anki yerleri yazılır (`_settled`). 1. deneme (yalnız görsel devrilme) beğenilmedi. Yığınlar (şema v13, `books.stackedOn` = altındaki kitap): `shelf_layout.dart` `pilesOf`, `liftBook`, `placeBook`, `stackBook` (`ShelfPiles`: en alttaki → üstündekiler; yerleşimde yalnız en alttaki), `saveShelfLayout(layout, piles)`. Sürüklenen kitap rafın üst yarısında bir kitabın ya da yığının üstüne bırakılırsa (yükseklik sığıyorsa) yatar, alt yarısında araya dikilir; yatarken yığının kaplayacağı yer çerçeveyle gösterilir, rafa sığmayan yer kırmızıdır ve bırakılamaz (`_hoverAt`). Raflar dolap gibi: yan tahtalar ve ilk rafın üstünde tavan, raf yana kaymaz; `arrangeShelves` taşan kitapları alt rafa (gerekirse yeni rafa) geçirir. Önizleme için yığından çıkan kitabın üstündekiler boşluğa düşer, kitap dönünce kalkar; yatık kitap sırtı soldan sağa okunur (`_Pile`), aradan alınınca üsttekiler `_Falling` ile sekerek düşer. Sıralama yığınları dağıtır (geri alınca döner). Kitaplık sekmesinin simgesi `widgets/books_icon.dart` (`BooksIcon`).
- Galeriden seç: `PageCamera` deklanşörün solunda (`SystemFiles.pickImage`, FilesPlugin'de PHPicker, izin gerekmez); seçilen fotoğraf çekilmiş gibi aynı işlemden geçer. Tüm çekim ekranlarında (kapak, sırt, sayfa, raf) var.
- Tarama ayarları: çekim hassasiyeti (`ScanSteadiness`), `keepPageImages` kapalıysa fotoğraf OCR'dan sonra silinir (`imagePath` null olur).

- Raftan ekle (raf görünümünde tarama düğmesi, `/shelf-scan`, `features/shelf_scan`): raf fotoğrafında sırtları `ios/Runner/ShelfSpineDetector.swift` bulur (Vision yazıyı her yönde okur, dikey satırlar sırt yazısıdır; sırt kenarı yazı bandı boyunca kesintisiz yatay renk değişimi, yazının içinden geçen çizgi kenar sayılmaz; yazısız dar şerit komşuya katılır; sonra her sırtın sol/sağ kenarı yazı yönünden başlayan ortak eğimle eğik doğru olarak aranır, köşeler `corners` ile Dart'a gider; alt kenar ortak raf çizgisi). Fotoğraf yatıksa (iki yöne de) dikey yazıların ortanca eğiminden açı bulunur, analiz görüntüsü döndürülür, köşeler geri döndürülür. Mac'te denemek: `scripts/shelf_spines/run.sh <foto> <çıktı.jpg>` (yatıklık için fotoğrafı ±5-15° döndürüp dene; Engin'in örnek rafında hepsinde 12-13 sırt). `spine_text.dart` ad/yazar tahmini (yaygın ön adlar `first_names.dart`, yoksa sözlükte olmayan satır yazar; yayınevi ve küçük yazılar atılır), `sameTitle` kitaplıktakileri işaretler. Seçilenler sırt fotoğrafıyla ilk boş rafa ya da yeni rafa, fotoğraftaki sırayla eklenir. Kapağı eksik kitap için önizlemede "Eksikleri tamamla": `/add-book?book=<id>` sihirbazı yalnız eksik adımları gösterir, var olan kitabı günceller.
- Kelime seviyeleri (CEFR): sözlükte `cefr` tablosu (kök → 1 A1 … 6 C2; `scripts/cefr_levels.py`, build_dictionary.py da çağırır; kaynak CEFR-J 1.5 + Octanove C1/C2, ham CSV'ler `book-worm-dictdata/raw`, atıf lisans sayfasında). `Dictionary.levelOf` çekimde kökün seviyesini verir. `core/levels/cefr.dart`: renkler (`cefrColor`), `CefrBadge`, `bookLevelOf` (özel adlar ve sözlükte olmayanlar sayılmaz, listede olmayan sözlük kelimesi C2; kelimelerin %95'ini kapsayan en düşük seviye). Okuma ekranında üst çubukta `ReaderLevelButton` (`reader_level.dart`, ayar `reader_level`, 0 kapalı): seçilen ve üstündeki seviyelerin kelimeleri seviye rengiyle (`PageTextView.wordLevel` / `minLevel`; yalnız İngilizce kitap). Kitabın seviyesi `bookLevelProvider`: detayda çip (dokununca dağılım), `BookMeta`'da rozet.
- Kaydırıp silme her yerde `widgets/swipe_to_delete.dart` (`SwipeToDelete`): sola kaydırınca sağda sil düğmesi belirir, düğmeye basınca silinir; dışarı ya da satıra dokunmak veya geri kaydırmak kapatır. `Dismissible` kullanma.

- Tema ve ruh hali: raf teması (`ShelfTheme`, ayar `shelf_theme`) bütün uygulamanın rengini belirler. `core/theme/app_mood.dart`: `moodScheme` / `moodTheme` (ceviz sıcak koyu, açık meşe sıcak açık, beyaz sade açık, koyu nötr koyu; iOS açık/karanlık ayarına yalnız ilk açılışta bakılır: karanlıkta ceviz, açıkta açık meşe; sonra seçilen raf geçerli), `successColor` / `accentOrange` temaya göre okunaklı ton. Sabit renk yazma, `colorScheme` kullan. Okuma sayfasında `ReaderTheme.auto` ("Rafa uy", varsayılan): `ReaderColors.of(theme, shelf)`. Seçim raf menüsünde ve Ayarlar > Tema'da. Raf görünümünde alt menü ve + düğmesi ahşaptan (`shelfUiTheme`, üst çubuk zemin renginde) (ruh hali temasının üstüne).

## Dil

- Arayüz metinleri `lib/l10n/app_tr.arb` (şablon) ve `app_en.arb` içinde; koda sabit metin yazma, `AppLocalizations.of(context)` kullan. `flutter gen-l10n` ya da `flutter run` kodu üretir.
- Üç ayrı dil ayarı var: arayüz dili (şimdilik cihaz dili), varsayılan kitap dili (en) ve hedef dil (tr). Kitap dili her kitapta ayrı seçilir. Ayrıntı plandaki "9. Dil ayarları" bölümünde.

## Uygulama adı ve ikonu

Görünen ad LingoWorm (`Info.plist` CFBundleDisplayName, `appTitle`). Depo, bundle id (`com.engin.bookworm`) ve Dart paketi (`bookworm`) eski adıyla kalıyor.


Kaynak `assets/icon/app_icon.svg` (köşeler düz, iOS kendisi yuvarlar). `app_icon_1024.png` ondan üretildi; `ios/Runner/Assets.xcassets/AppIcon.appiconset` içindeki tüm boyutlar bu PNG'den, saydamlık olmadan küçültüldü.

## Klasör yapısı

```
lib/
  main.dart            giriş noktası
  app/                 MaterialApp, tema, (ileride) router
  features/<özellik>/  her özellik kendi klasöründe (ekran + mantık)
  core/                veritabanı, dosyalar, ayarlar, OCR, diller
  widgets/             ortak küçük bileşenler
scripts/               yardımcı betikler
```

## Komutlar

```
flutter run                              # bağlı iPhone'da çalıştır, r = hot reload
flutter analyze && flutter test          # her değişiklikten sonra
flutter build ios --debug --no-codesign  # imzasız derleme kontrolü
```

## Aşama durumu

- [x] Aşama 0: proje kurulumu, canlı OCR demo ekranı (sonradan kaldırıldı), kenar bulma denemesi
- [x] Aşama 1: kitaplık ve kitap ekleme
- [x] Aşama 2: toplu sayfa tarama (tek/çift sayfa; sayfa sabit kalınca otomatik çekim, anahtarla kapatılabilir)
- [x] Aşama 3: okuma ekranı (kaydırmalı / sayfa sayfa, görünüm, yer imleri, kalınan yer)
- [x] Aşama 4: içindekiler ve bölümler (otomatik bölüm bulma, bölüm çekmecesi, sayfa yeniden çekme)
- [x] Aşama 5: vurgular (alıntı özelliği istenmedi, çıkarıldı)
- [x] Aşama 6: sözlük ve anlam penceresi (kelimeye kaydetme, aynı kökten kullanımların işaretlenmesi)
- [x] Aşama 7: öğrenme kartları ve cila
- [x] Aşama 8: öğrenmeyi derinleştirme (okuma ilerlemesi ve seri, kart türleri, bölüm öncesi kelime çalışması)
