# Testing report

Numbers below are from CI run 24 on 23 December 2026 (version 6.0.24, commit `574ff4a`). Later runs publish theirs to the `qa-evidence` branch.

## Results

| Check | Result |
| --- | --- |
| Gitleaks and Trivy | Passed |
| Android lint, release | Passed |
| Unit tests | 171 of 171 |
| APK signature | Verified. **Debug key**: a test build, not a release |
| Permissions requested | None |
| Android 15 emulator, 1080 x 2400 | 7 of 7 Maestro flows |
| Android 15 emulator, 360 x 640 dp, airplane mode | 7 of 7 Maestro flows |
| Rotation to landscape | Menu captured on the emulator; other landscape screens reviewed only in the desktop preview |
| Crashes or ANRs of the app | None |

On the emulator: starting from nothing, building a house and farm by hand, settlers arriving, restart persistence, recruiting, battles, a spell, the market, taxes, heroes, a mission, a villager, the almanac, the hunt screen and the closed realm. The flows never shoot an animal, and none reaches the fourth land, so hits in the hunt, letters, treaties, sieges, inheritance and most village events are covered by unit tests and the desktop preview only.

Unit tests add saves from version 1, older quest progress, every land's battle, defeat, fleeing, trading in circles, bandits, caravans over a restart, swapping kingdoms, control sizes on seven screens, and twenty minutes of simulated play.

## Measurements

| | Version 3.1 | Version 5.0 | Version 6.0 |
| --- | --- | --- | --- |
| APK | 12.4 MB | 13.7 MB | 14.4 MB |
| Cold start, three repeat launches | 0.95 to 1.30 s | 0.71 to 1.05 s | 0.65 to 0.95 s |
| Memory, total PSS | 92 to 96 MB | about 94 MB | 93 MB |

Frame rate is **not proven**. The CI emulator has no graphics chip and draws in software, so it says nothing about a phone.

## Problems found and fixed in version 3

- The forge could use up all the stone and leave no way to build. It now takes at most 40%.
- Squads hid behind the battle controls on a phone held sideways, and tall panels ran off the screen.
- Two tales left a king without goods no answer he could afford. Every choice now has a free one, and a test checks it.
- In runs 16 and 19 the test driver gave up before opening the game after the screen size changed. The script now closes the game first, and repeats a run only if the logs show the game was never opened. Run 20 needed no repeats.
- The first CI run failed: the battle flow waited for a target choice that a single foe squad does not need, and one app launch failed just after the emulator changed size, before the game started. The flow was corrected and the script now waits 20 s after the size change.

## Not tested

A physical phone, battery use, real frame rate, TalkBack by a person, and how the audio sounds: nobody has listened to it. The two new music tracks are untested by ear too. Difficulty was tuned with simulations, not by players. Baseline profiles, Macrobenchmark and MobSF were not run.

## Emulator captures

| Version 1 | Version 2 | Version 3 | Version 6 |
| --- | --- | --- | --- |
| ![](screenshots/before-v1.jpg) | ![](screenshots/v2-hamlet-emulator.jpg) | ![](screenshots/v3-hamlet-emulator.jpg) | ![](screenshots/v6-hamlet-emulator.jpg) |

| Story | Battle | Market | People | 360 dp phone |
| --- | --- | --- | --- | --- |
| ![](screenshots/story-emulator.jpg) | ![](screenshots/battle-emulator.jpg) | ![](screenshots/market-emulator.jpg) | ![](screenshots/people-emulator.jpg) | ![](screenshots/compact-360dp-emulator.jpg) |
