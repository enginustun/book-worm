#!/bin/bash
# ML Kit OCR model paketini (LatinOCRResources.bundle) indirir.
# SwiftPM bu dosyayı uygulamaya kendisi koyamadığı için elle eklenir.
# Klon sonrası bir kez çalıştır:  ./scripts/download_mlkit_bundles.sh
set -e
VERSION="${1:-9.0.3}"   # google_mlkit_text_recognition'in kullandığı sürümle aynı olmalı
BASE_URL="https://github.com/d-date/google-mlkit-swiftpm/releases/download/${VERSION}"
DEST_DIR="$(cd "$(dirname "$0")/.." && pwd)/ios/mlkit_bundles"
mkdir -p "$DEST_DIR"
for BUNDLE in LatinOCRResources.bundle; do
  TMP="$(mktemp -d)"
  curl -fL -o "$TMP/$BUNDLE.zip" "$BASE_URL/$BUNDLE.zip"
  rm -rf "$DEST_DIR/$BUNDLE"
  unzip -q -o "$TMP/$BUNDLE.zip" -d "$DEST_DIR"
  rm -rf "$TMP"
done
ls -1 "$DEST_DIR"
