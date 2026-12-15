#!/usr/bin/env bash
# Fetches the fonts the app uses into assets/fonts.
#
# The app shell uses Plus Jakarta Sans. The frame templates use Instrument
# Serif and Instrument Sans, and the museum presets use the Google Fonts of
# their designs. The font files are not committed (they are binary). This
# script downloads exact files and checks each SHA-256. The Android build runs
# it too, so the APK always carries the fonts.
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

# The museum presets. These are the static instances from the Google Fonts
# CDN, pinned by SHA-256.
GF="https://fonts.gstatic.com/s"

fetch "$GF/newsreader/v26/cY9qfjOCX1hbuyalUrK49dLac06G1ZGsZBtoBCzBDXXD9JVF438weI_wC-ZA.ttf" \
  "$DEST/Newsreader-400.ttf" \
  "af676f91670955c090776d08428e831145a0aad7d366b6a0030b466613659258"
fetch "$GF/dmsans/v17/rP2tp2ywxg089UriI5-g4vlH9VoD8CmcqZG40F9JadbnoEwAopxRSW3z.ttf" \
  "$DEST/DMSans-400.ttf" \
  "75fab8393d951f566ad990897aeeb78e68b16f6e5cf096caed4d78fc52a86f75"
fetch "$GF/inter/v21/UcCO3FwrK3iLTeHuS_nVMrMxCp50SjIw2boKoduKmMEVuI6fAZ9hjQ.ttf" \
  "$DEST/Inter-500.ttf" \
  "6906c67c75ca4ab456b46fa2a06150dcca99db018cccef86fd35183ac74b21e3"
fetch "$GF/geistmono/v6/or3yQ6H-1_WfwkMZI_qYPLs1a-t7PU0AbeE9KK5U5Cw.ttf" \
  "$DEST/GeistMono-400.ttf" \
  "bfd162142d91101521a55f56ef37e8a641ea9f2eb6946fb2df8284a7880fa221"
fetch "$GF/cormorantgaramond/v21/co3umX5slCNuHLi8bLeY9MK7whWMhyjypVO7abI26QOD_s06KnTOjw.ttf" \
  "$DEST/CormorantGaramond-500.ttf" \
  "398fcca9995614ca0785ba3d1af0db6d7c8e345023a8b3958798bb0d1f8bbc63"
fetch "$GF/ibmplexmono/v23/-F6qfjptAgt5VM-kVkqdyU8n3oQIwlBFhw.ttf" \
  "$DEST/IBMPlexMono-300.ttf" \
  "81183c458cbaa9f9792b93623596672d7a0bc4507878aee44aa93b8ac56b496b"
fetch "$GF/spacemono/v17/i7dPIFZifjKcF5UAWdDRYEF8QA.ttf" \
  "$DEST/SpaceMono-400.ttf" \
  "65f62daea53f420619ba3896186677796bdc210886508f4f136a57d4042e0723"
fetch "$GF/spacemono/v17/i7dMIFZifjKcF5UAWdDRaPpZUFWaGw.ttf" \
  "$DEST/SpaceMono-700.ttf" \
  "a4a68815b9f75ea6d34b846d750044cb5b1e13ab37f8da0033871cd95a0e32b9"
fetch "$GF/oswald/v57/TK3_WkUHHAIjg75cFRf3bXL8LICs169vsUZiYA.ttf" \
  "$DEST/Oswald-300.ttf" \
  "bf8b5099d18057d63cc829e6ea03493ca7a85689c2d8a34ea76a952435f21d31"
fetch "$GF/archivo/v25/k3k6o8UDI-1M0wlSV9XAw6lQkqWY8Q82sJaRE-NWIDdgffTTNDNZ9xds.ttf" \
  "$DEST/Archivo-400.ttf" \
  "40a9b9d99b3aae9a80a06e3f0c63e5392a0e969b6faccbd6f5e51ba3ce756209"
fetch "$GF/jetbrainsmono/v24/tDbY2o-flEEny0FZhsfKu5WU4zr3E_BX0PnT8RD8yKxTOlOQ.ttf" \
  "$DEST/JetBrainsMono-400.ttf" \
  "a187c78346862e42584d87a3b9d681b4f76860e8ccf0227ac970b1ccdc9df25c"

# The licence text of each new family.
fetch "$BASE/newsreader/OFL.txt" "$DEST/NEWSREADER-LICENSE.txt" \
  "fdfad38143ec470553cae82a1e45320bdd1b9ec70415d37bd0171051d8a4ded8"
fetch "$BASE/dmsans/OFL.txt" "$DEST/DMSANS-LICENSE.txt" \
  "9af36190332437f5ecd09974de43c1f7c77a310a996cdd8ceb25628b458840e1"
fetch "$BASE/inter/OFL.txt" "$DEST/INTER-LICENSE.txt" \
  "5b9321a4298cfeb6b34354164a1c3afc3db114569984c502b9b35d988fd58c57"
fetch "$BASE/geistmono/OFL.txt" "$DEST/GEISTMONO-LICENSE.txt" \
  "1781d2806a07d91c4edf4740b88449fab7d0eadad53f7c351b94cd4d4eb8c00f"
fetch "$BASE/cormorantgaramond/OFL.txt" "$DEST/CORMORANTGARAMOND-LICENSE.txt" \
  "60700d351cac4650c51f3f9db318d2a420f8b45052dba2715eb5fec41f0f6956"
fetch "$BASE/ibmplexmono/OFL.txt" "$DEST/IBMPLEXMONO-LICENSE.txt" \
  "7e6b2818edbd8f6a01ae80641cc8f16a51080d08fb4e532be3a0b6f74adb07da"
fetch "$BASE/spacemono/OFL.txt" "$DEST/SPACEMONO-LICENSE.txt" \
  "8e4ee42b2553e1e01504e61cb0d46d148cd8c9e5eacaa3622a7df2d4f2955b9f"
fetch "$BASE/oswald/OFL.txt" "$DEST/OSWALD-LICENSE.txt" \
  "0fd731a904b729a4e02eaf5e8ebd06783edd9abe400e8882760160230675b652"
fetch "$BASE/archivo/OFL.txt" "$DEST/ARCHIVO-LICENSE.txt" \
  "108b4e57c9c796d3d38d0428ca7ee39de47ad93187302718d9b2d8864b9b716b"
fetch "$BASE/jetbrainsmono/OFL.txt" "$DEST/JETBRAINSMONO-LICENSE.txt" \
  "b2fe5e8987594e9ffd1d2ca52a2f5d73eb8335243893c5d6254b5ad69269591d"

# The handwritten note: an upright pen hand for the caption and a thin script
# for the signature.
fetch "$BASE/indieflower/IndieFlower-Regular.ttf" \
  "$DEST/IndieFlower-Regular.ttf" \
  "ccc94b22b156e9c5dfe50fd051f01b097600b252c24473e624bb43a143140a94"
fetch "$BASE/sacramento/Sacramento-Regular.ttf" \
  "$DEST/Sacramento-Regular.ttf" \
  "9341fda10adbfeb7efc94302b34507a3e227d7e7f5c432df3f5ac8753ff73d24"
fetch "$BASE/indieflower/OFL.txt" "$DEST/INDIE-FLOWER-LICENSE.txt" \
  "d9cdb075679d15a99bab2a8541b9c4fdc71347502111fbe9affd1d462219d96b"
fetch "$BASE/sacramento/OFL.txt" "$DEST/SACRAMENTO-LICENSE.txt" \
  "2e2cb5a98da665f2ab82a9fd01fb18c2337f845761b0c163f690ed65f3b94677"

echo "Fonts ready."
