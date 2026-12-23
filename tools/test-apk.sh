#!/usr/bin/env bash
# Emulator test only. Nothing in this directory is eligible for release.
set -euo pipefail
: "${ANDROID_HOME:?}" "${VERSION_CODE:?}" "${RUNNER_TEMP:?}"
bash tools/export.sh
testdir="$(mktemp -d "$RUNNER_TEMP/kingdom.XXXXXX")"
unsigned="build/game/TinyKingdom-Godot-2.0.$VERSION_CODE.apk"
dest="build/qa/TinyKingdom-TEST-ONLY-$VERSION_CODE.apk"
mkdir -p build/qa
tools="$(find "$ANDROID_HOME/build-tools" -name apksigner | sort -V | tail -1)"
"$(dirname "$tools")/zipalign" -f -P 16 4 "$unsigned" "$testdir/aligned.apk"
umask 077
testpass="$(openssl rand -hex 24)"
export testpass
keytool -genkeypair -alias isolated-test -keystore "$testdir/test.p12" -storepass:env testpass \
  -keyalg RSA -keysize 2048 -dname "CN=Tiny Kingdom Emulator Test Only" -validity 2
"$tools" sign --ks "$testdir/test.p12" --ks-pass env:testpass --out "$dest" "$testdir/aligned.apk"
unlink "$testdir/test.p12"
"$tools" verify --verbose --print-certs "$dest"
