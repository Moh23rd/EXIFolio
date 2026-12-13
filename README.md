# EXIFolio

EXIFolio is an Android photo-frame app. Pick a photo; the app reads its EXIF
data and sets the photo in a paper frame with the camera, lens, settings, date
and place in type. Edit the words, choose a paper colour, a blur or the photo's
own palette, pick a shape, then save the frame in the photo's own format.

Everything runs on the phone. There is no account, no server, no ad and no
analytics.

Version 0.5.0 (5).

## What it does

- **Sixteen frame designs**: **Paper** (warm card, short rule, serif place
  line), **Gallery** (white mount, cut mat line), **Polaroid** (instant print,
  deep bottom lip), **Instax** (small square, rounded photo edge), **Editorial**
  (edge-to-edge photo, wide serif caption), **Phone** (near full frame, dark
  settings band), **Haze** (blurred border, hairline print edge), **One Day**
  (wide blur margin, header and footer), **Four** (four photos on a blurred
  page), **Optical Mat** (warm rag mat, floated hairline), **Wall Placard**
  (alabaster page, three-line placard), **Monograph** (warm paper, serif and
  mono row), **Obsidian Loupe** (charcoal page, white keyline), **Proof Sheet**
  (archival paper, tabular strip), **Ambient Glass** (heavy photo blur, white
  keyline) and **Adaptive** (full-bleed photo, colour strip and palette from the
  photo).
- **Paper**: hue, saturation and lightness sliders, a row of paper colours,
  **Blur** (a soft copy of the photo) or **Adaptive** (a page colour and five
  swatches read from the photo). The caption ink follows a dark paper so the
  words stay readable.
- **Shape**: Auto, 1:1, 4:5, 3:2 or 9:16. The frame grows around the photo, so
  no part of it is lost. The extra space uses the paper or the blur.
- **Large preview**: in portrait the frame stays above the controls. On a
  landscape screen 560 px wide or more, it sits beside them. The full-preview
  button shows it on a dark page.
- **Caption alignment**: left, centre or right.
- **Editable words**: edit the headline, the caption, the date, the place and
  the GPS coordinates. Add a signature and a free text box. The **Details**
  screen edits the metadata by hand.
- **First-run guide**: eight short steps explain the home page, the editor tabs
  and the bottom bar. Settings can run the tour again.
- **Save**: the frame is saved at the photo's own pixels, capped at 5000 px on
  the long edge and 28 million pixels. A 12 MP photo keeps its size; a 48 MP
  photo is scaled down. The saved file keeps the source format: JPEG, PNG,
  WebP, GIF or HEIC. HEIC uses the phone's HEIF encoder when it has one;
  otherwise the app saves a JPEG and says so.
- **Appearance**: System, Light or Dark. The shell is black and white in both
  looks: black on white, or white on black. The wordmark rule is the one spot
  of colour. The choice is saved. The controls use one rounded corner shape,
  and the radius follows the glass corner of the phone.
- **Privacy**: your photos never leave the phone.

## Get the APK from GitHub Actions

1. Open the **Actions** tab of this repository.
2. Open the newest **Android APK** run (green check) on `main`.
   The run starts on every push to `main`, or after **Run workflow**.
3. In the **Artifacts** box, download **exifframe-release-apk**.
   The download is a `.zip` file.
4. Unzip it. On almost every phone, install
   `app-arm64-v8a-release.apk`. A 32-bit phone needs
   `app-armeabi-v7a-release.apk`. The x86_64 file is for emulators only.
   Each APK holds one processor type, so it is much smaller than one APK for
   every phone.

## Install it on an Android phone

1. Copy the APK you need to the phone, or download it on the phone. The usual
   file is `app-arm64-v8a-release.apk`. A local `flutter build apk` makes one
   `app-release.apk` for all processors.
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

```
lib/
  app.dart                the app, the theme switch and the splash-to-home hand-off
  app_info.dart           name, version and the About text
  frames/
    frame_template.dart   the model: geometry, type, ornaments
    frame_paper.dart      the frame paper: template colour, colour, blur or adaptive
    frame_palette.dart    the page colour and five swatches read from a photo
    templates.dart        the sixteen designs and the colour list
    frame_composition.dart  layout and painting, in one shared coordinate space
    frame_caption.dart    the caption, the signature and the text box
  models/photo_exif.dart  the parsed EXIF values
  guide/                  the first-run tour and its overlay
  services/
    exif_service.dart     reads tags with exif_reader, normalises the values
    place_lookup.dart     GPS to place name with the on-device geocoder
    image_decoding.dart   size-limited, upright decoding
    image_format.dart     the format read from the file header
    frame_exporter.dart   full-size render, in the source format
    blur_backdrop.dart    the small, smooth blur paper
    heic_encoder.dart     HEIC through the phone encoder
    photo_importer.dart   Android photo picker
    photo_session.dart    one imported photo, ready for the editor
    temp_storage.dart     removes the picker copies from the app cache
    device_corners.dart   the glass corner radius of the phone
  settings/               the saved brightness
  screens/                home, editor, settings, details, shape and splash
  widgets/                frame preview, panels, bars, buttons, routes, wordmark
  theme/                  palettes, type styles, corner language
android/app/src/main/
  kotlin/app/exifframe/MainActivity.kt   the HEIF encoder and the corner radius
  res/drawable/ic_launcher_foreground.xml  the layered app mark
  res/mipmap-anydpi-v26/ic_launcher.xml    the adaptive icon
```

The preview and the export use the same `FrameComposition`, so what you see is
what you get: the colour, the blur, the adaptive palette, the shape and the
caption position. The export draws that composition at the photo's native
pixels, with the caps above.

### Memory and storage

- The photo is decoded from its file, not from a copy held in memory. The
  metadata is read in small pieces at the offsets the file names.
- The preview is 1600 px. The blur paper is one shared 160 px blurred copy,
  which takes about 100 KB and one draw.
- The export keeps a 12 MP photo at full size. A larger photo is decoded at
  most at 5000 px on the long edge, and the saved frame is kept under 28
  million pixels, so a 48 MP photo does not fill the memory of a small phone.
- The photo picker copies a chosen photo into the app cache. The editor deletes
  that copy when it closes, and a start-up sweep removes older copies left by a
  crash.
- The release build makes one small APK per processor type, not one large APK
  for all of them.

The release APK is signed with the Frames release key. The key and its
passwords are not in the source; the CI reads them from the repository secrets.
See [SIGNING.md](SIGNING.md) to make, use or back up the key.

### Low-RAM check

The Android workflow runs the editor on a 2 GB emulator with a 12 MP photo. It
opens the editor, chooses **Blur**, exports to the gallery, and writes the
memory peak next to the photo. The same run prints the peak from the host and
the installed size of the release APK.

Run the same check by hand on a connected phone:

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

### Add a frame design

Add one `const FrameTemplate` in `lib/frames/templates.dart` and put it in
`frameTemplates`. The model holds the paper colour, borders, caption position,
type sizes, photo radius and an ornament (a mat line or a rule). The editor
strip and the exporter pick it up with no other change.

### Screen and icon renders

The tools draw the real widgets to PNG files, for design review:

```sh
flutter test tool/capture_screens_test.dart   # preview/screens/
flutter test tool/render_templates_test.dart  # preview/templates/
flutter test tool/render_icon_test.dart       # preview/icon/
flutter test tool/render_quad_test.dart
flutter test tool/preset_proofs_test.dart
```

The screen and template tools read the sample photo from
`/tmp/exifsample/DSCN0010.jpg` and the fonts from `assets/fonts`. The icon tool
draws the mark and the launcher mipmaps; `dart run tool/make_icon.dart` writes
the Android files. These are tools, not part of the app or the workflow. The
PNG output in `preview/` is local and is not committed.

## Notes and known limits

- EXIF comes from the file. If a chat app, a screenshot or a social network
  removed the metadata, there is nothing to read. Use the original file. The
  details screen lets you type the words in by hand.
- Android can hide GPS location from apps that do not hold media location
  access, so the place line is optional. Coordinates show when the file has
  them.
- The place name comes from the Android geocoder. It needs a network connection
  on most phones, and it can return nothing.
- PNG, WebP, GIF and JPEG files open on every supported phone. HEIC files use
  the phone's image decoder; the app has no HEIC decoder of its own, so a phone
  that cannot decode HEIF cannot open them. PNG, WebP, GIF and JPEG keep their
  format with a pure Dart encoder. HEIC keeps its format only when the phone
  has a HEIF encoder; otherwise the saved file is a JPEG.
- The launcher icon is a black rounded tile with a white print card, a black
  photo window and one short caption dash. The adaptive icon uses the same
  shape.
- The release APK is signed with the Frames release key. Keep the key and its
  passwords safe; see [SIGNING.md](SIGNING.md).
- The brightness is saved. The template, paper and words last while the editor
  is open.

## Fonts

The app shell uses Plus Jakarta Sans by Tokotype, under the SIL Open Font
License.

The frame designs use Instrument Serif and Instrument Sans, plus the other
open fonts in `assets/fonts`. `tool/fetch_fonts.sh` fetches the exact files and
their licence texts.
