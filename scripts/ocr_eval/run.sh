#!/bin/sh
# Sayfa OCR'ını Mac'te dener: her fotoğraf için Vision'ın eski (ilk aday)
# ve yeni (10 aday arasından seçim) okumasını JSON olarak yazar.
# Kullanım: scripts/ocr_eval/run.sh <dil, ör. en-US> <çıktı klasörü> foto1.jpg foto2.jpg ...
set -e
dir=$(cd "$(dirname "$0")" && pwd)
bin=$(mktemp -d)/ocr_eval
swiftc -O "$dir/../../ios/Runner/OcrWordFixer.swift" "$dir/mac_shim.swift" "$dir/main.swift" -o "$bin"
"$bin" "$@"
