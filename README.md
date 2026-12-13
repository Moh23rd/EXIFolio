# EXIFolio

An Android photo-frame app. Pick a photo, read its EXIF data, and put it in a
paper frame with the camera, lens, settings, date and place set in type.
Change any detail, choose a frame colour or a blurred copy of the photo, pick a
shape, then save the frame to your gallery in the photo's own format.

Everything runs on the phone. There is no account, no server and no ad.

## What it does

- **Eight frame designs, not presets**: Paper (a rule over the caption), Gallery
  (white mount board with a cut mat line), Polaroid (deep bottom lip), Instax
  (small print, rounded photo edge), Editorial (photo to the paper edge), Phone
  (near full frame with a dark settings band), Haze (blurred border with a white
  hairline) and One Day (one photo with a wide blur margin, header and footer).
  Each one has its own shape, ornaments and type.
- **Any frame colour, or a blurred photo**: hue, saturation and lightness
  sliders, plus ten paper presets. Or choose **Blur** to fill the frame with a
  soft copy of the photo itself. The caption ink flips to light when the paper
  is dark or blurred.
- **Aspect ratio**: Auto, 1:1, 4:5, 3:2 or 9:16. The whole photo stays
  visible, and the frame grows around it. The extra space uses the paper colour
  or the blur.
- **A large preview that stays put**: the frame is pinned above the controls
  in portrait and sits beside them in landscape. It takes nearly half of the
  screen, and a tap (or **Open full preview**) shows it on a dark page where
  you can pinch to zoom in on every line.
- **Caption position**: left, centre or right on the standard layouts.
- **Editable details**: every word in the frame, including the place and the
  GPS coordinates. Tap **Details** in the editor.
- **Same format**: the saved frame keeps the photo's format: JPEG, PNG, WebP,
  GIF or HEIC. A HEIC photo is written by the HEIF encoder of the phone; on a
  phone without one, the app saves a JPEG and says so.
- **Two looks in Settings**: **Paper**, the warm paper look with sharp
  corners, and **Mono**, pure black and white with continuous corners. Each
  look follows Auto, Light or Dark. The choice is saved on the phone.
- **One corner rule**: controls use a squircle (a continuous corner) in Mono.
  The radius comes from the glass corner of the phone, and a nested control
  takes the outer radius less its gap, so the curves share one centre.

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

1. Copy `app-release.apk` to the phone, or download it on the phone.
2. Open the file. Android asks to allow installs from that app (Files, Chrome,
   or Drive). Allow it for this one app.
3. Tap **Install**, then **Open**.

The APK is signed with the Frames release key. Android may warn that the app
comes from an unknown developer when you install it from a file. That warning
is expected. Play Protect may also ask to scan the file.

The release key is stable, so a newer APK installs over an older one. The old
debug-signed APK needs one uninstall before the first release-key install.
Your photos and settings are not in the app data you lose.

## Run it from source

```sh
bash tool/fetch_fonts.sh   # one time: fetch the fonts
flutter pub get
flutter run                # a connected phone or emulator
flutter build apk          # build/app/outputs/flutter-apk/app-release.apk
```

Flutter 3.50.2, Dart 3.14. Android 7.0 (API 24) and newer. A HEIC source needs
Android 11 (API 30) and a phone with a HEIF encoder to save as HEIC.

The fonts are binary, so they are not in the repository. `tool/fetch_fonts.sh`
downloads them from a pinned Google Fonts commit and checks each SHA-256. The
Android workflow runs the same script.

## How it is built

```
lib/
  app.dart                the app, and the theme switch
  app_info.dart           name, version and the About text
  frames/
    frame_template.dart   the model: geometry, type, ornaments
    frame_paper.dart      the frame paper: template colour, colour or blur
    templates.dart        the eight designs and the colour presets
    frame_composition.dart  layout and painting, in one shared coordinate space
    frame_caption.dart    the three caption lines
  models/photo_exif.dart  the parsed EXIF values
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
  settings/               the saved look and brightness
  screens/                home, editor, settings, details, colour, aspect
  widgets/                frame preview, bars, buttons, routes
  theme/                  palettes, type styles, corner language
android/app/src/main/
  kotlin/app/exifframe/MainActivity.kt   the HEIF encoder and the corner radius
  res/drawable/ic_launcher_foreground.xml  the layered app mark
  res/mipmap-anydpi-v26/ic_launcher.xml    the adaptive icon
```

The preview and the export use the same `FrameComposition`, so what you see is
what you get, including the colour, the blur, the aspect ratio and the caption
position. The export draws at up to 2400 px on the long edge, with vector type,
and writes the file in the format of the source photo.

### Memory and storage

- The photo is decoded from its file, not from a copy held in memory. The
  metadata is read in small pieces at the offsets the file names.
- The preview is 1600 px. The blur paper is one shared 160 px blurred copy,
  which takes about 100 KB and one draw. The old border drew the photo 25 times
  on every paint.
- The export is 2400 px, and it refuses to save a frame that came out as a
  single blank white page.
- The photo picker copies a chosen photo into the app cache. The editor deletes
  that copy when it closes, and a start-up sweep removes older copies left by a
  crash.
- The release build makes one small APK per processor type, not one large APK
  for all of them.

The release APK is signed with the Frames release key. The key and its
passwords are not in the source; the CI reads them from the repository secrets.
See [SIGNING.md](SIGNING.md) to make, use or back up the key.

### Low-RAM check

The Android workflow also runs the editor on a 2 GB emulator with a 12 MP
photo: it opens the editor, chooses **Blur**, exports to the gallery, and writes
the memory peak to `memory_report.txt` in the app files. The same run prints
the peak from the host and the installed size of the release APK.

Run the same check by hand on a connected phone:

```sh
flutter test integration_test/low_ram_test.dart -d <device>
adb shell run-as app.exifframe cat cache/memory_report.txt
```

The test writes a 4000x3000 JPEG when no `PHOTO` path is given. To use your own
photo, add `--dart-define=PHOTO=<path on the phone>`.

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
```

They read the sample photo from `/tmp/exifsample/DSCN0010.jpg` and the fonts
from `assets/fonts`. They are tools, not part of the app or the workflow.
The capture tool also writes the Mono look: `01c-home-mono`, `02b-settings-mono`,
`03b-settings-mono-dark` and `07b-editor-mono`.

## Notes and known limits

- EXIF comes from the file. If a chat app, a screenshot or a social network
  removed the metadata, there is nothing to read. Use the original file. The
  details screen lets you type the words in by hand.
- Android can hide GPS location from apps that do not hold media location
  access, so the place line is optional. Coordinates show when the file has
  them.
- The place name comes from the Android geocoder. It needs a network connection
  on most phones, and it can return nothing.
- HEIC, PNG, WebP, GIF and JPEG files are read. PNG, WebP, GIF and JPEG keep
  their format with a pure Dart encoder. HEIC keeps its format only when the
  phone has a HEIF encoder; otherwise the saved file is a JPEG.
- The app icon is a layered vector, drawn in code: a medallion, a paper disc, a
  photo with sun and hills, and two caption bars.
- The release APK is signed with the Frames release key. Keep the key and its
  passwords safe; see [SIGNING.md](SIGNING.md).
- The look and the brightness are saved. The other choices last while the
  editor is open.

## Fonts

Inter, by Rasmus Andersson, is the font of the app shell. It is the closest
free match to Apple's SF Pro and uses the SIL Open Font License.

The frame templates keep Instrument Serif and Instrument Sans, from Google
Fonts, under the SIL Open Font License.

`tool/fetch_fonts.sh` writes all the files and the licence texts
(`assets/fonts/OFL.txt` and `assets/fonts/INTER-LICENSE.txt`).
