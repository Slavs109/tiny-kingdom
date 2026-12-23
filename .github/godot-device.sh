#!/usr/bin/env bash
set -euo pipefail
out=emulator-diagnostics/godot
mkdir -p "$out"
pkg=com.slavs109.tinykingdom
apk="$(find dist -name '*.apk' -print -quit)"
tools="$(find "$ANDROID_HOME/build-tools" -name aapt | sort -V | tail -1)"
"$tools" dump permissions "$apk" > "$out/permissions.txt"
if grep -q 'uses-permission:.*android.permission.' "$out/permissions.txt"; then exit 1; fi
cleanup() {
  adb logcat -d > "$out/session.log"
  adb shell wm size reset
  adb shell wm density reset
  adb shell cmd connectivity airplane-mode disable
}
trap cleanup EXIT
expect() {
  for i in $(seq 1 45); do
    adb logcat -d > "$out/session.log"
    if grep -qE "$1" "$out/session.log"; then return 0; fi
    sleep 1
  done
  echo "Expected game signal missing: $1"
  adb exec-out screencap -p > "$out/failure.png"
  exit 1
}
launch() {
  adb shell am start -W -n "$pkg/com.godot.game.GodotApp" | tee "$out/launch-$1.log"
  grep -q 'Status: ok' "$out/launch-$1.log"
  expect TK_TITLE
}
expect 'TK_ENTER Kingdom'
adb shell am force-stop "$pkg"
adb shell wm size 720x1280
adb shell wm density 320
adb shell cmd connectivity airplane-mode enable
test "$(adb shell settings get global airplane_mode_on | tr -d '\r')" = 1
adb shell pm clear "$pkg" | grep Success
adb logcat -c
launch compact
maestro test .maestro/godot-device/village.yaml --test-output-dir "$out/maestro"
for signal in 'TK_DANTE bond=30' 'TK_GATHER wood' 'TK_BUILD Farm' 'TK_RECRUIT 5' 'TK_SAVED slot=0 farm=2 army=5'; do expect "$signal"; done
cp "$out/session.log" "$out/gameplay.log"
adb shell am force-stop "$pkg"
adb logcat -c
launch reopen
adb shell input tap 640 465
expect 'TK_ENTER Kingdom slot=0 farm=2 army=5'
adb exec-out screencap -p > "$out/08-reopened.png"
adb shell uiautomator dump /sdcard/kingdom.xml
adb shell cat /sdcard/kingdom.xml > "$out/compact.xml"
adb shell dumpsys meminfo "$pkg" > "$out/memory.txt"
adb shell dumpsys gfxinfo "$pkg" framestats > "$out/rendering.txt"
adb shell pidof "$pkg"
adb logcat -d > "$out/session.log"
if grep -E 'ANR in com.slavs109.tinykingdom|Process: com.slavs109.tinykingdom,|SCRIPT ERROR|FATAL EXCEPTION.*Godot' "$out"/*.log; then exit 1; fi
