#!/usr/bin/env bash
# Desktop preview: tools/preview/run.sh OUT WxH DENSITY SCENE...   e.g. mid,continue_kingdom,t=3
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"; root="$here/../.."; src="$root/app/src/main/java/com/slavs109/tinykingdom"; assets="$root/app/src/main/assets"
mkdir -p /tmp/pages /tmp/pv "$1"
python3 - "$assets/img" <<'PY'
import sys, os, glob
from PIL import Image
for f in glob.glob(sys.argv[1]+'/*.webp'):
    o = '/tmp/pages/'+os.path.basename(f)[:-5]+'.png'
    if not os.path.exists(o) or os.path.getmtime(o) < os.path.getmtime(f): Image.open(f).save(o, compress_level=1)
PY
javac -nowarn -d /tmp/pv "$src"/{Gfx,Sprite,Platform,Progress,World,Game,Kingdom,Battle,Trade,Puppet,Stage,Ui,Story,Theatre,Heroes,Gear,Rivals,Folk,Missions,Seasons,Realm,Hunt,Happening}.java "$here/Preview.java"
java -Xmx3g -cp /tmp/pv com.slavs109.tinykingdom.Preview "$assets" "$@"
