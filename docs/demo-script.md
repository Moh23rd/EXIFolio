# 13 second launch GIF

One photo becomes a paper frame, then the same photo gets a clean copy with no
photo data. Portrait, 480 px wide, 12 fps, about 13 seconds.

## Before you record

1. Push a photo with EXIF to the emulator, for example the Tokyo photo.
2. Open the app once and skip the guide, so the home screen is ready.
3. Lock portrait. Close the keyboard. Turn off heads-up notifications.
4. Do the taps once without recording, to learn the places.

```sh
adb push tokyo-photo.jpg /sdcard/Pictures/demo.jpg
adb shell am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE \
  -d file:///sdcard/Pictures/demo.jpg
adb shell settings put system accelerometer_rotation 0
adb shell settings put global heads_up_notifications_enabled 0
```

## The script

| Time | Do this | The viewer sees |
| --- | --- | --- |
| 0.0–1.5 s | Hold on the home screen. | The wordmark, “Put the story behind the photo.” |
| 1.5 s | Tap **CHOOSE A PHOTO**. | The phone photo picker. |
| 2.0 s | Tap the Tokyo photo. | |
| 2.5 s | The editor opens on the Paper design. Hold. | The photo is now a paper frame with a caption. |
| 4.0 s | Tap **Gallery** in Templates. | The paper changes to a white mount. |
| 5.0–5.5 s | Hold on the frame. | |
| 5.5 s | Tap the back arrow. | The home screen. |
| 6.5 s | Tap **REMOVE PHOTO DATA**. | The clean-copy screen. |
| 7.0 s | Tap **Choose a photo**, then the same Tokyo photo. | The file rows: camera, date, place, tags. |
| 8.5 s | Hold. | “Tags 31 found”. |
| 9.0 s | Tap **SAVE CLEAN COPY**. | The button shows “Cleaning”. |
| 10.0 s | Hold. | “Clean copy saved · JPEG · …” and “The clean copy is in your Photos.” |
| 11.0–13.0 s | Hold, then end card. | EXIFolio and the link. |

If the photo picker is slow, cut those seconds in the edit. The GIF is the cut
list above, not one raw take.

## Captions (add in the editor)

- 0–2 s: “Your photo has a story”
- 2–5.5 s: “It becomes a print”
- 6–9 s: “Same photo. No hidden data.”
- 10–13 s: “Only pixels left”

## Record and cut

```sh
adb shell screenrecord --size 540x1170 --bit-rate 6M --time-limit 20 \
  /sdcard/exifolio-demo.mp4
# do the taps here, slowly, one per beat
adb pull /sdcard/exifolio-demo.mp4
```

Cut the waiting, then make the GIF:

```sh
ffmpeg -i exifolio-demo.mp4 -ss 0 -t 13 \
  -vf "fps=12,scale=480:-1:flags=lanczos,split[a][b];[a]palettegen[p];[b][p]paletteuse" \
  -loop 0 exifolio-demo.gif
```

Keep it under 8 MB: lower `fps` to 10 or the width to 420 if it is larger.

## End card

> EXIFolio — put the story behind the photo.
> Free on Android · github.com/Moh23rd/EXIFolio
