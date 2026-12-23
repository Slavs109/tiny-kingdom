#!/usr/bin/env bash
# Plays the game on the emulator. A tap only counts when the game logs what it did.
set -euo pipefail
out=emulator-diagnostics/godot
mkdir -p "$out"
pkg=com.slavs109.tinykingdom
log="$out/session.log"
apk="$(find dist -name '*.apk' -print -quit)"
tools="$(find "$ANDROID_HOME/build-tools" -name aapt | sort -V | tail -1)"
"$tools" dump permissions "$apk" > "$out/permissions.txt"
if grep -q 'uses-permission:.*android.permission.' "$out/permissions.txt"; then exit 1; fi
cleanup() {
  adb logcat -d > "$out/last.log" || true
  adb shell wm size reset
  adb shell wm density reset
  adb shell cmd connectivity airplane-mode disable
}
trap cleanup EXIT
shot() { adb exec-out screencap -p > "$out/$1.png"; }
count() { adb logcat -d > "$log"; grep -cE "$1" "$log" || true; }
hint() { # Android shows a one-time full-screen notice that eats taps.
  local box
  box="$(adb shell uiautomator dump /dev/tty 2>/dev/null | tr '>' '\n' | grep -m1 'text="Got it"' | grep -o 'bounds="[^"]*"' | grep -o '[0-9]*' | tr '\n' ' ' || true)"
  set -- $box
  if [[ $# -eq 4 ]]; then echo "Closing Android's full-screen notice"; adb shell input tap $((($1 + $3) / 2)) $((($2 + $4) / 2)); sleep 2; fi
}
expect() { # expect PATTERN [SECONDS]
  local i
  for i in $(seq 1 "${2:-60}"); do
    if [[ "$(count "$1")" -gt 0 ]]; then return 0; fi
    sleep 1
  done
  echo "Expected game signal missing: $1"; shot failure; exit 1
}
measure() { # The game is 1280 by 720, centred on whatever screen this is.
  local size w h
  size="$(adb shell wm size | tail -1 | tr -d '\r' | grep -o '[0-9]*x[0-9]*')"
  w="${size#*x}"; h="${size%x*}"; if [[ $w -lt $h ]]; then local q=$w; w=$h; h=$q; fi
  read -r scale left top < <(awk -v w="$w" -v h="$h" 'BEGIN{s=w/1280; if (h/720<s) s=h/720; print s,(w-1280*s)/2,(h-720*s)/2}')
  echo "Screen ${w}x$h, scale $scale, left $left, top $top"
}
tap() { adb shell input tap "$(awk -v a="$1" -v s="$scale" -v o="$left" 'BEGIN{printf "%d",a*s+o}')" "$(awk -v a="$2" -v s="$scale" -v o="$top" 'BEGIN{printf "%d",a*s+o}')"; }
step() { # step NAME X Y PATTERN [SECONDS] : tap until the game reports PATTERN once more than before
  local before try i
  before="$(count "$4")"
  for try in 1 2 3; do
    tap "$2" "$3"
    for i in $(seq 1 "${5:-10}"); do
      sleep 1
      if [[ "$(count "$4")" -gt "$before" ]]; then echo "ok   $1 (try $try)"; return 0; fi
    done
    echo "slow $1, try $try"; hint
  done
  echo "Tapping $1 at $2,$3 never gave: $4"; shot "failure-$1"; exit 1
}
launch() {
  adb shell am start -W -n "$pkg/com.godot.game.GodotApp" | tee "$out/launch-$1.log"
  grep -q 'Status: ok' "$out/launch-$1.log"
  expect TK_TITLE 90; sleep 2; hint
}
reign() { step new-kingdom 640 372 'TK_PAGE Create'; shot "$1-create"; step begin 640 482 'TK_ENTER Kingdom' 20; }

# 1. The phone's own size, a fresh kingdom.
adb shell am force-stop "$pkg"; adb shell pm clear "$pkg" | grep Success; adb logcat -c
launch wide; measure; shot wide-title
reign wide
expect 'TK_FRAMES Village' 120
sleep 4; shot wide-village
cp "$log" "$out/wide.log"
adb shell dumpsys meminfo "$pkg" > "$out/wide-memory.txt"

# 2. A small phone with no network.
adb shell am force-stop "$pkg"
adb shell wm size 720x1280; adb shell wm density 320
adb shell cmd connectivity airplane-mode enable
test "$(adb shell settings get global airplane_mode_on | tr -d '\r')" = 1
adb shell pm clear "$pkg" | grep Success; adb logcat -c
launch compact; measure
reign compact
step dante 1086 50 'TK_PAGE Dante'
step fetch 435 360 'TK_DANTE bond=30'; shot compact-dante
step back 1068 100 'TK_HUD'
step chop 102 330 'TK_GATHER wood' 20; shot compact-gather
adb shell input keyevent 3
expect 'TK_SAVED slot=0'
sleep 2; cp "$log" "$out/gameplay.log"

# 3. Killed, reopened, still there.
adb shell am force-stop "$pkg"; adb logcat -c
launch reopen
step continue 640 464 'TK_ENTER Kingdom slot=0' 20
expect 'TK_FRAMES Village' 120
shot compact-reopened
adb shell dumpsys meminfo "$pkg" > "$out/memory.txt"
adb shell pidof "$pkg"
count . >/dev/null; cp "$log" "$out/reopen.log"
grep -h 'TK_FRAMES' "$out"/wide.log "$out"/reopen.log | tee "$out/frames.txt"
if grep -hE 'ANR in com.slavs109.tinykingdom|Process: com.slavs109.tinykingdom,|SCRIPT ERROR|FATAL EXCEPTION.*Godot|Program linking failed|E godot +: ERROR:' "$out"/wide.log "$out"/gameplay.log "$out"/reopen.log; then exit 1; fi
