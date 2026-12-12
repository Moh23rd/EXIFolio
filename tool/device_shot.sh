#!/usr/bin/env bash
# Runs the Mono screenshot test on the emulator, then takes one real screen
# shot of the full preview. A Flutter screenshot has no system UI; this one
# shows the status bar icons and the edge-to-edge page.
#
# The caller starts the emulator. Run from the repository root:
#
#   bash tool/device_shot.sh
set -eu

DEVICE="${DEVICE:-emulator-5554}"
DRIVE_LOG="${TMPDIR:-/tmp}/mono-drive.log"
OUT="preview/device/mono-fullview-status.png"

mkdir -p "$(dirname "$OUT")"

# Start with an empty log, so an old marker cannot match.
adb -s "$DEVICE" logcat -c || true

# Keep the app on the device after the drive, so the launcher shot below can
# find its icon. Without the flag the drive removes the app when it finishes.
flutter drive \
  --driver=test_driver/mono_shots_driver.dart \
  --target=integration_test/mono_shots_test.dart \
  --keep-app-running \
  -d "$DEVICE" >"$DRIVE_LOG" 2>&1 &
drive_pid=$!

# The test prints this marker on the full preview and holds the page, so the
# screen shot below lands on the dark viewer. Read a short log each time, not
# a stream: a stream can stay open after grep stops listening.
deadline=$((SECONDS + 600))
while [ "$SECONDS" -lt "$deadline" ]; do
  if adb -s "$DEVICE" logcat -d -s flutter | grep -q MONO_FULLVIEW_READY; then
    break
  fi
  sleep 2
done
sleep 3
adb -s "$DEVICE" exec-out screencap -p >"$OUT"
ls -l "$OUT"

# The drive result decides the step result. Show its log when it fails.
if ! wait "$drive_pid"; then
  cat "$DRIVE_LOG"
  exit 1
fi

# The app stays installed, so one more shot shows the launcher icon at real
# size. It is a bonus: a launcher that does not open must not fail the step.
adb -s "$DEVICE" shell input keyevent KEYCODE_HOME || true
sleep 2
adb -s "$DEVICE" shell input swipe 540 1900 540 500 300 || true
sleep 3
adb -s "$DEVICE" exec-out screencap -p >preview/device/mono-launcher.png || true
ls -l preview/device/mono-launcher.png || true
