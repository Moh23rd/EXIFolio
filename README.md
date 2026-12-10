# ExifFrame

An Android photo-frame app. Pick a photo, read its EXIF data, and put it in a
paper frame with the camera, lens, settings, date and place set in type.
Change any detail, choose a frame colour, crop the photo, then save the frame
to your gallery in the photo's own format.

Everything runs on the phone. There is no account, no server and no ad.

## What it does

- **Six frame templates**: Paper, Gallery, Polaroid, Instax, Editorial and Film.
  The template strip shows your own photo in each one.
- **Any frame colour**: hue, saturation and lightness sliders, plus ten paper
  presets. The caption ink flips to light when the paper is dark.
- **Caption position**: left, centre or right, for any template.
- **Editable details**: every word in the frame, including the place and the
  GPS coordinates. Tap **Details** in the editor.
- **Crop and zoom**: drag to move the photo, pinch or use the slider to zoom,
  and pick the photo shape (original, 1:1, 4:5, 3:2, 9:16).
- **Same format**: the saved frame keeps the photo's format: JPEG, PNG, WebP
  or GIF. A HEIC photo, and any format without an encoder here, is saved as a
  JPEG.
- **Settings**: theme Auto, Light or Dark, saved on the phone, plus an About
  section with the version number. Tap the tune icon on the home screen.

## Get the APK from GitHub Actions

1. Open the **Actions** tab of this repository.
2. Open the newest **Android APK** run (green check) on `main`.
   The run starts on every push to `main`, or after **Run workflow**.
3. In the **Artifacts** box, download **exifframe-release-apk**.
   The download is a `.zip` file.
4. Unzip it. The APK inside is `app-release.apk`.

## Install it on an Android phone

1. Copy `app-release.apk` to the phone, or download it on the phone.
2. Open the file. Android asks to allow installs from that app (Files, Chrome,
   or Drive). Allow it for this one app.
3. Tap **Install**, then **Open**.

The first pass is debug-signed, so Android may warn that the app comes from an
unknown developer. That warning is expected. Play Protect may also ask to scan
the file.

Each CI build makes a new debug key, so uninstall an older ExifFrame before you
install a newer one. Your photos and settings are not in the app data you lose.

## Run it from source

```sh
bash tool/fetch_fonts.sh   # one time: fetch the two fonts
flutter pub get
flutter run                # a connected phone or emulator
flutter build apk          # build/app/outputs/flutter-apk/app-release.apk
```

Flutter 3.50.2, Dart 3.14. Android 7.0 (API 24) and newer.

The fonts are binary, so they are not in the repository. `tool/fetch_fonts.sh`
downloads them from a pinned Google Fonts commit and checks each SHA-256. The
Android workflow runs the same script.

## How it is built

```
lib/
  app.dart                the app, and the theme switch
  app_info.dart           name, version and the About text
  frames/
    frame_template.dart   the template model: paper, padding, caption slot, type
    templates.dart        the six templates and the colour presets
    frame_composition.dart  layout and painting, in one shared coordinate space
    photo_crop.dart       the crop window: shape, zoom and pan
    frame_caption.dart    the three caption lines
  models/photo_exif.dart  the parsed EXIF values
  services/
    exif_service.dart     reads tags with exif_reader, normalises the values
    place_lookup.dart     GPS to place name with the on-device geocoder
    image_decoding.dart   size-limited, upright decoding
    frame_exporter.dart   full-size render, in the source format
    photo_importer.dart   Android photo picker
    photo_session.dart    one imported photo, ready for the editor
  settings/               the saved theme choice
  screens/                home, editor, settings, details, crop, frame colour
  widgets/                frame preview, metadata list, bars, buttons
  theme/                  light and dark palettes, type styles
```

The preview and the export use the same `FrameComposition`, so what you see is
what you get, including the crop, the colour and the caption position. The
export draws at up to 3600 px on the long edge, with vector type, and writes
the file in the format of the source photo.

### Add a frame template

Add one `const FrameTemplate` in `lib/frames/templates.dart` and put it in
`frameTemplates`. The model holds the paper colour, page padding, caption
position and alignment, type sizes and photo radius. The editor strip and the
exporter pick it up with no other change.

### Screen renders

Two tools draw the real widgets to PNG files, for design review:

```sh
flutter test tool/capture_screens_test.dart   # preview/screens/
flutter test tool/render_templates_test.dart  # preview/templates/
```

They read the sample photo from `/tmp/exifsample/DSCN0010.jpg` and the fonts
from `assets/fonts`. They are tools, not part of the app or the workflow.

## Notes and known limits

- EXIF comes from the file. If a chat app, a screenshot or a social network
  removed the metadata, there is nothing to read. Use the original file. The
  details screen lets you type the words in by hand.
- Android can hide GPS location from apps that do not hold media location
  access, so the place line is optional. Coordinates show when the file has
  them.
- The place name comes from the Android geocoder. It needs a network connection
  on most phones, and it can return nothing.
- HEIC, PNG, WebP and JPEG files are read. The test set for this pass is
  JPEG. WebP and GIF keep their format too; HEIC becomes JPEG on save.
- The release APK is debug-signed for now.
- The theme choice is saved. The other choices last while the editor is open.

## Fonts

Instrument Serif and Instrument Sans, from Google Fonts, under the SIL Open
Font License. `tool/fetch_fonts.sh` writes the files and the licence text
`assets/fonts/OFL.txt`.
