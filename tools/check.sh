#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../godot"
engine="${G:-godot}"
mkdir -p ../build
log="../build/game-tests.log"
: > "$log"
run() {
    timeout 240 "$engine" --headless "$@" 2>&1 | tee -a "$log"
    if grep -E 'SCRIPT ERROR|ERROR:|Failed to load|Parse Error|Leaked instance' "$log"; then exit 1; fi
}
run --import
for file in *.gd tests/*.gd; do run --check-only -s "$file"; done
run -s tests/smoke.gd
run -s tests/display.gd
run -s tests/backup.gd
run -s tests/sandbox.gd
run -s tests/legacy.gd
run -s tests/pack.gd
run -s tests/passage.gd
run -s tests/hybrid.gd
run -s tests/routes.gd
run -s tests/plots.gd
run --fixed-fps 30 -s tests/practice.gd
run -s tests/regression.gd
run -s tests/systems.gd
run -s tests/beginning.gd
run -s tests/battle.gd
run -s tests/vfx_budget.gd
run -s tests/kingdom_3d.gd
run -s tests/saga.gd
run -s tests/vault.gd
run -s tests/gala.gd
run --fixed-fps 30 -s tests/scenes.gd
run -s tests/scrolls.gd
run -s tests/life.gd
run -s tests/citizens.gd
run -s tests/citizen_ai.gd
run -s tests/estate.gd
run -s tests/solid.gd
run --fixed-fps 30 -s tests/paper.gd
run --fixed-fps 30 -s tests/play.gd
run --quit-after 120
