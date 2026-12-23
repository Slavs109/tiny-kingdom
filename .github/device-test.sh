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
adb shell am force-stop com.slavs109.tinykingdom; adb shell input keyevent HOME; sleep 2
adb shell wm size 720x1280
adb shell wm density 320
adb shell cmd connectivity airplane-mode enable
# The launcher restarts after a size change; launching an app before it settles is unreliable.
sleep 20
# The test driver sometimes gives up on "launch app" before Android is asked to open it.
# Such a run has tested nothing, so it is repeated, at most twice. Once the game has been
# displayed, any failure is a real one and stands.
for f in .maestro/kingdom.yaml .maestro/military.yaml .maestro/menus.yaml .maestro/story.yaml .maestro/heroes.yaml .maestro/lives.yaml .maestro/seasons.yaml; do
  name=$(basename "$f" .yaml)
  for try in 1 2 3; do
    adb shell am force-stop com.slavs109.tinykingdom; adb logcat -c || true; sleep 3
    if maestro test "$f" --test-output-dir "$out/$name-$try"; then break; fi
    if [ "$try" = 3 ] || adb logcat -d | grep -q "Displayed com.slavs109.tinykingdom"; then echo "Flow $name failed"; exit 1; fi
    echo "Flow $name: the driver never opened the game, repeating (attempt $try)"; adb shell am force-stop dev.mobile.maestro || true; sleep 15
  done
done
adb exec-out screencap -p > "$out/compact-final.png"
adb shell uiautomator dump /sdcard/tiny-kingdom.xml
adb shell cat /sdcard/tiny-kingdom.xml > "$out/compact-final.xml"

# Landscape, then a short soak with frame and memory numbers.
adb shell wm size reset; adb shell wm density reset
pkg=com.slavs109.tinykingdom
adb shell settings put system accelerometer_rotation 0
adb shell settings put system user_rotation 1; sleep 4
adb shell am start -W -n $pkg/.MainActivity | tee "$out/start-warm.txt"; sleep 6
adb exec-out screencap -p > "$out/landscape-menu.png"
adb shell settings put system user_rotation 0; sleep 3
for i in 1 2 3; do adb shell am force-stop $pkg; sleep 2; adb shell am start -W -n $pkg/.MainActivity | grep TotalTime; done | tee "$out/start-cold.txt"
sleep 12
adb exec-out screencap -p > "$out/menu.png"
maestro test .maestro/perf/soak.yaml --test-output-dir "$out/soak"
adb shell dumpsys gfxinfo $pkg reset > /dev/null
for i in 1 2 3 4 5 6; do adb shell input swipe 800 1300 300 1000 400; sleep 1; adb shell input swipe 300 1000 800 1300 400; sleep 1; done
adb shell dumpsys gfxinfo $pkg | head -40 | tee "$out/rendering.txt"
adb shell dumpsys meminfo $pkg | tee "$out/memory.txt" | grep -E "TOTAL|Graphics" || true
adb exec-out screencap -p > "$out/play.png"
adb shell input keyevent HOME; sleep 2
adb logcat -d | grep "TinyKingdom" | tail -5 | tee "$out/frames.txt" || true
if adb logcat -d | grep -E "FATAL EXCEPTION|ANR in $pkg"; then exit 1; fi
