#!/bin/sh
# Raf sırtı bulucuyu Mac'te bir fotoğrafla dener; sırtları çizer.
# Kullanım: scripts/shelf_spines/run.sh raf.jpg cikti.jpg
# Yatık çekimleri denemek için fotoğrafı her iki yöne döndürüp ayrı ayrı ver.
set -e
dir=$(cd "$(dirname "$0")" && pwd)
out=$(mktemp -d)/shelf_spines
swiftc -O "$dir/../../ios/Runner/ShelfSpineDetector.swift" "$dir/main.swift" -o "$out"
"$out" "$1" "$2"
