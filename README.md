# ExifFrame

An Android photo-frame app. Pick a photo, read its EXIF data, and put it in a
warm paper frame with the camera, lens, settings, date and place set in type.
Export a full-resolution PNG to your gallery and post it.

Everything runs on the phone. There is no account, no server and no ad.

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
  frames/
    frame_template.dart   the template model: paper, padding, caption slot, type
    templates.dart        the starting template list (one template: Paper)
    frame_composition.dart  layout and painting, in one shared coordinate space
    frame_caption.dart    the three caption lines
  models/photo_exif.dart  the parsed EXIF values
  services/
    exif_service.dart     reads tags with exif_reader, normalises the values
    place_lookup.dart     GPS to place name with the on-device geocoder
    image_decoding.dart   size-limited, upright decoding
    frame_exporter.dart   full-size PNG render
    photo_importer.dart   Android photo picker
    photo_session.dart    one imported photo, ready for the editor
  screens/               home and editor
  widgets/               frame preview, metadata list, buttons
```

The preview and the export use the same `FrameComposition`, so what you see is
what you get. The export draws at up to 3600 px on the long edge, with vector
type.

### Add a frame template

Add one `const FrameTemplate` in `lib/frames/templates.dart` and put it in
`frameTemplates`. The model holds the paper colour, page padding, caption
position and alignment, type sizes and photo radius. No code in the editor or
the exporter needs to change.

## Notes and known limits

- EXIF comes from the file. If a chat app, a screenshot or a social network
  removed the metadata, there is nothing to read. Use the original file.
- Android can hide GPS location from apps that do not hold media location
  access, so the place line is optional. Coordinates show when the file has
  them.
- The place name comes from the Android geocoder. It needs a network connection
  on most phones, and it can return nothing.
- HEIC, PNG, WebP and JPEG files are read. The test set for this pass is JPEG.
- The release APK is debug-signed for now.

## Fonts

Instrument Serif and Instrument Sans, from Google Fonts, under the SIL Open
Font License. `tool/fetch_fonts.sh` writes the files and the licence text
`assets/fonts/OFL.txt`.
