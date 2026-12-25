<p align="center">
  <a href="https://github.com/Moh23rd/EXIFolio/releases/latest">
    <img src="docs/banner.png" alt="EXIFolio. Put the story behind the photo. A paper frame around a night photo of the Tokyo skyline.">
  </a>
</p>

<h1 align="center">EXIFolio</h1>

<p align="center">
  <strong>Put the story behind the photo.</strong><br>
  Turn a phone photo into a paper frame, with the camera, lens, settings, date
  and place set in type.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Android-7.0%2B-3DDC84?logo=android&logoColor=white" alt="Android 7.0 or newer">
  <a href="https://github.com/Moh23rd/EXIFolio/releases/latest"><img src="https://img.shields.io/badge/download-latest-2E7D32" alt="Download the latest version"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL--3.0-F0E24C?labelColor=111111" alt="GNU General Public License v3.0"></a>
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

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/home.webp" width="220" alt="The home screen in dark mode"><br><strong>Home</strong></td>
    <td align="center"><img src="docs/screenshots/editor.webp" width="220" alt="The editor with the Instax design in dark mode"><br><strong>The editor</strong></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/details.webp" width="220" alt="The details screen, where the words in the frame are edited by hand"><br><strong>The details</strong></td>
    <td align="center"><img src="docs/screenshots/remove-data.webp" width="220" alt="Remove photo data, with a file that holds 31 tags"><br><strong>Remove photo data</strong></td>
  </tr>
</table>

## The seventeen designs

One photo, one caption, seventeen designs. Pick a design, then change the paper,
the shape and the words.

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/frames/paper.webp" width="170" alt="Paper design"><br><strong>Paper</strong><br><sub>Warm card, short rule.</sub></td>
    <td align="center"><img src="docs/screenshots/frames/gallery.webp" width="170" alt="Gallery design"><br><strong>Gallery</strong><br><sub>White mount, cut mat.</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/frames/polaroid.webp" width="170" alt="Polaroid design"><br><strong>Polaroid</strong><br><sub>Instant print, deep lip.</sub></td>
    <td align="center"><img src="docs/screenshots/frames/instax.webp" width="170" alt="Instax design"><br><strong>Instax</strong><br><sub>Small square, round edge.</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/frames/editorial.webp" width="170" alt="Editorial design"><br><strong>Editorial</strong><br><sub>White border, camera name and mono settings.</sub></td>
    <td align="center"><img src="docs/screenshots/frames/phone.webp" width="170" alt="Phone design"><br><strong>Phone</strong><br><sub>Near full frame, dark band.</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/frames/haze.webp" width="170" alt="Haze design"><br><strong>Haze</strong><br><sub>Blurred border, hairline edge.</sub></td>
    <td align="center"><img src="docs/screenshots/frames/journal.webp" width="170" alt="One Day design"><br><strong>One Day</strong><br><sub>Wide blur, your phone's name at the top.</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/frames/four.webp" width="170" alt="Four design"><br><strong>Four</strong><br><sub>Four photos, blurred page.</sub></td>
    <td align="center"><img src="docs/screenshots/frames/optical-mat.webp" width="170" alt="Optical Mat design"><br><strong>Optical Mat</strong><br><sub>Warm mat, floated hairline.</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/frames/wall-placard.webp" width="170" alt="Wall Placard design"><br><strong>Wall Placard</strong><br><sub>Alabaster page, three lines.</sub></td>
    <td align="center"><img src="docs/screenshots/frames/monograph.webp" width="170" alt="Monograph design"><br><strong>Monograph</strong><br><sub>Serif and mono row.</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/frames/obsidian-loupe.webp" width="170" alt="Obsidian Loupe design"><br><strong>Obsidian Loupe</strong><br><sub>Charcoal page, white keyline.</sub></td>
    <td align="center"><img src="docs/screenshots/frames/proof-sheet.webp" width="170" alt="Proof Sheet design"><br><strong>Proof Sheet</strong><br><sub>Archival paper, tabular strip.</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/frames/ambient-glass.webp" width="170" alt="Ambient Glass design"><br><strong>Ambient Glass</strong><br><sub>Heavy blur, white keyline.</sub></td>
    <td align="center"><img src="docs/screenshots/frames/adaptive.webp" width="170" alt="Adaptive design"><br><strong>Adaptive</strong><br><sub>Full-bleed, palette strip.</sub></td>
  </tr>
  <tr>
    <td colspan="2" align="center"><img src="docs/screenshots/frames/handwritten.webp" width="170" alt="Handwritten design"><br><strong>Handwritten</strong><br><sub>Handwritten caption, script signature.</sub></td>
  </tr>
</table>

The previews use a photograph of the Tokyo skyline at night. See the
[credits](#credits).

## From photo to frame

1. **Choose a photo.** The app reads the file on the phone: the camera, the
   lens, the exposure, the date and the GPS.
2. **Make it yours.** Pick one of seventeen designs. Change the paper, the shape,
   the border, the words and the caption position. The frame shows every
   change at once. Save the design as a template to use it again.
3. **Save it.** The frame is saved at the photo's own pixels, in the photo's
   own format, capped at 5000 px on the long edge and 28 million pixels.

## What you can do

| Feature | What it does |
| --- | --- |
| **Seventeen designs** | From a warm paper card to a museum wall, with a Handwritten note. See the gallery above. |
| **Your templates** | Set up a frame, tap the bookmark button at the top of the editor, and type a name. Saved templates sit first in the Templates tab, ready for the next photo. Long press one to rename or delete it. |
| **Border** | Set the paper around the photo from 0% to 28% on every design. One drag is one undo step. |
| **Paper** | Hue, saturation and lightness sliders, a row of paper colours, a **Blur** of the photo, or an **Adaptive** page colour and five swatches read from the photo. The ink follows a dark paper so the words stay readable. |
| **Shape** | Auto, 1:1, 4:5, 3:2 or 9:16. The frame grows around the photo, so no part of it is lost. The extra space takes the paper or the blur. |
| **Preview** | In portrait the frame stays above the controls. On a landscape screen 560 px wide or more, it sits beside them. The full-preview button shows it on a dark page. |
| **Words** | Edit the headline, the caption, the date, the place and the GPS coordinates, and the Handwritten caption and signature. Add a signature and a free text box. The **Details** screen edits the metadata by hand. |
| **Caption** | Left, centre or right. |
| **Guide** | Nine short steps explain the home page, the editor tabs, favourites and the bottom bar on first run. Settings can run the tour again. |
| **Reminders** | Turn on notifications in Settings to get one local reminder 1 hour after you leave a frame unsaved in the editor. A question mark explains how it works. |
| **What's new** | After an update, a popup lists the recent changes, new features and bug fixes. It shows once for each update. |
| **Report a bug** | Settings has a bug report sheet. Type what went wrong, then send it by email or open a GitHub issue. The report adds the app version and phone details. |
| **Look** | System, Light or Dark. The shell is black and white in both looks: black on white, or white on black. The wordmark rule is the one spot of colour. The choice is saved. |
| **Save** | JPEG, PNG, WebP, GIF or HEIC, at the photo's own pixels. HEIC uses the phone's HEIF encoder when it has one; otherwise the app saves a JPEG and says so. |
| **Remove photo data** | Save a clean copy of any photo with no EXIF, XMP, comment, colour profile or any other hidden data. Only pixels stay. The original is not changed. |
| **Privacy** | Your photos never leave the phone. |

## Remove photo data

Open **Remove photo data** on the home page. Choose a photo, then tap **Save
clean copy**. The app writes a new file from the pixels only. Camera, lens,
date, place, maker notes, thumbnails, XMP, comments and colour profiles cannot
survive. A JPEG becomes a high quality JPEG; a PNG stays a PNG. A photo longer
than 6000 px on its long edge is scaled to fit. The original file in the
gallery is not changed.

## Install

Download [EXIFolio.apk](https://github.com/Moh23rd/EXIFolio/releases/latest) on
the phone, or copy it to the phone.

1. Open the file. Android asks to allow installs from that app (Files, Chrome,
   or Drive). Allow it for this one app.
2. Tap **Install**, then **Open**.

### If Play Protect shows a warning

EXIFolio is a new app from GitHub, not Google Play. Play Protect does not have
enough install history for it yet, so the warning is expected. It is not a
virus report.

The words can differ a little by phone:

- **App scan recommended**: tap **Scan app**. After the check, continue with
  **Install**.
- **Play Protect hasn't seen an app from this developer before**, **App blocked
  to protect your device**, or **Unsafe app blocked**: tap **More details**,
  then **Install anyway**.
- **Your device may be at risk** after install: tap **Keep app**. Do not tap
  **Uninstall**.

Do not turn off Play Protect. The warning can show again for a new release,
because each release is a new file. As more people install EXIFolio, Play
Protect can learn the app and the warning can stop.

Android 7.0 (API 24) and newer.

## Updates

The app checks the newest public GitHub release when it starts. If the release
is newer, a small popup offers the update. A release that is rebuilt with the
same version is found too: the app reads a small build file next to the APK.
If you are on another screen when the check ends, the popup waits for the home
page. **Settings → Updates → Check now** does the same check by hand. After an
update, a **What's new** popup shows the recent changes and fixes once for that
version.

Tap **Update**. The app downloads the release APK that fits the phone's
processor type, then gives it to the Android installer. A phone that installed
one of the small processor APKs carries a higher Android build number than
the full APK, so Android refuses the full APK as a downgrade. Android asks once to allow installs from EXIFolio (**Settings → Apps
→ EXIFolio → Install unknown apps**). The app waits on that screen. When you
turn the switch on and come back, the download starts by itself, so you do not
check or tap again. After that, each update needs only the **Install** tap.
Android does not let a sideloaded app install a file in silence: that needs
Google Play or a phone managed by an organisation.

## Good to know

- EXIF comes from the file. If a chat app, a screenshot or a social network
  removed the metadata, there is nothing to read. Use the original file; the
  Details screen lets you type the words in by hand.
- Android can hide GPS location from apps that do not hold media location
  access, so the place line is optional. The place name comes from the Android
  geocoder, which needs a network connection on most phones and can return
  nothing.
- PNG, WebP, GIF and JPEG files open on every supported phone. HEIC files use
  the phone's image decoder; a phone that cannot decode HEIF cannot open them.
  HEIC keeps its format only when the phone has a HEIF encoder; otherwise the
  saved file is a JPEG.

## Privacy

The app has no account and no cloud. It does not send a photo, a place or a
count anywhere. The network uses are: the update check, which reads the public
release list and update files from GitHub; the Android geocoder, which turns
coordinates into a place name; and the maker page, which reads a small public
photo list from GitHub and its preview photos from Pexels. The geocoder goes
through Android, not to this app.

Unsaved work reminders are local notifications. They are off until you turn them
on in Settings. Android 13 and newer ask for notification permission at that
point. The reminder is scheduled on the phone and is never sent to a server.

## Credits

The frame previews use
[Tokyo skyline at night featuring Tokyo Tower](https://www.pexels.com/photo/tokyo-skyline-at-night-featuring-tokyo-tower-40378106/)
by [K Zhao](https://www.pexels.com/@k-zhao-44056406/), under the
[Pexels licence](https://www.pexels.com/license/). The photo shows Shibuya,
Tokyo, Japan. Some previews use a crop of it.

The app shell uses Plus Jakarta Sans by Tokotype, under the SIL Open Font
License. The frame designs use Instrument Serif and Instrument Sans, plus the
other open fonts in `assets/fonts`. Each licence text sits next to its font.

## License

EXIFolio is free software under the [GNU General Public License v3.0
(GPLv3)](LICENSE). Copyright (C) 2026 Moh23rd. You can use, change and share
the code. A copy you share, changed or not, stays under the same licence.

The licence covers the app's source code only. The photos and the fonts keep
their own licences; see [Credits](#credits).

## Build it

```sh
bash tool/fetch_fonts.sh   # one time: fetch the fonts
flutter pub get
flutter run                # a connected phone or emulator
flutter build apk          # build/app/outputs/flutter-apk/app-release.apk
```

The fonts are binary, so they are not in the repository. `tool/fetch_fonts.sh`
downloads them from a pinned Google Fonts commit and checks each SHA-256.
Flutter 3.50.2 and Dart 3.14.

---

<p align="center"><em>A photo is the story. The frame is the setting.</em><br>
Version 1.0.6 (14).</p>
