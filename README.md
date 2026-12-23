# Tiny Kingdom

You start with nothing: a peasant, a field of weeds and two empty hands. Chop, dig and forage until the first house stands, and people come by themselves, find work, marry, raise children who take after them, and grow old without being told to. A small medieval kingdom that lives in your pocket. Everything in it is cut from paper. Put your people to work, set the taxes, trade with five towns, lead heroes, hatch dragons, cast spells, win the vale one turn-based battle at a time, and find out who tore the last page out of the book. Offline, no ads, no purchases, no permissions.

![The kingdom](docs/screenshots/kingdom.jpg)

The pictures here are the game's own code run by the desktop preview, to show later parts of the game. Emulator captures and the version 1 screen are in [docs/TESTING.md](docs/TESTING.md).

| Menu | Story | Battle | Night |
| --- | --- | --- | --- |
| ![](docs/screenshots/menu.jpg) | ![](docs/screenshots/story.jpg) | ![](docs/screenshots/battle.jpg) | ![](docs/screenshots/night.jpg) |

| Summon | Spell | Heroes | Creatures |
| --- | --- | --- | --- |
| ![](docs/screenshots/summon.jpg) | ![](docs/screenshots/spell.jpg) | ![](docs/screenshots/heroes.jpg) | ![](docs/screenshots/creatures.jpg) |

| From nothing | Building | Winter | Realm | Hunt |
| --- | --- | --- | --- | --- |
| ![](docs/screenshots/start.jpg) | ![](docs/screenshots/building.jpg) | ![](docs/screenshots/winter.jpg) | ![](docs/screenshots/realm.jpg) | ![](docs/screenshots/hunt.jpg) |

| Lives | Rivals | Missions | Pets |
| --- | --- | --- | --- |
| ![](docs/screenshots/lives.jpg) | ![](docs/screenshots/rivals.jpg) | ![](docs/screenshots/missions.jpg) | ![](docs/screenshots/pets.jpg) |

## How it is built

Native Java and the Android canvas. There is no game engine and no runtime dependency.

| File | Role |
| --- | --- |
| `Kingdom` | Goods, workers, taxes, happiness, research, army. |
| `Battle` | Turn-based battle rules. |
| `Heroes` | Everything that levels up: crown, heroes, gear, troops, spells, creatures, the tower, the daily gift. |
| `Folk` | The villagers: born, schooled, married, at work, grown old, and what they remember. |
| `Seasons` | One clock for the year, day and night, and the weather, and what they do to crops and work. |
| `Happening` | Village events; what each person does comes from their own two traits. |
| `Hunt` | Half a minute, eight arrows, and a herd that can run out. |
| `Realm` | Six great houses: letters, treaties, marriages, wars, honour. |
| `Rivals` | Captains who got away and hold a grudge. |
| `Missions` | Roads for heroes alone, three fights each. |
| `Gear` | Weapons, armour, artifacts and the bag. |
| `Trade` | Market prices, caravans, the travelling merchant. |
| `Progress` | Building designs, landmarks, quests, achievements, ornaments. |
| `World` | The valley: camera, townsfolk, light, weather. |
| `Story` | The tales in `assets/story.txt`: when they can be told, choices, rewards. |
| `Theatre` | Plays a tale on the paper stage. |
| `Stage` | The paper theatre that plays battles. |
| `Puppet` | Jointed paper people, animated in code. |
| `Ui` | Buttons, panels, lists. |
| `Game` | Screens, saves, touch. |
| `Gfx`, `Platform` | The only two seams to the device. |
| `MainActivity`, `GameView`, `AndroidGfx`, `Pages`, `Audio` | The Android side of those seams. |

Everything except the last row is plain Java, so the unit tests play the real game through its own touch input, and `tools/preview/run.sh` renders any screen on a desktop:

```
tools/preview/run.sh /tmp/shots 1080x2280 2.625 mid,continue_kingdom,t=3
```

Controls are drawn on one canvas and exposed as virtual views, so TalkBack and Maestro can use them.

## Art and sound

All art is drawn in code in `tools/art`. Rebuild it, in about ten minutes, with:

```
pip install cairocffi opencv-python-headless pillow numpy fonttools
export ART_OUT=/some/folder           # needs fonts/title.ttf inside
cd tools/art && python3 pack.py ../../app/src/main/assets ../../app/src/main/res
```

`tools/art/audio.py` composes the score and synthesises the effects. Licences are in [ASSETS.md](ASSETS.md).

## Release

Pushes to `main` run the shared workflow in `Slavs109/android-build-tools`: lint, unit tests, signing, emulator checks, Maestro, then a GitHub Release. It needs the repository secrets `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS` and `KEY_PASSWORD`. Pull requests build a debug-signed APK and push screenshots and measurements to the `qa-evidence` branch.
