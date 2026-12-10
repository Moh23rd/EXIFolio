# ExifFrame

A paper photo frame for Android, set with the photo's own EXIF details.

Import a photo. ExifFrame reads the camera, lens, exposure, date, place and GPS
tags, and sets them in an editorial caption under the picture. Change any
detail, choose a frame colour, crop the photo, then save the frame to your
gallery in the photo's own format.

## What it does

- **Reads EXIF**: camera make and model, lens, focal length, aperture, shutter,
  ISO, date and time, GPS position, and a place name from the coordinates.
- **Six frames**: Paper, Gallery, Polaroid, Instax, Editorial and Film. Each one
  has its own paper, margins, type and rule.
- **Every field is editable**: the camera, lens, exposure, ISO, date and time,
  the place, and the latitude and longitude. "Reset to the file" brings the
  original values back.
- **Caption position**: left, centre or right, for every template.
- **Frame colour**: any hue, saturation and lightness, with ten presets, from
  warm paper to deep ink.
- **Crop and zoom**: drag to move the photo, pinch or use the slider to zoom,
  and pick the photo shape (original, 1:1, 4:5, 3:2, 9:16).
- **Same format**: the saved frame keeps the photo's format: JPEG, PNG, WebP
  or GIF. A HEIC photo, and any format without an encoder here, is saved as a
  JPEG.
- **Settings**: theme Auto, Light or Dark, and an About page with the version.

## Build

The APK is built by GitHub Actions on every push to `main`. The workflow runs
`flutter analyze`, the tests and `flutter build apk --release`, then attaches
the APK to the run.

To build on your own machine:

```sh
flutter pub get
flutter build apk --release
```

The debug signature is enough to install the APK. Remove an old ExifFrame
before you install a new build, because each CI run uses a new key.

## Notes

- Flutter 3.50.2, Dart 3.14, pure Dart packages only, no native image code.
- The preview and the export use the same `FrameComposition`, so what you see is
  what you get, including the crop, the colour and the caption position. The
  export draws at up to 3600 px on the long edge, with vector type, and writes
  the file in the format of the source photo.
- `test/export_test.dart` saves a frame with a crop, a custom colour and a
  right-aligned caption, then compares every pixel with the same frame drawn at
  the size of the file. It also checks that a JPEG photo stays a JPEG.
- The settings use `shared_preferences`; the theme is applied before the first
  frame is drawn.
