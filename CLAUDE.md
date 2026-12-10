# BookWorm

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
- Planlanan: Riverpod (durum), go_router (gezinme), Drift + FTS5 (veritabanı), flutter_tts (telaffuz), google_mlkit_translator (yedek çeviri).

## Dil

- Arayüz metinleri `lib/l10n/app_tr.arb` (şablon) ve `app_en.arb` içinde; koda sabit metin yazma, `AppLocalizations.of(context)` kullan. `flutter gen-l10n` ya da `flutter run` kodu üretir.
- Üç ayrı dil ayarı var: arayüz dili (şimdilik cihaz dili), varsayılan kitap dili (en) ve hedef dil (tr). Kitap dili her kitapta ayrı seçilir. Ayrıntı plandaki "9. Dil ayarları" bölümünde.

## Uygulama ikonu

Kaynak `assets/icon/app_icon.svg` (köşeler düz, iOS kendisi yuvarlar). `app_icon_1024.png` ondan üretildi; `ios/Runner/Assets.xcassets/AppIcon.appiconset` içindeki tüm boyutlar bu PNG'den, saydamlık olmadan küçültüldü.

## Klasör yapısı

```
lib/
  main.dart            giriş noktası
  app/                 MaterialApp, tema, (ileride) router
  features/<özellik>/  her özellik kendi klasöründe (ekran + mantık)
  core/                (ileride) veritabanı, servisler, ortak yardımcılar
scripts/               yardımcı betikler
```

## Komutlar

```
flutter run                              # bağlı iPhone'da çalıştır, r = hot reload
flutter analyze && flutter test          # her değişiklikten sonra
flutter build ios --debug --no-codesign  # imzasız derleme kontrolü
```

## Aşama durumu

- [ ] Aşama 0: proje kurulumu, canlı OCR demo ekranı (`features/ocr_demo`), kenar bulma denemesi
- [ ] Aşama 1: kitaplık ve kitap ekleme
- [ ] Aşama 2: toplu sayfa tarama
- [ ] Aşama 3: okuma ekranı
- [ ] Aşama 4: içindekiler ve bölümler
- [ ] Aşama 5: vurgular ve alıntılar
- [ ] Aşama 6: sözlük ve anlam penceresi
- [ ] Aşama 7: öğrenme kartları ve cila
