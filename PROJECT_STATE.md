# Project state

First playable build of the rebuild. Workflow stage: prototype, not passed. It needs a person to play it and say what was fun, confusing or boring; no one has yet.

Not measured: frame rate, memory and battery on a phone. No release signing key; builds are test-signed and each install needs the previous one removed, which erases its kingdom.

Next: owner playtest, then record it and the approval with `game-workflow.py`.

## Art polish (branch `art-polish`, from `rebuild` 37da233)

The owner asked for a new branch from this build with polished artwork. Rules and controls are unchanged.

- Scenery and buildings baked to one mesh each, with shingled roofs, timber framing, doors, windows, chimney smoke and worn earth.
- Two tree types, mottled ground, grass, flowers and pebbles, a deeper forest edge.
- Warmer sun, firelight glow, lower camera so faces show.
- Framed panels, drawn resource icons, building portraits on the Build menu. Farm card text shortened.
- Measured in the desktop engine (Godot 4.8 build, 1280x720), grown village by day: draw calls 1329 to 499, triangles 145k to 220k.
- Not measured: frame rate, memory or battery on a phone. The owner has not reviewed the look.
