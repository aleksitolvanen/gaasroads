#!/bin/bash
set -e

SRC="Builds"
OUT="Builds/zip"

mkdir -p "$OUT"
cp "$SRC/GaasRoads.html" "$SRC/index.html"
cp web/GaasRoads.page.js web/GaasRoads.song.mp3 web/GaasRoads.webmanifest web/GaasRoads.icon-*.png "$SRC/"

cd "$SRC"
zip -r "zip/gaasroads-web.zip" \
    index.html \
    GaasRoads.* \
    -x "zip/*"

echo "Created $OUT/gaasroads-web.zip"
