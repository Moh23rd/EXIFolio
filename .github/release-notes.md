<p align="center">
  <img src="https://raw.githubusercontent.com/Moh23rd/EXIFolio/main/docs/banner.png" alt="EXIFolio. Put the story behind the photo.">
</p>

# EXIFolio 1.0.2 is here

**The update installs again, and the cache stays small.**

Android said **App not installed** for some updates. The cause: a small APK for
one processor type carries a higher Android build number than the full APK, so
the phone refused the full APK as a downgrade.

1.0.2 downloads the APK that matches your phone. Its build number also sits
above the 1.0.0 and 1.0.1 APKs, so a phone with either build can take it as a
normal update. You do not need to uninstall anything.

## Also in this build

- **The downloaded APK deletes itself.** When the installer closes, the app
  removes the file. The cache goes from tens of megabytes back to a few
  kilobytes, and the next start clears anything left behind.
- **The update popup waits for you.** If you open Settings or a photo while
  the app checks for a release, the popup shows when the home page comes back.
- **A rebuilt release still reaches you.** The app reads a small build file
  next to the APK, so a new build under the same version number is found.
- **The update speaks the same colour as the wordmark.** The UPDATE button and
  both progress bars use the highlighter yellow.
- **One Day shows your phone.** The frame header prints the phone name, not a
  fixed line.
- **The home page fits in landscape.** The headline fills its column and
  shrinks as one block only when the window is too short.
- **The scroll edge is clean.** The fade is a mask on the content now, with no
  band laid over it, so no line can sit on the top edge.

<p align="center">
  <img src="https://raw.githubusercontent.com/Moh23rd/EXIFolio/main/docs/screenshots/editor.webp" width="220" alt="The editor"><br>
  <sub>The editor</sub>
</p>

## If Android still says App not installed

Install the right APK by hand one time, then the update in the app works again:

- **EXIFolio-arm64-v8a.apk** on most phones.
- **EXIFolio.apk** if you are not sure. It fits every phone.

Open the file and tap **Install**. Your frames and settings stay.

## New to EXIFolio?

EXIFolio reads the camera, lens, shutter, ISO, date and place from a photo, and
sets the photo in a paper frame with those words in type. Seventeen designs,
including Handwritten with an editable caption and signature, your paper, your
words, your shape. It also saves a clean copy of any photo with no
camera, date, place or other hidden data.

There is no account, no cloud, no ad and no analytics. Photos stay on the
phone. EXIFolio is free software under the GNU General Public License v3.0.
The licence covers the code only; the preview photo and the fonts keep their
own licences.

## Install

1. Download **EXIFolio.apk** below. It fits every phone.
2. Open it on the phone. Android asks to allow installs from that app; allow it
   for this one app.
3. Tap **Install**, then **Open**.

The release also holds three smaller APKs, one for each processor type:
`EXIFolio-arm64-v8a.apk`, `EXIFolio-armeabi-v7a.apk` and
`EXIFolio-x86_64.apk`. Most phones need only `EXIFolio.apk`. The app's own
updater takes the APK that fits the phone, and the full APK when the release
has no match.

Android 7.0 or newer. The app updates itself from this page:
**Settings → Updates → Check now**.

## Credits

The preview photo is
[Tokyo skyline at night featuring Tokyo Tower](https://www.pexels.com/photo/tokyo-skyline-at-night-featuring-tokyo-tower-40378106/)
by [K Zhao](https://www.pexels.com/@k-zhao-44056406/), under the
[Pexels licence](https://www.pexels.com/license/). The fonts keep their own
licences; each licence text sits next to its font in the source.

---

**A photo is the story. The frame is the setting.**<br>
[The source and the full README](https://github.com/Moh23rd/EXIFolio)
