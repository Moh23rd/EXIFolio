<p align="center">
  <img src="preview/icon/icon-master-1024.png" width="96" alt="EXIFolio app icon">
</p>

<h1 align="center">EXIFolio</h1>

<p align="center">
  <strong>Put the story behind the photo.</strong><br>
  Turn a phone photo into a paper frame, with the camera, lens, settings, date
  and place set in type.
</p>

<p align="center">
  <a href="https://github.com/Moh23rd/EXIFolio/actions/workflows/android.yml"><img src="https://github.com/Moh23rd/EXIFolio/actions/workflows/android.yml/badge.svg?branch=main" alt="Android APK build"></a>
  <img src="https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white" alt="Flutter 3.50">
  <img src="https://img.shields.io/badge/Android-7.0%2B-3DDC84?logo=android&logoColor=white" alt="Android 7.0 or newer">
  <img src="https://img.shields.io/badge/photos-on%20the%20phone-2E7D32" alt="Photos stay on the phone">
</p>

---

EXIFolio is an Android photo-frame app. Choose a photo; the app reads its EXIF
data and sets the photo in a paper frame, with the camera, lens, exposure, date
and place set in type. Edit the words, choose a paper colour, a blur or the
photo's own palette, pick a shape, then save the frame in the photo's own
format.

It is also a clean-copy tool. **Remove photo data** saves a copy of any photo
with no camera, date, place or other hidden data. Only pixels stay, so the copy
is safe to share.

Everything runs on the phone. There is no account, no server, no ad and no
analytics. Your photos never leave the device.

## See it

| Home | The editor | The Colour panel |
|:---:|:---:|:---:|
| <img src="docs/screenshots/home.webp" width="250" alt="The home screen in dark mode"> | <img src="docs/screenshots/editor.webp" width="250" alt="The editor with the Paper design in dark mode"> | <img src="docs/screenshots/colour.webp" width="250" alt="The Colour panel with Blur at 55%"> |

## The sixteen designs

One photo, one caption, sixteen settings. Pick a design, then change the paper,
the shape and the words.

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/frames/paper.webp" width="170" alt="Paper design"><br><strong>Paper</strong><br><sub>Warm card, short rule.</sub></td>
    <td align="center"><img src="docs/screenshots/frames/gallery.webp" width="170" alt="Gallery design"><br><strong>Gallery</strong><br><sub>White mount, cut mat.</sub></td>
    <td align="center"><img src="docs/screenshots/frames/polaroid.webp" width="170" alt="Polaroid design"><br><strong>Polaroid</strong><br><sub>Instant print, deep lip.</sub></td>
    <td align="center"><img src="docs/screenshots/frames/instax.webp" width="170" alt="Instax design"><br><strong>Instax</strong><br><sub>Small square, round edge.</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/frames/editorial.webp" width="170" alt="Editorial design"><br><strong>Editorial</strong><br><sub>Full-bleed photo, wide serif.</sub></td>
    <td align="center"><img src="docs/screenshots/frames/phone.webp" width="170" alt="Phone design"><br><strong>Phone</strong><br><sub>Near full frame, dark band.</sub></td>
    <td align="center"><img src="docs/screenshots/frames/haze.webp" width="170" alt="Haze design"><br><strong>Haze</strong><br><sub>Blurred border, hairline edge.</sub></td>
    <td align="center"><img src="docs/screenshots/frames/journal.webp" width="170" alt="One Day design"><br><strong>One Day</strong><br><sub>Wide blur, header and footer.</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/frames/four.webp" width="170" alt="Four design"><br><strong>Four</strong><br><sub>Four photos, blurred page.</sub></td>
    <td align="center"><img src="docs/screenshots/frames/optical-mat.webp" width="170" alt="Optical Mat design"><br><strong>Optical Mat</strong><br><sub>Warm mat, floated hairline.</sub></td>
    <td align="center"><img src="docs/screenshots/frames/wall-placard.webp" width="170" alt="Wall Placard design"><br><strong>Wall Placard</strong><br><sub>Alabaster page, three lines.</sub></td>
    <td align="center"><img src="docs/screenshots/frames/monograph.webp" width="170" alt="Monograph design"><br><strong>Monograph</strong><br><sub>Serif and mono row.</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/frames/obsidian-loupe.webp" width="170" alt="Obsidian Loupe design"><br><strong>Obsidian Loupe</strong><br><sub>Charcoal page, white keyline.</sub></td>
    <td align="center"><img src="docs/screenshots/frames/proof-sheet.webp" width="170" alt="Proof Sheet design"><br><strong>Proof Sheet</strong><br><sub>Archival paper, tabular strip.</sub></td>
    <td align="center"><img src="docs/screenshots/frames/ambient-glass.webp" width="170" alt="Ambient Glass design"><br><strong>Ambient Glass</strong><br><sub>Heavy blur, white keyline.</sub></td>
    <td align="center"><img src="docs/screenshots/frames/adaptive.webp" width="170" alt="Adaptive design"><br><strong>Adaptive</strong><br><sub>Full-bleed, palette strip.</sub></td>
  </tr>
</table>

The previews use a real photograph of Val d’Orcia, Italy. See the [photo credit](#photo-credit).

## Photo credit

The gallery photo is [Landscape in Val d’Orcia](https://commons.wikimedia.org/wiki/File:Landscape_in_Val_d%27Orcia.jpg) by [Salvatore Gerace](https://www.flickr.com/photos/salvatore_gerace/), used under [CC BY 2.0](https://creativecommons.org/licenses/by/2.0/). The photo shows Val d’Orcia, near San Quirico d’Orcia, Italy. Some previews use a crop of it.

## From photo to frame

1. **Choose a photo.** The app reads the file on the phone: the camera, the
   lens, the exposure, the date and the GPS.
2. **Make it yours.** Pick one of sixteen designs. Change the paper, the shape,
   the words and the caption position. The frame shows every change at once.
3. **Save it.** The frame is saved at the photo's own pixels, in the photo's
   own format, capped at 5000 px on the long edge and 28 million pixels.

## What you can do

| Feature | What it does |
| --- | --- |
| **Sixteen designs** | From a warm paper card to a museum wall. See the gallery above. |
| **Paper** | Hue, saturation and lightness sliders, a row of paper colours, a **Blur** of the photo, or an **Adaptive** page colour and five swatches read from the photo. The ink follows a dark paper so the words stay readable. |
| **Shape** | Auto, 1:1, 4:5, 3:2 or 9:16. The frame grows around the photo, so no part of it is lost. The extra space takes the paper or the blur. |
| **Preview** | In portrait the frame stays above the controls. On a landscape screen 560 px wide or more, it sits beside them. The full-preview button shows it on a dark page. |
| **Words** | Edit the headline, the caption, the date, the place and the GPS coordinates. Add a signature and a free text box. The **Details** screen edits the metadata by hand. |
| **Caption** | Left, centre or right. |
| **Guide** | Nine short steps explain the home page, the editor tabs, favourites and the bottom bar on first run. Settings can run the tour again. |
| **Look** | System, Light or Dark. The shell is black and white in both looks: black on white, or white on black. The wordmark rule is the one spot of colour. The choice is saved. |
| **Save** | JPEG, PNG, WebP, GIF or HEIC, at the photo's own pixels. HEIC uses the phone's HEIF encoder when it has one; otherwise the app saves a JPEG and says so. |
| **Privacy** | Your photos never leave the phone. |
| **Remove photo data** | Save a clean copy of any photo with no EXIF, XMP, comment, colour profile or any other hidden data. Only pixels stay. The original is not changed. |

## Get the APK

The newest signed APK is on the [Releases page](https://github.com/Moh23rd/EXIFolio/releases/latest)
as `EXIFolio.apk`. It installs on any supported phone.

The **Android APK** workflow also builds split APKs on every push to `main`.
You can also start it by hand with **Run workflow**.

1. Open the **Actions** tab and the newest **Android APK** run on `main`.
2. Open the run and download **exifframe-release-apk** from **Artifacts**.
   The download is a `.zip` file.
3. Unzip it. On almost every phone, install
   `app-arm64-v8a-release.apk`. A 32-bit phone needs
   `app-armeabi-v7a-release.apk`. The x86_64 file is for emulators only.
   Each APK holds one processor type, so it is much smaller than one APK for
   every phone.

### Install it

1. Copy the APK you need to the phone, or download it on the phone. A local
   `flutter build apk` makes one `app-release.apk` for all processors.
2. Open the file. Android asks to allow installs from that app (Files, Chrome,
   or Drive). Allow it for this one app.
3. Tap **Install**, then **Open**.

The APK is signed with the Frames release key. Android may warn that the app
comes from an unknown developer when you install it from a file. That warning
is expected. Play Protect may also ask to scan the file.

The release key is stable, so a newer APK installs over an older one. The old
debug-signed APK needs one uninstall before the first release-key install.
Your saved photos stay in the gallery. The brightness setting and the guide
flag are app data; an uninstall removes them.

## Update it in the app

The app checks the newest public GitHub release when it starts. If the
release is newer, a small popup offers the update. **Settings → Updates → Check
now** does the same check by hand.

Tap **Update**. The app downloads the release APK and gives it to the Android
installer. Android asks once to allow installs from EXIFolio (**Settings →
Apps → EXIFolio → Install unknown apps**). The app waits on that screen. When
you turn the switch on and come back, the download starts by itself, so you do
not check or tap again. After that, each update needs only the **Install** tap.
Android does not let a sideloaded app install a file in silence: that needs
Google Play or a phone managed by an organisation.

A new release needs a version bump in `pubspec.yaml` and `lib/app_info.dart`.
The workflow then publishes `EXIFolio.apk` as the latest release. The
repository must stay public: the app reads the release feed without a token.
That is why the update feature only works while the repo is public.

## Remove photo data

Open **Remove photo data** on the home page. Choose a photo, then tap **Save
clean copy**. The app writes a new file from the pixels only. Camera, lens,
date, place, maker notes, thumbnails, XMP, comments and colour profiles cannot
survive. A JPEG becomes a high quality JPEG; a PNG stays a PNG. A photo longer
than 6000 px on its long edge is scaled to fit. The original file in the
gallery is not changed.

## Run it from source

```sh
bash tool/fetch_fonts.sh   # one time: fetch the fonts
flutter pub get
flutter run                # a connected phone or emulator
flutter build apk          # build/app/outputs/flutter-apk/app-release.apk
```

Flutter 3.50.2, Dart 3.14, and Android 7.0 (API 24) and newer.

The fonts are binary, so they are not in the repository. `tool/fetch_fonts.sh`
downloads them from a pinned Google Fonts commit and checks each SHA-256. The
Android workflow runs the same script.

## How it is built

The preview and the export use the same `FrameComposition`, so what you see is
what you get: the colour, the blur, the adaptive palette, the shape and the
caption position. The export draws that composition at the photo's native
pixels, with the caps above.

| Part | What it does |
| --- | --- |
| `lib/frames/` | The design model, the paper, the palette, the caption and the shared layout and painter. |
| `lib/services/` | EXIF, place names, decoding, HEIC, the exporter, the photo picker and the cache sweep. |
| `lib/screens/` | Home, editor, settings, details, shape and splash. |
| `lib/widgets/` | The frame preview, panels, bars, buttons, routes and the wordmark. |
| `lib/theme/` | Palettes, type styles and the corner language. |
| `android/` | The HEIF encoder and the glass corner radius of the phone. |

### Memory and storage

- The photo is decoded from its file, not from a copy held in memory. The
  metadata is read in small pieces at the offsets the file names.
- The preview is 1600 px. The blur paper is one shared 160 px blurred copy,
  which takes about 100 KB and one draw.
- The export keeps a 12 MP photo at full size. A larger photo is decoded at
  most at 5000 px on the long edge, and the saved frame is kept under 28
  million pixels, so a 48 MP photo does not fill the memory of a small phone.
- The photo picker copies a chosen photo into the app cache. The editor keeps
  that copy only while it is open, because another save needs it. It deletes
  the copy when it closes, and a start-up sweep removes every leftover copy,
  even one from a recent crash.
- The release build makes one small APK per processor type, not one large APK
  for all of them.

The release APK is signed with the Frames release key. The key and its
passwords are not in the source; the CI reads them from the repository secrets.
See [SIGNING.md](SIGNING.md) to make, use or back up the key.

## Checks

- `flutter analyze` reports no issues.
- `flutter test` runs the unit and widget suite.
- The **Android APK** workflow runs the suite, an emulator blur and export
  test, then builds the signed release APKs.
- The **Android low RAM** workflow opens the editor on a 2 GB emulator with a
  12 MP photo, chooses **Blur**, exports to the gallery, and writes the memory
  peak next to the photo.

Run the low-RAM check by hand on a connected phone:

```sh
flutter test integration_test/low_ram_test.dart -d <device>
adb shell run-as app.exifframe cat cache/memory_report.txt
```

The test writes a 4000x3000 JPEG when no `PHOTO` path is given. It writes that
photo and the report in the app cache, so the command above reads the report.
To use your own photo, add `--dart-define=PHOTO=<path on the phone>`; the test
writes the report next to that photo. With the default path
`/data/user/0/app.exifframe/files/photo12mp.jpg`, the report is
`files/memory_report.txt`.

## Add a frame design

Add one `const FrameTemplate` in `lib/frames/templates.dart` and put it in
`frameTemplates`. The model holds the paper colour, borders, caption position,
type sizes, photo radius and an ornament (a mat line or a rule). The editor
strip and the exporter pick it up with no other change.

## Known limits

- EXIF comes from the file. If a chat app, a screenshot or a social network
  removed the metadata, there is nothing to read. Use the original file. The
  details screen lets you type the words in by hand.
- Android can hide GPS location from apps that do not hold media location
  access, so the place line is optional. Coordinates show when the file has
  them. The place name comes from the Android geocoder; it needs a network
  connection on most phones, and it can return nothing.
- PNG, WebP, GIF and JPEG files open on every supported phone. HEIC files use
  the phone's image decoder; the app has no HEIC decoder of its own, so a phone
  that cannot decode HEIF cannot open them. PNG, WebP, GIF and JPEG keep their
  format with a pure Dart encoder. HEIC keeps its format only when the phone
  has a HEIF encoder; otherwise the saved file is a JPEG.
- The launcher icon is a black rounded tile with a white print card, a black
  photo window and one short caption dash. The adaptive icon uses the same
  shape.
- The brightness is saved. The template, paper and words last while the editor
  is open.
- Keep the signing key and its passwords safe; see [SIGNING.md](SIGNING.md).

## Design tools

The tools draw the real widgets to PNG files for design review:

```sh
flutter test tool/capture_screens_test.dart   # preview/screens/
flutter test tool/render_templates_test.dart  # preview/templates/
flutter test tool/render_icon_test.dart       # preview/icon/
flutter test tool/render_quad_test.dart
flutter test tool/preset_proofs_test.dart
```

The template tool reads the gallery photo from
`/tmp/exifsample/val-dorcia.jpg`. The other design tools use their own sample
photos. The fonts come from `assets/fonts`. The icon tool draws the mark and
the launcher mipmaps; `dart run tool/make_icon.dart` writes the Android files.
These are tools, not part of the app or the workflow. The screen and template
renders in `preview/screens/` and `preview/templates/` are local and are not
committed. The icon proofs in `preview/icon/` are committed; the README shows
the master. The design gallery in `docs/screenshots/frames/` is a copy of
these renders.

## Fonts

The app shell uses Plus Jakarta Sans by Tokotype, under the SIL Open Font
License.

The frame designs use Instrument Serif and Instrument Sans, plus the other
open fonts in `assets/fonts`. `tool/fetch_fonts.sh` fetches the exact files and
their licence texts.

---

<p align="center"><em>A photo is the story. The frame is the setting.</em><br>
Version 1.0.0 (8).</p>
