#!/usr/bin/env bash
# Fetches the fonts the app uses into assets/fonts.
#
# The app shell uses Plus Jakarta Sans. The frame templates use Instrument
# Serif and Instrument Sans. The font files are not committed (they are
# binary). This script downloads exact files and checks each SHA-256. The
# Android build runs it too, so the APK always carries the fonts.
#
# Usage: bash tool/fetch_fonts.sh
set -euo pipefail

cd "$(dirname "$0")/.."

BASE="https://raw.githubusercontent.com/google/fonts/a313704ad294d2cf73bba5b12a3ce91464d1e520/ofl"
DEST="assets/fonts"
mkdir -p "$DEST"

JAKARTA="$BASE/plusjakartasans"

hash_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | cut -d' ' -f1
  else
    shasum -a 256 "$1" | cut -d' ' -f1
  fi
}

fetch() {
  local url="$1" out="$2" expected="$3"
  if [ -f "$out" ] && [ "$(hash_of "$out")" = "$expected" ]; then
    echo "ok   $out"
    return
  fi
  echo "get  $out"
  curl -fsSL --retry 3 "$url" -o "$out"
  local actual
  actual="$(hash_of "$out")"
  if [ "$actual" != "$expected" ]; then
    echo "checksum mismatch for $out" >&2
    echo "  expected $expected" >&2
    echo "  actual   $actual" >&2
    rm -f "$out"
    exit 1
  fi
}

fetch "$JAKARTA/PlusJakartaSans%5Bwght%5D.ttf" \
  "$DEST/PlusJakartaSans.ttf" \
  "89b3fb38aa0d275d7a731d0d817a4f1622b316b4d7fbdedcf02ee9099ff68bc8"
fetch "$JAKARTA/PlusJakartaSans-Italic%5Bwght%5D.ttf" \
  "$DEST/PlusJakartaSans-Italic.ttf" \
  "9529eb888668b6a3c6dd75b6341a2fc5263fb6c9e788822e6117c29dd9e8b115"
fetch "$JAKARTA/OFL.txt" \
  "$DEST/PLUSJAKARTA-LICENSE.txt" \
  "995c7199cab65954f545996326755daee7b63cc6b42b06c13da1f9502ab08a99"

fetch "$BASE/instrumentserif/InstrumentSerif-Regular.ttf" \
  "$DEST/InstrumentSerif-Regular.ttf" \
  "498efd461f6ddfcb7a111bf9a565709d2085d48201d501ead960d93e84ffbb88"
fetch "$BASE/instrumentserif/InstrumentSerif-Italic.ttf" \
  "$DEST/InstrumentSerif-Italic.ttf" \
  "08939b8bdf534afec24ae0ef5e03f948940cd9a8fe08e7fecbad040e62327385"
fetch "$BASE/instrumentsans/InstrumentSans%5Bwdth%2Cwght%5D.ttf" \
  "$DEST/InstrumentSans.ttf" \
  "b24f1812584816958afcf22e22d08e44318c5e51651e25d2438efdde389b33b1"
fetch "$BASE/instrumentserif/OFL.txt" \
  "$DEST/OFL.txt" \
  "129ed7618959716959f2941fdd5b49e0ad6e6c1d78726761786a00253d865521"

echo "Fonts ready."
