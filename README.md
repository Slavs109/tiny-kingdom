# Tiny Kingdom

A small medieval kingdom that lives in your pocket. Everything in it is cut from paper. Put your people to work, set the taxes, trade with five towns, and win the vale one turn-based battle at a time. Offline, no ads, no purchases, no permissions.

![The kingdom](docs/screenshots/kingdom.jpg)

The pictures here are the game's own code run by the desktop preview, to show later parts of the game. Emulator captures and the version 1 screen are in [docs/TESTING.md](docs/TESTING.md).

| Menu | Battle | Trade | Night |
| --- | --- | --- | --- |
| ![](docs/screenshots/menu.jpg) | ![](docs/screenshots/battle.jpg) | ![](docs/screenshots/trade.jpg) | ![](docs/screenshots/night.jpg) |

## How it is built

Native Java and the Android canvas. There is no game engine and no runtime dependency.

| File | Role |
| --- | --- |
| `Kingdom` | Goods, workers, taxes, happiness, research, army. |
| `Battle` | Turn-based battle rules. |
| `Trade` | Market prices, caravans, the travelling merchant. |
| `Progress` | Building designs, landmarks, quests, achievements, ornaments. |
| `World` | The valley: camera, townsfolk, light, weather. |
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

All art is drawn in code in `tools/art`. Rebuild it, in about three minutes, with:

```
pip install cairocffi opencv-python-headless pillow numpy fonttools
export ART_OUT=/some/folder           # needs fonts/title.ttf inside
cd tools/art && python3 pack.py ../../app/src/main/assets ../../app/src/main/res
```

`tools/art/audio.py` composes the score and synthesises the effects. Licences are in [ASSETS.md](ASSETS.md).

## Release

Pushes to `main` run the shared workflow in `Slavs109/android-build-tools`: lint, unit tests, signing, emulator checks, Maestro, then a GitHub Release. It needs the repository secrets `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS` and `KEY_PASSWORD`. Pull requests build a debug-signed APK and push screenshots and measurements to the `qa-evidence` branch.
