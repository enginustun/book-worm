#!/bin/sh
# Sayfa fotoğrafı sıkıştırmasını Mac'te dener; kaynağa dokunmaz.
# Kullanım: scripts/compress_image/run.sh sayfa.jpg cikti.jpg
set -e
dir=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
swiftc -O "$dir/../../ios/Runner/PageImageCompressor.swift" "$dir/main.swift" -o "$tmp/compress"
"$tmp/compress" "$1" "$2"
rm -rf "$tmp"
