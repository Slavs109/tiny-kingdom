# Testing report

Numbers below are from CI run 14 on 23 December 2026 (version 2.0.14, commit `7403eaa`). Later runs publish theirs to the `qa-evidence` branch.

## Results

| Check | Result |
| --- | --- |
| Gitleaks and Trivy | Passed |
| Android lint, release | Passed |
| Unit tests | 29 of 29. 9 for the economy, 20 that play the real game through its own touch input |
| APK signature | Verified. **Debug key**: a test build, not a release |
| Permissions requested | None |
| Android 15 emulator, 1080 x 2400 | 3 of 3 Maestro flows |
| Android 15 emulator, 360 x 640 dp, airplane mode | 3 of 3 Maestro flows |
| Rotation to landscape | Captured and reviewed |
| Crashes or ANRs of the app | None |

The Maestro flows cover founding a kingdom, upgrading, restart persistence, a refused conquest, recruiting, winning a battle, settings, achievements, credits, quests, panning, replacing and restoring a kingdom. Unit tests add version 1 saves, failed purchases, the eight-hour cap, a clock moved backwards, skipping a battle, pinch limits, control sizes on seven screens, and twenty minutes of simulated play.

## Measurements

| | Version 1 | Version 2 |
| --- | --- | --- |
| APK | under 0.1 MB | 8.7 MB |
| Cold start to first frame | 1.6 s, first launch after install | 0.55 to 0.63 s, three repeat launches; 1.04 s first launch after install |
| Memory, total PSS | 20 MB | 66 MB in play |
| App's own drawing work per frame | not measured | 0.6 ms on average |

Frame rate is **not proven**. The CI emulator has no graphics chip and draws in software, at about 130 ms a frame, so it says nothing about a phone. The 0.6 ms figure is only the time the app takes to issue its drawing. PSS leaves out image memory held by the graphics driver.

## Problems found and fixed

- Android covered the game with a "Viewing full screen" notice on first launch. The navigation bar is no longer hidden, so the notice does not appear.
- A close button reached 2 dp past the edge on 360 dp phones.
- Levels 14 and 15 looked the same as level 13.
- Cast shadows, flags and the great castle's tower were cut off or drawn wrong in the first renders.
- Raw emulator logs on the evidence branch tripped the secret scan. They were system log lines, not credentials. The branch now carries only screenshots, measurements and the APK.

## Not tested

A physical phone, battery use, real frame rate, TalkBack by a person, and how the audio sounds: levels were measured, but nobody has listened to it. Baseline profiles, Macrobenchmark and MobSF were not run.

## Emulator captures

| Version 1 | Version 2, same moment |
| --- | --- |
| ![](screenshots/before-v1.jpg) | ![](screenshots/after-hamlet-emulator.jpg) |

| Royal works | Barracks | Battle | Quests | 360 dp phone |
| --- | --- | --- | --- | --- |
| ![](screenshots/royal-works-emulator.jpg) | ![](screenshots/barracks-emulator.jpg) | ![](screenshots/battle-emulator.jpg) | ![](screenshots/quests-emulator.jpg) | ![](screenshots/compact-360dp-emulator.jpg) |
