# Tiny Kingdom
Core loop: collect resources, upgrade six buildings, recruit soldiers, conquer territories.
Controls: native scrollable buttons; verify touch targets and accessibility on emulator.
Balance: quadratic upgrade costs, housing capacity, eight-hour offline cap.
Art: original Canvas village; no external assets or audio currently.
Saves: SharedPreferences, preserve existing keys and application ID.
Budgets: 30 MiB APK, target 60 FPS; measure before claiming.
Release: shared security and APK gates; review screenshots and real-device playtesting before claiming visual quality.

## Godot 4.5.1 branch acceptance
Keep the Java sources and existing Android identity. The branch must package assets/project.binary and the Godot engine, run simulation and UI tests, reject unsigned production artifacts, prove offline restart on the emulator and retain legacy files. Only the verified branch SHA can be released.

The legacy Java limit remains 30 MiB. Local unsigned Godot 4.5.1 export with both required architectures measured 63,954,086 bytes. The compressed ARM64 and x86-64 engine libraries alone measure 23,185,633 and 25,067,397 bytes respectively. The x86-64 emulator and ARM64 phones need both libraries to test the same artifact. The Godot caller therefore enforces a separate 64 MiB ceiling including signing, alignment, illustrations, fonts and sound. No Android performance target is assumed.
