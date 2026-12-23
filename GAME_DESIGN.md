# Tiny Kingdom
Core loop: collect resources, upgrade six buildings, recruit soldiers, conquer territories. Rules live in `Kingdom.java` and are unchanged from version 1: quadratic upgrade costs, housing capacity, eight-hour offline cap, deterministic conquest.

Additions around the loop: quests and achievements, both read from existing state; quests pay a little gold. Ornaments are a cosmetic use for gold. The battle scene is a replay of a result that is already decided and saved, so skipping it changes nothing.

Progress you can see: each building has five designs, at levels 1, 3, 6, 10 and 16, and gains one yard decoration per level up to 16. Beyond that only the level plaque changes. Lands 1 to 10 bring barracks, windmill, town hall, market, blacksmith, watchtowers, gate and walls, and clear the clouds from the edges of the map. Soldiers change at 4 and 10 lands.

Controls: tap, drag, pinch. All touch targets are at least 38 dp and most are 44 dp or larger.
Art: original, modelled in code and rendered from one camera and one sun. Audio: original score, ambience and effects.
Saves: SharedPreferences `kingdom`. Every version 1 key is kept. New keys sit beside them. One replaced kingdom is kept under `backup_*`.
Budgets: 30 MiB APK, 60 fps, 30 fps on Low, when idle for 20 s, or when the device falls behind.
Release: shared security and APK gates; review screenshots and play on a real phone before claiming visual quality.
