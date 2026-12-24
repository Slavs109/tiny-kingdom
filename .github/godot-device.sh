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
if grep 'uses-permission:.*android.permission.' "$out/permissions.txt" | grep -qv android.permission.VIBRATE; then exit 1; fi
cleanup() {
  adb logcat -d > "$out/last.log" || true
  adb shell wm size reset
  adb shell wm density reset
  adb shell cmd connectivity airplane-mode disable
}
trap cleanup EXIT
# The emulator's own home screen stalls on this CPU-only machine and its dialog covers the game.
# Dialogs are hidden here only; a freeze of the game itself still fails in the log check below.
adb shell settings put global hide_error_dialogs 1
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell am force-stop com.google.android.apps.nexuslauncher || true
shot() { adb exec-out screencap -p > "$out/$1.png"; }
drawn() { # A flat black screen packs into a few kilobytes; the painted game does not.
  shot "$1"
  local size; size="$(stat -c %s "$out/$1.png")"
  if [[ "$size" -lt 150000 ]]; then echo "$1 is blank or covered ($size bytes)"; exit 1; fi
  echo "ok   $1 is drawn ($size bytes)"
}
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
    for i in $(seq 1 "${5:-20}"); do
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
reign() { step new-kingdom 640 372 'TK_PAGE Create'; drawn "$1-create"; step begin 640 387 'TK_TALE begin' 40; sleep 3; drawn "$1-story"; step skip 1194 49 'TK_TALE over' 60; sleep 6; }

# 1. A wide phone, a fresh kingdom.
adb shell am force-stop "$pkg"; adb shell pm clear "$pkg" | grep Success; adb logcat -c
# A 20:9 phone at 1600x720: the same shape as the emulated Pixel, light enough to draw without a GPU.
adb shell wm size 720x1600; adb shell wm density 280
launch wide; measure; drawn wide-title
reign wide
expect 'TK_FRAMES Village' 120
sleep 4; drawn wide-village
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
# The view follows the ruler, so each spot is where it lands once the last errand is done.
step chop 205 382 'TK_GATHER wood' 60
for n in 2 3; do step chop$n 579 256 'TK_GATHER wood' 60; done
step dig 1172 408 'TK_GATHER stone' 60
step forage 1127 241 'TK_GATHER food' 60
step forage2 701 256 'TK_GATHER food' 60
sleep 3; drawn compact-gather
step action 1166 512 'TK_GATHER food' 60
step builders 108 670 'TK_PAGE Build'; drawn compact-builders
step house 948 244 'TK_PAGE Site'
step raise 640 363 'TK_BUILD House'; sleep 3; drawn compact-roof
expect 'TK_FINISHED House level=1' 120
expect 'TK_SETTLER 1' 120; sleep 6; drawn compact-settlers
step kingdom 484 670 'TK_PAGE Kingdom'; drawn compact-kingdom
step pets 958 487 'TK_PAGE Dante'; drawn compact-pets
step fetch 401 380 'TK_DANTE bond=30'; sleep 5; drawn compact-fetch
sleep 25
step kingdom2 484 670 'TK_PAGE Kingdom'
step court 958 281 'TK_PAGE Court'
step people 949 279 'TK_PAGE People'
step person 640 175 'TK_PAGE Record'
step talk 636 336 'TK_PAGE Audience'; sleep 6; drawn compact-talk
step ask 216 529 'TK_TALK mood'; sleep 3; drawn compact-choices
step reply 320 584 'TK_TALK mood:kind'
step bye 1052 669 'TK_HUD'
step kingdom3 484 670 'TK_PAGE Kingdom'
step company 641 281 'TK_PAGE Company'
step wilds 640 441 'TK_PAGE Explore'
step patrol 640 279 'TK_FIGHT begin' 60
expect 'TK_FIGHT over' 200; sleep 16; drawn compact-after-battle
# The action button: whatever is in reach, or a friendly word that nothing is.
adb shell input tap 1166 512; sleep 4; drawn compact-action
adb shell input keyevent 3
expect 'TK_SAVED slot=0'
sleep 2; cp "$log" "$out/gameplay.log"

# 3. Killed, reopened, still there.
adb shell am force-stop "$pkg"; adb logcat -c
launch reopen
step continue 640 464 'TK_ENTER Kingdom slot=0' 40
expect 'TK_FRAMES Village' 120
drawn compact-reopened
adb shell dumpsys meminfo "$pkg" > "$out/memory.txt"
adb shell pidof "$pkg"
count . >/dev/null; cp "$log" "$out/reopen.log"
grep -h 'TK_FRAMES' "$out"/wide.log "$out"/reopen.log | tee "$out/frames.txt"
if grep -hE 'ANR in com.slavs109.tinykingdom|Process: com.slavs109.tinykingdom,|SCRIPT ERROR|FATAL EXCEPTION.*Godot|Program linking failed|E godot +: ERROR:' "$out"/wide.log "$out"/gameplay.log "$out"/reopen.log; then exit 1; fi
