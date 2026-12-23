#!/usr/bin/env bash
set -euo pipefail
out=emulator-diagnostics/tiny-kingdom-compact
mkdir -p "$out"
cleanup() {
  adb shell wm size reset || true
  adb shell wm density reset || true
  adb shell cmd connectivity airplane-mode disable || true
}
trap cleanup EXIT
# Exercise the same mandatory persistence and military flows at 360x640 dp,
# with connectivity disabled. No secrets, real devices, or user data used.
adb shell wm size 720x1280
adb shell wm density 320
adb shell cmd connectivity airplane-mode enable
sleep 2
for f in .maestro/legacy/kingdom.yaml .maestro/legacy/military.yaml; do
  maestro test "$f" --test-output-dir "$out/$(basename "$f" .yaml)"
done
adb exec-out screencap -p > "$out/compact-final.png"
adb shell uiautomator dump /sdcard/tiny-kingdom.xml
adb shell cat /sdcard/tiny-kingdom.xml > "$out/compact-final.xml"
