#!/usr/bin/env bash
# Fetches the fonts the app uses into assets/fonts.
#
# The app shell uses Inter. The frame templates use Instrument Serif and
# Instrument Sans. The font files are not committed (they are binary). This
# script downloads exact files and checks each SHA-256. The Android build runs
# it too, so the APK always carries the fonts.
#
# Usage: bash tool/fetch_fonts.sh
set -euo pipefail

cd "$(dirname "$0")/.."

BASE="https://raw.githubusercontent.com/google/fonts/a313704ad294d2cf73bba5b12a3ce91464d1e520/ofl"
DEST="assets/fonts"
mkdir -p "$DEST"

INTER_VERSION="4.1"
INTER_URL="https://github.com/rsms/inter/releases/download/v${INTER_VERSION}/Inter-${INTER_VERSION}.zip"
INTER_ZIP="${TMPDIR:-/tmp}/Inter-${INTER_VERSION}.zip"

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

# The Inter release carries the static files in one zip.
fetch_inter() {
  local member="$1" out="$2" expected="$3"
  if [ -f "$out" ] && [ "$(hash_of "$out")" = "$expected" ]; then
    echo "ok   $out"
    return
  fi
  if ! command -v unzip >/dev/null 2>&1; then
    echo "unzip is needed to fetch Inter" >&2
    exit 1
  fi
  if [ ! -f "$INTER_ZIP" ]; then
    echo "get  Inter $INTER_VERSION"
    curl -fsSL --retry 3 "$INTER_URL" -o "$INTER_ZIP"
  fi
  unzip -p "$INTER_ZIP" "$member" > "$out"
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

fetch_inter "extras/ttf/Inter-Regular.ttf" \
  "$DEST/Inter-Regular.ttf" \
  "40d692fce188e4471e2b3cba937be967878f631ad3ebbbdcd587687c7ebe0c82"
fetch_inter "extras/ttf/Inter-Medium.ttf" \
  "$DEST/Inter-Medium.ttf" \
  "97ad806f526e41546d46365bb3a393145f75b7b1568913db74549ad8b8dba872"
fetch_inter "extras/ttf/Inter-Italic.ttf" \
  "$DEST/Inter-Italic.ttf" \
  "bbc051dd204b5019a1aa0bc0ae2aa8a05ab13e7a3f979fa357631dc7feb6833a"
fetch_inter "LICENSE.txt" \
  "$DEST/INTER-LICENSE.txt" \
  "262481e844521b326f5ecd053e59b98c8b2da78c8ee1bdbb6e8174305e54935a"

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
