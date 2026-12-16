<p align="center">
  <img src="https://raw.githubusercontent.com/Moh23rd/EXIFolio/main/docs/banner.png" alt="EXIFolio. Put the story behind the photo.">
</p>

# EXIFolio 1.0.4 is here

**A reminder for your unsaved frame, and a clear list of what changed.**

## New

- **Unsaved work reminders.** Settings now has a **Notifications** switch. Turn
  it on and EXIFolio sends one reminder 1 hour after you leave the app with
  unsaved changes in the editor. The reminder stops when you save the frame or
  come back. It stays on the phone and never goes to a server.
- **A question mark beside Notifications.** Tap it to read what the reminder is,
  when it arrives and what it does. Android 13 and newer ask for notification
  permission when you turn the switch on.
- **What's new after an update.** When the app opens on a new version, a popup
  lists the recent changes, new features and bug fixes. It shows once for each
  update. The list also covers older versions when you skip a release.

## Fixed and polished

- **Reminders stay honest.** A reminder is cancelled when the app or its task
  closes, and an alarm from a closed app is ignored. A reminder never points to
  work that is gone.
- **Accurate unsaved state.** Undoing back to the saved frame, or dragging the
  paper back to its saved colour, no longer counts as unsaved work. Template
  changes and photo swaps now count as unsaved work.
- **A complete What's new list.** It now covers every skipped version and a
  same-version rebuild. A version is recorded as seen only when the popup
  opens, so a closed app shows it again next time.
- **Settings stays in step.** If Android blocks the reminder channel, the
  Notifications switch turns off. The permission prompt finishes cleanly if the
  activity closes.
- **A steadier update flow.** The What's new popup shows before any update
  check, so two dialogs never stack on top of each other.
- **One release, no duplicate files.** The release job checks for duplicate
  asset names, removes old APK files from the build folder before the build and
  refuses to publish over an existing release. The app deletes a downloaded
  update APK after the install.

## If you have 1.0.3 or older

Open **Settings → Updates → Check now**, or take the prompt when it appears.
The phone installs 1.0.4 over your copy, so your frames and settings stay.

## New to EXIFolio?

EXIFolio reads the camera, lens, shutter, ISO, date and place from a photo, and
sets the photo in a paper frame with those words in type. Seventeen designs,
including Handwritten with an editable caption and signature, your paper, your
words, your shape. It also saves a clean copy of any photo with no camera,
date, place or other hidden data.

There is no account, no ad and no analytics. Photos stay on the phone. EXIFolio
is free software under the GNU General Public License v3.0. The licence covers
the code only; the preview photo and the fonts keep their own licences.

## Install

1. Download **EXIFolio.apk** below. It fits every phone.
2. Open it on the phone. Android asks to allow installs from that app; allow it
   for this one app.
3. Tap **Install**, then **Open**.

### If Play Protect shows a warning

Play Protect may warn about this new app. That is expected. Tap **Scan app** if
it offers a scan. If it blocks the install, tap **More details**, then
**Install anyway**. If your phone says your device may be at risk, tap
**Keep app**.

Do not turn off Play Protect. The warning can show again for a new release.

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
