#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../godot"
engine="${G:-godot}"
: "${ANDROID_HOME:?Set ANDROID_HOME}" "${VERSION_CODE:?Set VERSION_CODE}"
[[ $VERSION_CODE =~ ^[0-9]+$ ]]
mkdir -p ../build/game ../quality-diagnostics
apk="$PWD/../build/game/TinyKingdom-Godot-2.0.$VERSION_CODE.apk"
preset="$(mktemp)"
cp export_presets.cfg "$preset"
trap 'cp "$preset" export_presets.cfg; unlink "$preset"' EXIT
sed -i -e "s/^version\/code=.*/version\/code=$VERSION_CODE/" -e "s/^version\/name=.*/version\/name=\"2.0.$VERSION_CODE\"/" export_presets.cfg
"$engine" --headless --export-release Android "$apk" 2>&1 | tee ../quality-diagnostics/export.log
if grep -E 'SCRIPT ERROR|ERROR:' ../quality-diagnostics/export.log; then exit 1; fi
aapt="$(find "$ANDROID_HOME/build-tools" -name aapt | sort -V | tail -1)"
"$aapt" dump badging "$apk" > ../quality-diagnostics/godot-manifest.txt
"$aapt" dump permissions "$apk" | tee ../quality-diagnostics/godot-permissions.txt
grep "name='com.slavs109.tinykingdom' versionCode='$VERSION_CODE'" ../quality-diagnostics/godot-manifest.txt
grep "targetSdkVersion:'35'" ../quality-diagnostics/godot-manifest.txt
grep "sdkVersion:'24'" ../quality-diagnostics/godot-manifest.txt
# Vibration is the only permission this game asks for.
if grep -E 'uses-permission:.*android.permission.' ../quality-diagnostics/godot-permissions.txt | grep -v android.permission.VIBRATE; then exit 1; fi
unzip -Z1 "$apk" > ../quality-diagnostics/game-files.txt
for file in assets/project.binary assets/map.json lib/arm64-v8a/libgodot_android.so lib/x86_64/libgodot_android.so; do
    grep -Fx "$file" ../quality-diagnostics/game-files.txt
done
stat -c '%s bytes' "$apk"
# Godot 4.5.1's non-Gradle Vulkan manifest emits string booleans and breaks aapt.
# Keep GLES3 as the install-time minimum and explicitly prefer Mobile/Vulkan
# in the Android startup arguments. Require the real flags in the packaged APK.
unzip -p "$apk" assets/_cl_ | strings > ../quality-diagnostics/godot-args.txt
for arg in --rendering-method mobile --rendering-driver vulkan; do
  grep -Fx -- "$arg" ../quality-diagnostics/godot-args.txt
done
