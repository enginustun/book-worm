# BookWorm

Basılı kitapları kamerayla tarayıp telefonda okumak için offline iOS uygulaması (Flutter).

## Kurulum

```
flutter pub get
./scripts/download_mlkit_bundles.sh   # ML Kit OCR modeli (repoda da var)
open ios/Runner.xcworkspace           # Signing & Capabilities > Team: kendi Apple ID'n
flutter run                           # bağlı iPhone'da
```
