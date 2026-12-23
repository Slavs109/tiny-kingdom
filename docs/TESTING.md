# Testing report

Numbers below are from CI run 20 on 23 December 2026 (version 3.1.20, commit `3283482`). Later runs publish theirs to the `qa-evidence` branch.

## Results

| Check | Result |
| --- | --- |
| Gitleaks and Trivy | Passed |
| Android lint, release | 0 errors |
| Unit tests | 66 of 66. 27 for the economy, battle and trade rules, 8 that read every line of the story and play every tale both ways, 31 that play the real game through its own touch input |
| APK signature | Verified. **Debug key**: a test build, not a release |
| Permissions requested | None |
| Android 15 emulator, 1080 x 2400 | 4 of 4 Maestro flows |
| Android 15 emulator, 360 x 640 dp, airplane mode | 4 of 4 Maestro flows |
| Rotation to landscape | Menu captured and reviewed on the emulator; other landscape screens reviewed only in the desktop preview |
| Crashes or ANRs of the app | None |

The Maestro flows cover founding, upgrading, restart persistence, a refused march, recruiting, a battle, selling at the market, the caravan and merchant pages, moving a worker, taxes, settings, achievements, credits, quests, panning, the new-kingdom confirmation, reading the first chapter, and replaying it from the chronicle. The emulator battle has one foe squad, so choosing between targets, and tales with a choice, are covered by unit tests and the preview only.

Unit tests add saves from version 1, older quest progress, every land's battle, defeat, fleeing, trading in circles, bandits, caravans over a restart, swapping kingdoms, control sizes on seven screens, and twenty minutes of simulated play.

## Measurements

| | Version 3.0 | Version 3.1 |
| --- | --- | --- |
| APK | 7.5 MB | 12.4 MB |
| Cold start to first frame, three repeat launches | 0.82 to 1.09 s | 0.95 to 1.30 s |
| Cold start, first launch after install | 1.51 s | 1.91 s |
| Memory, total PSS | 64 to 69 MB | 92 to 96 MB |
| App's own drawing work per frame | 0.9 ms on average | 1.3 ms on average |

Frame rate is **not proven**. The CI emulator has no graphics chip and draws in software, so it says nothing about a phone. The 1.3 ms figure is only the time the app takes to issue its drawing.

## Problems found and fixed in version 3

- The forge could use up all the stone and leave no way to build. It now takes at most 40%.
- Squads hid behind the battle controls on a phone held sideways, and tall panels ran off the screen.
- Two tales left a king without goods no answer he could afford. Every choice now has a free one, and a test checks it.
- In runs 16 and 19 the test driver gave up before opening the game after the screen size changed. The script now closes the game first, and repeats a run only if the logs show the game was never opened. Run 20 needed no repeats.
- The first CI run failed: the battle flow waited for a target choice that a single foe squad does not need, and one app launch failed just after the emulator changed size, before the game started. The flow was corrected and the script now waits 20 s after the size change.

## Not tested

A physical phone, battery use, real frame rate, TalkBack by a person, and how the audio sounds: nobody has listened to it. The two new music tracks are untested by ear too. Difficulty was tuned with simulations, not by players. Baseline profiles, Macrobenchmark and MobSF were not run.

## Emulator captures

| Version 1 | Version 2 | Version 3 |
| --- | --- | --- |
| ![](screenshots/before-v1.jpg) | ![](screenshots/v2-hamlet-emulator.jpg) | ![](screenshots/v3-hamlet-emulator.jpg) |

| Story | Battle | Market | People | 360 dp phone |
| --- | --- | --- | --- | --- |
| ![](screenshots/story-emulator.jpg) | ![](screenshots/battle-emulator.jpg) | ![](screenshots/market-emulator.jpg) | ![](screenshots/people-emulator.jpg) | ![](screenshots/compact-360dp-emulator.jpg) |
