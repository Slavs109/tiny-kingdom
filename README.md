# Tiny Kingdom

A small medieval kingdom that lives in your pocket. Raise six trades from thatched huts to a royal seat, house and arm your soldiers, and win the vale one land at a time. Offline, no ads, no purchases, no permissions.

![The kingdom](docs/screenshots/kingdom.jpg)

The first four pictures are the game's own code run by the desktop preview, to show a late-game kingdom. Emulator captures and the version 1 screen are in [docs/TESTING.md](docs/TESTING.md).

| Menu | Night | Conquest |
| --- | --- | --- |
| ![](docs/screenshots/menu.jpg) | ![](docs/screenshots/night.jpg) | ![](docs/screenshots/victory.jpg) |

## How it is built

Native Java and the Android canvas. There is no game engine and no runtime dependency.

| File | Role |
| --- | --- |
| `Kingdom` | The economy. Unchanged since version 1. |
| `Progress` | Building designs, landmarks, quests, achievements, ornaments. |
| `World` | The valley: camera, townsfolk, light, weather, battles. |
| `Game` | Screens, interface, saves, touch. |
| `Gfx`, `Platform` | The only two seams to the device. |
| `MainActivity`, `GameView`, `AndroidGfx`, `Pages`, `Audio` | The Android side of those seams. |

Everything except the last row is plain Java, so the unit tests play the real game through its own touch input, and `tools/preview/run.sh` renders any screen on a desktop:

```
tools/preview/run.sh /tmp/shots 1080x2280 2.625 mid,continue_kingdom,t=3
```

Controls are drawn on one canvas and exposed as virtual views, so TalkBack and Maestro can use them.

## Art and sound

All art is modelled in code in `tools/art` and rendered with Blender. Rebuild it with:

```
pip install bpy opencv-python-headless pillow numpy
export ART_OUT=/some/folder           # needs fonts/title.ttf inside
cd tools/art && python3 people.py && python3 props.py && python3 render_buildings.py && python3 terrain.py && python3 ui.py
python3 pack.py ../../app/src/main/assets && python3 icon.py ../../app/src/main/res
```

`tools/art/audio.py` composes the score and synthesises the effects. Licences are in [ASSETS.md](ASSETS.md).

## Release

Pushes to `main` run the shared workflow in `Slavs109/android-build-tools`: lint, unit tests, signing, emulator checks, Maestro, then a GitHub Release. It needs the repository secrets `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS` and `KEY_PASSWORD`. Pull requests build a debug-signed APK and push screenshots and measurements to the `qa-evidence` branch.
