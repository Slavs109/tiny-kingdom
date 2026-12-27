#!/usr/bin/env bash
# Install, start, screenshot, restart. Fails on a crash or a script error.
set -euo pipefail
pkg=com.slavs109.tinykingdom.rebuild
mkdir -p evidence
adb install build/*.apk
adb shell settings put secure immersive_mode_confirmations confirmed
adb logcat -c
for n in 1 2; do
  adb shell monkey -p $pkg -c android.intent.category.LAUNCHER 1
  sleep 60
  adb exec-out screencap -p > evidence/start-$n.png
  adb shell pidof $pkg
  adb shell am force-stop $pkg
done
adb logcat -d > evidence/logcat.txt
! grep -E "SCRIPT ERROR|FATAL EXCEPTION|ANR in $pkg|shader failed to compile|Program linking failed" evidence/logcat.txt
