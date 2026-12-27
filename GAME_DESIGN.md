# Tiny Kingdom (rebuild): concept

Status: concept approved 2026-12-26 ("Ok make them game yourself. You decide everything"). Items marked (proposed) were then decided by the builder under that delegation.

## Decided by the owner (2026-12-26)
- Rebuild from scratch. The current game stays as it is.
- The one thing to do brilliantly first: building from nothing.
- Look: the 3D chibi citizen atlas style.
- Fresh start: no saves carried over.

Kept from earlier decisions: play from above, offline, no ads, pay-to-win or mandatory subscription.

## Hook (proposed)
Light one fire in an empty valley. Everyone and everything that follows is there because of you.

## Core loop (proposed)
1. Pick a settler up and set them to a tree, rock or berry bush.
2. Spend what they bring on one building, placed where you choose.
3. The building draws a new person or unlocks a new job.
4. Set them to work, which frees you to plan the next thing.

The settlement must visibly change after every building. Night and cold give a deadline, without a fail screen.

## Audience and session (proposed)
Someone on a phone who likes calm builders with some stakes. 5 to 10 minute sessions, landscape, one hand where possible.

## First build
One valley. Wood, stone and food. Campfire, hut, farm, wood lodge, stone shed, storehouse, well, Great Hall. Up to 13 settlers. Day and night. Save and reload. It uses the citizen art already, ahead of the workflow's plain-shapes stage, at the owner's request for a finished game.

## Out of scope until building is fun
Combat, romance, aging and generations, trade, festivals, story, pets, dragons, interiors.

## Targets to test
- First building placed within 60 seconds, with no written tutorial.
- A visible change or a new choice at least every 90 seconds in the first 10 minutes.
- A player can say what they want to do next at any pause.

## Technical (proposed)
Godot 4.5. Separate app ID `com.slavs109.tinykingdom.rebuild`, so it installs beside the current game.
Art comes later from Slavs109/Sprite-studio, branch `character-library` (6b2c8db). Its own validation report says it is close to the atlas but not an exact match, has not run on a phone, and uses about 10-20k triangles and 11 draw calls per citizen. The vertical slice must measure and reduce that.
