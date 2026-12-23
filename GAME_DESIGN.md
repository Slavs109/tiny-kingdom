# Tiny Kingdom
Core loop: people make goods, goods raise buildings and soldiers, battles win lands, lands open new parts of the game. Rules live in `Kingdom`, `Battle` and `Trade`; nothing there knows about drawing.

**Economy.** Gold, wood, stone, food and iron. Output is building level x workers x happiness, and each extra worker adds a little less. "Auto" shares the work evenly, so managing it is optional. Taxes trade gold for happiness, which moves work speed between 76% and 116%. Soldiers and people eat. Forge from 3 lands; it can never take more than 40% of the wood and stone coming in. Buildings need iron from level 8. School from 5 lands: six studies, three steps each. Eight-hour offline cap.

**Trade.** From 2 lands. Market prices drift every minute, move with what you buy and sell, and never pay for trading in circles. Caravans take 3 minutes to 2 hours to five towns; spearmen can escort them against bandits, who take part of the pay, never all. A merchant brings three swaps every ten minutes. Ornaments cost gold and add happiness.

**Battle.** Turn-based. Spears beat horses, horses beat bows, bows beat spears. Each squad may attack, use its special, guard or rally; specials cost courage. A tap as the ring closes strengthens a blow or softens one. Every fifth land has a champion. Auto and Flee are always there. A lost battle costs no land, and three in ten of the fallen recover. The odds are shown before you march.

**Heroes.** Seven, met through the story, at five lands, or by a kind answer. One leads the army as a squad of its own. Everyone who has joined learns from battles, those at home half as much. Three skills each, at levels 1, 5 and 12. Weapons and armour are forged from iron and stardust. Troops earn veteran ranks, and a second special at rank 3.

**Magic.** Six spells, learned as the crown rises (levels 2, 3, 4, 6, 9, 13) and studied with stardust. One spell a round, paid in mana, and it does not use a turn. Effects: burning, frozen or stunned (misses one turn; champions shake off repeats), weakened, shielded, roused.

**Creatures.** Griffin, dragon, yeti, unicorn, leviathan and phoenix each guard a land. Beaten, they leave an egg to hatch and feed. The one that travels with the army can be called when its bond is full, which rounds and perfect taps fill. They live in the valley and grow with their level.

**Levels.** Building, battles, quests, tales, studies and trade raise the crown, which pays gold and stardust. The Paper Tower (from 4 lands) is an endless ladder of staged battles that costs no food or soldiers. One gift a day in a cycle of seven; a missed day never resets it. Nothing is sold: stardust only comes from playing. Older saves start at the levels their victories would have earned.

**Story.** 66 tales in `assets/story.txt`, a plain text script whose rules are at the top of the file. A main story of 19 chapters follows the lands won, from the missing last page to Mother Inkblot's real name. Nine townsfolk have three-part tales tied to their building or trade. Twenty visitors call at the square every few minutes of play. Tales with a choice change goods, happiness or a later scene; at least one answer is always free. Six torn pages each give a small lasting bonus. Everything can be skipped, and replayed from the chronicle without paying twice. A star over somebody's head means a tale is ready.

**Countries.** Battles move every five lands: hills, marsh, snow, forest, coast, the Ink Country, each with its champion.

Progress you can see: each building has five designs, at levels 1, 3, 6, 10 and 16. Lands 1 to 12 bring sixteen landmarks, from the barracks to the library. Named people move in as their tales are told. Animals, balloons, butterflies and chatter fill the valley. 35 quests, 30 achievements.

Look: a paper pop-up book. Figures wave, dance, laugh, yawn, bow, look about and hop while they wait. Puppets are jointed paper pieces moved every frame, so there are no sprite frames to step through. Buildings fold up, panels unfold, battles play in a toy theatre. Original art only; no characters, names or marks from other games.
Controls: tap, drag, pinch. Touch targets are at least 38 dp, except that tall panels shrink to fit a phone held sideways.
Saves: SharedPreferences `kingdom`. Every key from versions 1 to 3 is kept and new keys sit beside them. One replaced kingdom is kept under `backup_*`.
Budgets: 60 MiB APK. At least 60 fps on even beats of 60, 90 and 120 Hz screens, up to 120 on Ultra, 30 on Low, after 60 s without a touch, or when the device falls behind.
Release: shared security and APK gates; review screenshots and play on a real phone before claiming visual quality.
