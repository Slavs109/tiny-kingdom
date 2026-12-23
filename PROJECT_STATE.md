# Project state
Version 3 turns the game into a paper pop-up book and adds workers, taxes, iron, research, trade and turn-based battles. Version 3.1 adds the storylines, eight buildings, animals, six battle countries and a sharper map. Version 4 adds heroes, levels, gear, magic, status effects, mythical creatures, the Paper Tower, a daily gift and livelier acting. Version 5 starts Bram as a peasant and adds missions, errands, weapons, armour, artifacts, pets, rivals who remember, and villagers who live whole lives. Version 6 starts a new kingdom from nothing, lets settlers arrive and live by themselves, passes natures down the generations, and adds building stages, village events, seasons, weather that matters, hunting and six great houses. The application ID and all earlier save keys are unchanged. Native Java, Android canvas, no runtime dependency, no permissions.

Shared security and APK workflows are pinned to `554ad7bd9abe105b88c56cc54e63cfaf8f8523bd`. Pull requests are green on lint, unit tests and Maestro at two sizes; see docs/TESTING.md.

**Blocked:** no signed release exists. `main` has never published because the repository has no `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS` or `KEY_PASSWORD` secret. Once they are set, a push to `main` signs, tests and publishes `v6.0.<run>`.

Next: play on a real phone for frame rate, battery, sound balance and touch feel. Quality score withheld until then.
