# Tiny Kingdom
Core loop: people make goods, goods raise buildings and soldiers, battles win lands, lands open new parts of the game. Rules live in `Kingdom`, `Battle` and `Trade`; nothing there knows about drawing.

**Economy.** Gold, wood, stone, food and iron. Output is building level x workers x happiness, and each extra worker adds a little less. "Auto" shares the work evenly, so managing it is optional. Taxes trade gold for happiness, which moves work speed between 76% and 116%. Soldiers and people eat. Forge from 3 lands; it can never take more than 40% of the wood and stone coming in. Buildings need iron from level 8. School from 5 lands: six studies, three steps each. Eight-hour offline cap.

**Trade.** From 2 lands. Market prices drift every minute, move with what you buy and sell, and never pay for trading in circles. Caravans take 3 minutes to 2 hours to five towns; spearmen can escort them against bandits, who take part of the pay, never all. A merchant brings three swaps every ten minutes. Ornaments cost gold and add happiness.

**Battle.** Turn-based. Spears beat horses, horses beat bows, bows beat spears. Each squad may attack, use its special, guard or rally; specials cost courage. A tap as the ring closes strengthens a blow or softens one. Every fifth land has a champion. Auto and Flee are always there. A lost battle costs no land, and three in ten of the fallen recover. The odds are shown before you march.

**Heroes.** Seven, met through the story, at five lands, or by a kind answer. One leads the army as a squad of its own. Everyone who has joined learns from battles, those at home half as much. Three skills each, at levels 1, 5 and 12. Weapons and armour are forged from iron and stardust. Troops earn veteran ranks, and a second special at rank 3.

**Bram.** The player is a peasant who digs up a book. He becomes a squire at 3 lands, a knight at 6, a lord at 10 and king at 15, with a new look, a new name and a scene each time. Kingdoms from before version 5 keep their king.

**Missions.** Fifteen roads for one to three heroes and no army: three fights, wounds carried along, a choice at each of two rests, a sure find at the end. Each walk makes the road harder and better paid. Losing costs nothing and keeps the experience. Errands send heroes who are not leading away for 10 minutes, an hour or eight hours, also while the game is closed.

**Gear.** Eight weapons, eight armours and ten artifacts in five rarities, one of each per hero, each with its own trick. Forging raises the hero's rank in that slot and stays when the item changes. The bag holds sixty; spares melt into stardust.

**Pets.** Dog, cat, rabbit, hedgehog, fox and owl. One travels along and does its one trick every other round. The dog is there from the start.

**Rivals.** From 3 lands, brigand captains who get away remember how it ended: they beat you, you ran, or they lost to fire, ice, arrows, blades, creatures or spells. That one memory decides their taunt, their nickname, what they wear on their head, what they have learned to withstand and what they now dread. They turn up in later battles or can be challenged. Beaten, they can be sent packing, which returns stolen gold, or let go; three mercies end the grudge and they move into the village. Each captain is changed only by their own meetings with the player. There are no ranks or strongholds among them, and what happens to one never alters another. That is deliberate: Warner Bros. holds US patent 10,926,179 on the Nemesis System. This is a design choice, not legal advice; get a professional opinion before selling the game.

**Village lives.** A village year is ten minutes of play, and at most three pass while the game is closed. Villagers are born, start school at 6 once there is one, take up a trade at 15, make friends, fall out, compete, fall in love, marry, have children, become masters, grow old and die, always gently. Each keeps a short diary and talks about it. The player can visit with a basket once a year and advise the young on a trade. Masters add up to a tenth to farm, wood, stone and gold. Eight to thirty people, depending on the houses; new ones move in when the village thins out.

**Magic.** Six spells, learned as the crown rises (levels 2, 3, 4, 6, 9, 13) and studied with stardust. One spell a round, paid in mana, and it does not use a turn. Effects: burning, frozen or stunned (misses one turn; champions shake off repeats), weakened, shielded, roused.

**Creatures.** Griffin, dragon, yeti, unicorn, leviathan and phoenix each guard a land. Beaten, they leave an egg to hatch and feed. The one that travels with the army can be called when its bond is full, which rounds and perfect taps fill. They live in the valley and grow with their level.

**Levels.** Building, battles, quests, tales, studies and trade raise the crown, which pays gold and stardust. The Paper Tower (from 4 lands) is an endless ladder of staged battles that costs no food or soldiers. One gift a day in a cycle of seven; a missed day never resets it. Nothing is sold: stardust only comes from playing. Older saves start at the levels their victories would have earned.

**Story.** 70 tales in `assets/story.txt`, a plain text script whose rules are at the top of the file. A main story of 19 chapters follows the lands won, from the missing last page to Mother Inkblot's real name. Four scenes follow Bram's rise. Nine townsfolk have three-part tales tied to their building or trade. Twenty visitors call at the square every few minutes of play. Tales with a choice change goods, happiness or a later scene; at least one answer is always free. Six torn pages each give a small lasting bonus. Everything can be skipped, and replayed from the chronicle without paying twice. A star over somebody's head means a tale is ready.

**Countries.** Battles move every five lands: hills, marsh, snow, forest, coast, the Ink Country, each with its champion.

Progress you can see: each building has five designs, at levels 1, 3, 6, 10 and 16. Lands 1 to 12 bring sixteen landmarks, from the barracks to the library. Named people move in as their tales are told. Animals, balloons, butterflies and chatter fill the valley. 40 quests, 32 achievements.

Look: a paper pop-up book. Figures wave, dance, laugh, yawn, bow, look about and hop while they wait. Puppets are jointed paper pieces moved every frame, so there are no sprite frames to step through. Buildings fold up, panels unfold, battles play in a toy theatre. Original art only; no characters, names or marks from other games.
Controls: tap, drag, pinch. Touch targets are at least 38 dp, except that tall panels shrink to fit a phone held sideways.
Saves: SharedPreferences `kingdom`. Every key from versions 1 to 4 is kept and new keys sit beside them. One replaced kingdom is kept under `backup_*`.
Budgets: 60 MiB APK. At least 60 fps on even beats of 60, 90 and 120 Hz screens, up to 120 on Ultra, 30 on Low, after 60 s without a touch, or when the device falls behind.
Release: shared security and APK gates; review screenshots and play on a real phone before claiming visual quality.

## Version 6: from nothing, and a world that turns

- **From nothing.** A new kingdom has no goods, buildings or people. Bram chops, digs and forages by hand until the first five buildings stand. The first of each building costs only wood and stone. Seven steps come before the first quest. Kingdoms from earlier versions keep everything.
- **People come and live by themselves.** With a roof and food, a settler arrives about every seven seconds until the houses are full. They pick their own work, friends and partners. Nothing in their lives waits for the player; gifts, advice and help are optional.
- **Natures.** Everybody has two of twelve traits, mostly from one parent each, now and then their own.
- **Events.** Seventeen, some tied to a season. Each person's reaction is weighted by their traits, age and liking for Bram; how it ends depends on who turned up.
- **Seasons and sky.** One clock drives the year, the day and the weather. Winter grows less than half of spring's crop and burns firewood; nights are slow; storms and snow slow outdoor work.
- **Hunting.** 32 seconds, eight arrows. Fawns cost goodwill, and over-hunting empties the woods.
- **The realm.** Six houses from the fourth land. Trade, alliance, marriage, war, sieges, betrayal. A house changes only through its own dealings; the others see one public number, honour. Sieges never take land.
- **Building sites.** A new design goes through clearing, footing, timber frame, crane, scaffold and dust sheet, with a gang at work.
