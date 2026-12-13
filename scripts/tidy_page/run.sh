#!/bin/sh
# Sayfa düzenlemeyi (kırpma, düzleştirme, kâğıt rengi tuval) Mac'te dener.
# Aynı kitabın fotoğrafları tarama sırasıyla verilir; kaynağa dokunmaz.
# Kullanım: scripts/tidy_page/run.sh cikti_klasoru sayfa1.jpg sayfa2.jpg ...
set -e
dir=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
mkdir -p "$1"
swiftc -O "$dir/../../ios/Runner/PageTidier.swift" "$dir/../../ios/Runner/PageImageCompressor.swift" "$dir/main.swift" -o "$tmp/tidy"
dart run "$dir/tidy.dart" "$tmp/tidy" "$@"
rm -rf "$tmp"
