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
named() { # named LABEL PAGE PATTERN; resolve actual displayed button center from layout trace.
  local label="$1" page="$2" pattern="$3" coords i
  for i in $(seq 1 30); do
    adb logcat -d > "$log"
    coords="$(grep -F "TK_UI_BUTTON $page|$label|" "$log" | tail -1 | awk -F'|' '{print $(NF-1),$NF}' || true)"
    if [[ "$coords" =~ ^[0-9]+\ [0-9]+$ ]]; then
      read -r x y <<< "$coords"
      step "$label" "$x" "$y" "$pattern" 40
      return
    fi
    sleep 1
  done
  echo "No displayed control $page / $label"; shot "failure-layout"; exit 1
}
again() { # again BEFORE PATTERN SECONDS : wait until the game has reported PATTERN more than BEFORE times
  local i
  for i in $(seq 1 "$3"); do
    if [[ "$(count "$2")" -gt "$1" ]]; then return 0; fi
    sleep 1
  done
  echo "Expected one more of: $2"; shot failure; exit 1
}
drag() { # drag X FROM_Y TO_Y : a slow finger, so the page stops where the finger does
  local x a b
  read -r x a b < <(awk -v x="$1" -v a="$2" -v b="$3" -v s="$scale" -v l="$left" -v t="$top" 'BEGIN{printf "%d %d %d\n",x*s+l,a*s+t,b*s+t}')
  adb shell input swipe "$x" "$a" "$x" "$b" 2500; sleep 3
}
seek() { # seek NAME X PATTERN Y... : how far a page glides depends on the frame rate, so try these heights from the top down
  local name="$1" x="$2" want="$3" before y i; shift 3
  before="$(count "$want")"
  for y in "$@"; do
    tap "$x" "$y"
    for i in 1 2 3 4 5 6; do
      sleep 1
      if [[ "$(count "$want")" -gt "$before" ]]; then echo "ok   $name (at $y)"; return 0; fi
    done
  done
  echo "No $name in column $x gave: $want"; shot "failure-$name"; exit 1
}
fight() { # fight NAME : from the town to a patrol, a picture in the middle of it, and to the end
  local over; over="$(count 'TK_FIGHT over')"
  step "$1-world" 296 670 'TK_PAGE Atlas'
  step "$1-wilds" 636 523 'TK_PAGE Explore'
  step "$1-patrol" 636 506 'TK_FIGHT begin' 60
  sleep 6; drawn "$1"
  step "$1-auto" 103 663 "TK_AUTO true" 60
  again "$over" 'TK_FIGHT over' 240
  sleep 16; drawn "$1-after"
}
launch() {
  adb shell am start -W -n "$pkg/com.godot.game.GodotApp" | tee "$out/launch-$1.log"
  grep -q 'Status: ok' "$out/launch-$1.log"
  expect TK_TITLE 90; sleep 2; hint
}
reign() { step new-kingdom 640 372 'TK_PAGE Create'; drawn "$1-create"; step begin 640 387 'TK_TALE begin' 40; sleep 3; drawn "$1-story"; step skip 1194 62 'TK_TALE over' 60; sleep 6; }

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
# Farm-first progression: harvest, sell, and pay for the cottage using the real touchscreen.
step farm 672 670 'TK_PAGE Fields'; drawn compact-farm
named 'Harvest ripe crops' Fields 'TK_FARM_HARVEST [1-9]'; drawn compact-harvest
named 'Sell produce' Fields 'TK_PAGE Goods'
named 'Sell all wheat' Goods 'TK_FARM_SALE [1-9]'; drawn compact-sale
named Back Goods 'TK_HUD'
step builders 108 670 'TK_PAGE Build'; drawn compact-builders
named 'Build  •  10 gold' Build 'TK_PAGE Site'
named 'Begin construction' Site 'TK_BUILD House'; sleep 3; drawn compact-roof
expect 'TK_FINISHED House level=1' 180
expect 'TK_SETTLER 1' 180; sleep 6; drawn compact-settlers
step kingdom 484 670 'TK_PAGE Kingdom'; drawn compact-kingdom
step pets 951 454 'TK_PAGE Dante'; drawn compact-pets
step fetch 400 475 'TK_DANTE bond='; sleep 5; drawn compact-fetch
sleep 25
step kingdom2 484 670 'TK_PAGE Kingdom'
step court 951 270 'TK_PAGE Court'
named Townfolk Court 'TK_PAGE People'
named Mara People 'TK_PAGE Record'
named 'Go and talk' Record 'TK_PAGE Audience'; sleep 6; drawn compact-talk
named topic Audience 'TK_TALK [a-z]+ '; sleep 3; drawn compact-choices
named response Audience 'TK_TALK [a-z]+:[a-z]+'
named 'Goodbye.' Audience 'TK_HUD'
sleep 2; fight compact-battle

# The other art style: chosen by hand in Settings, then the same town and a fight in it.
# Android's status bar sometimes lies over the top 48 pixels and takes the tap, so press the lower part of the button.
step pause 1218 62 'TK_PAGE Pause'
step settings 636 565 'TK_PAGE Settings'
drag 634 590 340
# Above this card the column holds only the sound bars, which do not answer a tap.
seek look 634 'TK_LOOK painted' 200 285 370 455 540 600; sleep 1; drawn painted-settings
step back 1068 100 'TK_PAGE Pause'
step back2 1068 100 'TK_HUD'; sleep 4; drawn painted-town
fight painted-battle
adb shell dumpsys meminfo "$pkg" > "$out/painted-memory.txt"
adb shell input keyevent 3
expect 'TK_SAVED slot=0'
sleep 2; cp "$log" "$out/gameplay.log"

# 3. Killed, reopened, still there.
adb shell am force-stop "$pkg"; adb logcat -c
launch reopen
expect 'TK_LOOK painted' 5; echo "ok   the art style is remembered"
step continue 640 464 'TK_ENTER Kingdom slot=0' 40
expect 'TK_FRAMES Village' 120
sleep 4; drawn painted-reopened
adb shell dumpsys meminfo "$pkg" > "$out/memory.txt"
adb shell pidof "$pkg"
count . >/dev/null; cp "$log" "$out/reopen.log"
grep -h 'TK_FRAMES' "$out"/wide.log "$out"/reopen.log | tee "$out/frames.txt"
if grep -hE 'ANR in com.slavs109.tinykingdom|Process: com.slavs109.tinykingdom,|SCRIPT ERROR|FATAL EXCEPTION.*Godot|Program linking failed|E godot +: ERROR:' "$out"/wide.log "$out"/gameplay.log "$out"/reopen.log; then exit 1; fi
