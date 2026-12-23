package com.slavs109.tinykingdom;

/** Everything that levels up: the crown, heroes and their gear, seasoned troops, spells and mythical companions. */
final class Heroes {
    /** An order that is more than a plain blow. aim: 0 one foe, 1 every foe, 2 all of ours. */
    static final class Move {
        final String name, gives, fx; final int cost, aim; double power, heal, shield; int burn, stun, weak, fury; boolean guard, revive;
        Move(String name, String gives, String fx, int cost, int aim) { this.name = name; this.gives = gives; this.fx = fx; this.cost = cost; this.aim = aim; }
        Move hits(double v) { power = v; return this; } Move heals(double v) { heal = v; return this; } Move shields(double v) { shield = v; return this; } Move burns() { burn = 3; return this; }
        /** chance in a hundred */ Move stuns(int v) { stun = v; return this; } Move weakens() { weak = 2; return this; } Move rouses() { fury = 3; return this; } Move guards() { guard = true; return this; } Move revives() { revive = true; return this; }
    }
    static final int ONE = 0, FOES = 1, OURS = 2, MAX = 50, GEAR_MAX = 20, SPELL_MAX = 10;

    // ---- units: the second special comes with experience
    static final Move[][] UNIT = {
        {new Move("Shield wall", "Everyone takes half damage", "shield", 1, OURS).guards(), new Move("Whirl of spears", "Hits every foe", "slash", 2, FOES).hits(.72)},
        {new Move("Arrow rain", "Hits every foe", "arrows", 2, FOES).hits(.62), new Move("Fire arrows", "Sets one foe burning", "fire", 2, ONE).hits(1.15).burns()},
        {new Move("Thunder charge", "One heavy blow", "charge", 2, ONE).hits(1.8), new Move("Trample", "Hits every foe, may stun", "quake", 3, FOES).hits(.8).stuns(30)}};
    static final int VETERAN = 3;

    // ---- heroes
    static final String[] NAME = {"King Bram", "Wren", "Sir Rowan", "Granny Tansy", "Princess Vesper", "Blup", "Iris"};
    static final String[] LOOK = {"king", "wren", "rowan", "granny", "vesper", "blot", "iris"};
    static final String[] TITLE = {"The Folded King", "Scout of the Vale", "Knight of the Dawn", "Keeper of Mushrooms", "Lady of Snowflakes", "Very Small Monster", "The Illuminator"};
    static final int[] KIND = {Battle.SPEAR, Battle.BOW, Battle.HORSE, Battle.BOW, Battle.SPEAR, Battle.HORSE, Battle.BOW};
    static final double[] HP = {1.1, .85, 1.2, .9, 1, 1.05, .95}, ATK = {1, 1.2, 1.05, .95, 1, 1.05, 1.2};
    static final String[] JOINS = {"Always at your side", "Chapter 3: The Scout at the Inn", "Joins at 5 lands", "Chapter 8: The Mushroom House", "Chapter 12: The Princess in the Tower", "Be kind to a Blotling in chapter 4", "Chapter 17: The Last Page"};
    static final int[] SKILL_LEVEL = {1, 5, 12};
    static final Move[][] SKILL = {
        {new Move("Follow me!", "Rouses everyone, heals a little", "rally", 2, OURS).heals(.10).rouses(), new Move("Mighty swing", "One mighty blow", "holy", 3, ONE).hits(2.4), new Move("For the Vale!", "Hits every foe, heals us all", "holy", 4, FOES).hits(1.25).heals(.16)},
        {new Move("Twin arrows", "Two shots at one foe", "arrows", 2, ONE).hits(1.9), new Move("Pin down", "Stuns one foe", "feather", 3, ONE).hits(1.4).stuns(100), new Move("Storm of feathers", "Hits every foe", "feather", 4, FOES).hits(1.3)},
        {new Move("Lance charge", "One heavy blow", "charge", 2, ONE).hits(2.1), new Move("Shield of dawn", "Shields everyone", "shield", 3, OURS).shields(.30), new Move("Comet gallop", "Hits every foe, may stun", "star", 4, FOES).hits(1.25).stuns(35)},
        {new Move("Mushroom tea", "Heals everyone", "heal", 2, OURS).heals(.26), new Move("Sleepy spores", "Weakens every foe, may stun", "leaf", 3, FOES).hits(.5).stuns(35).weakens(), new Move("Giant toadstool", "Squashes one foe and poisons it", "leaf", 4, ONE).hits(2.9).burns()},
        {new Move("Snowflake veil", "Shields everyone", "ice", 2, OURS).shields(.20), new Move("Frozen letter", "Freezes one foe", "ice", 3, ONE).hits(1.6).stuns(100), new Move("Winter's tale", "Hits every foe, may freeze", "ice", 4, FOES).hits(1.2).stuns(40)},
        {new Move("Ink splash", "Weakens every foe", "ink", 2, FOES).hits(.7).weakens(), new Move("Blup!", "Heals everyone. Nobody knows how", "heal", 3, OURS).heals(.34).rouses(), new Move("Big blot", "One enormous splat", "ink", 4, ONE).hits(3.1)},
        {new Move("Paint it red", "Sets one foe burning", "fire", 2, ONE).hits(1.8).burns(), new Move("Illuminate", "Heals and rouses everyone", "holy", 3, OURS).heals(.24).rouses(), new Move("The last page", "Hits every foe very hard", "storm", 5, FOES).hits(1.9).weakens()}};

    // ---- magic: costs mana, one spell a round, and does not use up a turn
    static final Move[] SPELL = {
        new Move("Ember", "Burns one foe", "fire", 2, ONE).hits(.9).burns(), new Move("Mend", "Heals everyone", "heal", 2, OURS).heals(.20), new Move("Frostbite", "Freezes one foe", "ice", 3, ONE).hits(.6).stuns(100),
        new Move("Skylight", "Lightning strikes every foe", "bolt", 3, FOES).hits(.42), new Move("Paper storm", "Hits and weakens every foe", "storm", 4, FOES).hits(.5).weakens(), new Move("Falling star", "A star lands on every foe", "star", 6, FOES).hits(1.0)};
    static final String[] SPELL_ICON = {"fire", "heart", "snow", "bolt", "page", "star"};
    static final int[] SPELL_AT = {2, 3, 4, 6, 9, 13};

    // ---- companions: each guards a land first, and leaves an egg when it is beaten
    static final String[] MYTH = {"griffin", "dragon", "yeti", "unicorn", "leviathan", "phoenix"}, MYTH_NAME = {"Griffin", "Dragon", "Yeti", "Unicorn", "Leviathan", "Phoenix"};
    static final int[] MYTH_LAND = {3, 8, 12, 17, 22, 27};
    static final int[] MYTH_KIND = {Battle.BOW, Battle.HORSE, Battle.SPEAR, Battle.HORSE, Battle.SPEAR, Battle.BOW};
    static final Move[] CALL = {
        new Move("Sky dive", "Strikes one foe and stuns it", "wind", 0, ONE).hits(1.9).stuns(100), new Move("Dragonfire", "Burns every foe", "fire", 0, FOES).hits(.95).burns(), new Move("Avalanche", "Hits every foe, may freeze", "ice", 0, FOES).hits(.7).stuns(55),
        new Move("Starlight", "Heals and shields everyone", "holy", 0, OURS).heals(.34).shields(.20), new Move("Tidal wave", "Hits and weakens every foe", "wave", 0, FOES).hits(1.05).weakens(), new Move("Rebirth", "Burns every foe, brings back the fallen", "fire", 0, FOES).hits(.7).burns().heals(.25).revives()};

    // ---- the long way up: Bram starts with a turnip patch, and is king when the land says so
    static final String[] STATION = {"Peasant", "Squire", "Knight", "Lord", "King"}, STYLED = {"Bram", "Squire Bram", "Sir Bram", "Lord Bram", "King Bram"}, STATION_LOOK = {"bram0", "bram1", "bram2", "bram3", "king"},
        STATION_TITLE = {"Peasant of the Vale", "A Sword and No Horse", "Knight of the Vale", "Lord of the Vale", "The Folded King"};
    static final int[] STATION_LAND = {1, 3, 6, 10, 15};
    /** Kingdoms from before version 5 already had their king, and keep him. */
    boolean crowned; int station;
    static int stationAt(int lands) { int s = 0; for (int i = 0; i < 5; i++) if (lands >= STATION_LAND[i]) s = i; return s; }
    String name(int h) { return h == 0 ? STYLED[station] : NAME[h]; }
    String title(int h) { return h == 0 ? STATION_TITLE[station] : TITLE[h]; }

    // ---- pets: ordinary animals with one good trick each
    static final String[] PAL = {"dog", "cat", "rabbit", "hedgehog", "fox", "owl"}, PAL_NAME = {"Button", "Minnow", "Thimble", "Bramble", "Russet", "Hoot"}, PAL_KIND = {"Dog", "Cat", "Rabbit", "Hedgehog", "Fox", "Owl"}, PAL_TRICK = {"Bites a foe", "Finds a star of courage", "Heals everyone a little", "Shields everyone a little", "Weakens a foe", "Brings a drop of mana"};
    static final int[] PAL_LAND = {1, 2, 4, 6, 9, 13};
    int pal = 0; final int[] palLevel = {1, 0, 0, 0, 0, 0}, palXp = new int[6]; final long[] palSeen = new long[6];
    static long adoptFood(int i) { return 60L * PAL_LAND[i]; } static long treatFood(int l) { return 15L + 10L * l; }
    boolean adopt(int i, Kingdom k) { if (palLevel[i] > 0 || k.territory < PAL_LAND[i] || k.food < adoptFood(i)) return false; k.food -= adoptFood(i); palLevel[i] = 1; pal = i; return true; }
    private int befriend(int i, int n) { int up = 0; palXp[i] += n; while (palLevel[i] < 20 && palXp[i] >= 20 + 15 * palLevel[i]) { palXp[i] -= 20 + 15 * palLevel[i]; palLevel[i]++; up++; } return up; }
    /** A stroke is free, and counts once every few minutes. */
    boolean stroke(int i, long now) { if (palLevel[i] < 1 || now >= palSeen[i] && now - palSeen[i] < 180_000) return false; palSeen[i] = now; befriend(i, 8); return true; }
    boolean treat(int i, Kingdom k) { if (palLevel[i] < 1 || k.food < treatFood(palLevel[i])) return false; k.food -= treatFood(palLevel[i]); befriend(i, 12); return true; }
    /** Every pet makes the village a little happier. */
    int friends() { int n = 0; for (int l : palLevel) if (l > 0) n++; return n - 1; }
    void walked(int n) { if (palLevel[pal] > 0) befriend(pal, n); }

    // ---- errands: heroes who are not leading can go out and learn something
    static final String[] ERRAND = {"Deliver a letter", "Clear a cellar", "Walk the border"}, ERRAND_NOTE = {"A short trip, and a little practice", "Something is living in there", "A long road, and always something to bring home"};
    static final int[] ERRAND_MIN = {10, 60, 480}; private static final int[] ERRAND_GAIN = {1, 4, 14};
    final long[] back = new long[7]; final int[] errand = {-1, -1, -1, -1, -1, -1, -1};
    boolean busy(int h) { return errand[h] >= 0; }
    boolean send(int h, int e, long now) { if (!has(h) || h == hero || busy(h)) return false; errand[h] = e; back[h] = now + ERRAND_MIN[e] * 60_000L; return true; }
    boolean home(int h, long now) { return busy(h) && (now >= back[h] || back[h] - now > ERRAND_MIN[errand[h]] * 60_000L); }
    /** Brings a hero home: experience, stardust and now and then a find. Returns {xp, dust, levels, item found}. */
    int[] collect(int h, long now) { if (!home(h, now)) return null; int e = errand[h]; errand[h] = -1; int n = (16 + 9 * level[h]) * ERRAND_GAIN[e], d = new int[] {1, 3, 8}[e], up = learn(h, n); dust += d; int item = 0; java.util.Random r = new java.util.Random(back[h] + h); if (r.nextInt(100) < new int[] {8, 30, 100}[e]) { dust += gear.add(Gear.find(r, level[h], 0)); item = 1; } return new int[] {n, d, up, item}; }

    final Gear gear = new Gear(); final Rivals rivals = new Rivals();
    int crown = 1, crownXp, dust, hero, pet = -1, tower, gift; long giftDay = -1;
    final int[] level = {1, 1, 1, 1, 1, 1, 1}, xp = new int[7], weapon = new int[7], armour = new int[7], drill = new int[3], drillXp = new int[3], spell = {1, 1, 1, 1, 1, 1}, petLevel = new int[6], petXp = new int[6];
    /** Heroes who have joined, one bit each. The king is always there. */
    int joined = 1;

    boolean has(int h) { return (joined >> h & 1) == 1; }
    static int need(int l) { return 30 + 25 * l + 6 * l * l; }
    static int crownNeed(int l) { return 40 + 30 * l + 8 * l * l; }
    static int drillNeed(int l) { return 20 + 20 * l + 5 * l * l; }
    double hp(int h) { return (34 + 13 * level[h]) * HP[h] * (1 + .07 * armour[h] + gear.power(h, Gear.ARMOUR)); }
    double atk(int h) { return (9 + 2.8 * level[h]) * ATK[h] * (1 + .06 * weapon[h] + gear.power(h, Gear.WEAPON)); }
    int skills(int h) { int n = 0; for (int l : SKILL_LEVEL) if (level[h] >= l) n++; return n; }
    boolean knows(int s) { return crown >= SPELL_AT[s]; }
    int mana() { return Math.min(12, 4 + crown / 4); }

    /** Adds experience and returns how many levels were gained. */
    int learn(int h, int n) { int up = 0; xp[h] += n; while (level[h] < MAX && xp[h] >= need(level[h])) { xp[h] -= need(level[h]); level[h]++; up++; } if (level[h] >= MAX) xp[h] = 0; return up; }
    int drill(int u, int n) { int up = 0; drillXp[u] += n; while (drill[u] < 20 && drillXp[u] >= drillNeed(drill[u])) { drillXp[u] -= drillNeed(drill[u]); drill[u]++; up++; } return up; }
    int grow(int c, int n) { int up = 0; petXp[c] += n; while (petLevel[c] < MAX && petXp[c] >= need(petLevel[c])) { petXp[c] -= need(petLevel[c]); petLevel[c]++; up++; } return up; }
    /** Raises the crown; rewards for each level are paid by {@link #levelGold} and one-off dust. */
    int earn(int n) { int up = 0; crownXp += n; while (crownXp >= crownNeed(crown) && crown < 99) { crownXp -= crownNeed(crown); crown++; up++; } return up; }
    static long levelGold(int l) { return 60L * l; }
    static int levelDust(int l) { return 3 + l / 3; }
    static String levelGives(int l) { StringBuilder b = new StringBuilder(); for (int i = 0; i < 6; i++) if (SPELL_AT[i] == l) b.append("New spell: ").append(SPELL[i].name); if (l % 4 == 0 && l <= 32) b.append(b.length() > 0 ? ". " : "").append("+1 mana in battle"); return b.length() == 0 ? "Your spells and creatures are watching" : b.toString(); }

    // ---- spending
    long gearIron(int[] gear, int h) { int n = gear[h] + 1; return 6L * n * n + 4; }
    int gearDust(int[] gear, int h) { return 1 + gear[h] / 2; }
    boolean forge(int[] gear, int h, Kingdom k) { if (!has(h) || gear[h] >= GEAR_MAX || k.iron < gearIron(gear, h) || dust < gearDust(gear, h)) return false; long f = gearIron(gear, h); int d = gearDust(gear, h); k.iron -= f; dust -= d; gear[h]++; return true; }
    int spellDust(int s) { return 3 * spell[s] + SPELL[s].cost; }
    boolean study(int s) { if (!knows(s) || spell[s] >= SPELL_MAX || dust < spellDust(s)) return false; dust -= spellDust(s); spell[s]++; return true; }
    boolean egg(int c, Kingdom k) { return petLevel[c] == 0 && k.territory > MYTH_LAND[c]; }
    long hatchFood(int c) { return 150L * (c + 1) * (c + 1); }
    boolean hatch(int c, Kingdom k) { if (!egg(c, k) || k.food < hatchFood(c)) return false; k.food -= hatchFood(c); petLevel[c] = 1; if (pet < 0) pet = c; return true; }
    long feedFood(int c) { return 40L * petLevel[c] + 60; }
    boolean feed(int c, Kingdom k) { if (petLevel[c] < 1 || petLevel[c] >= MAX || k.food < feedFood(c)) return false; k.food -= feedFood(c); grow(c, 14 + 4 * petLevel[c]); return true; }
    /** Creatures start small enough to carry and end larger than a house. */
    float petSize(int c) { return petLevel[c] < 1 ? 0 : Math.min(1.25f, .5f + .025f * petLevel[c]); }

    /** Lands, tales and kindness bring heroes. Returns the first newcomer, or -1. */
    int join(Kingdom k, Story s) {
        boolean[] in = {true, s.seen("m3"), k.territory >= 5, s.seen("m8"), s.seen("m12"), s.flags.contains("blotkind") || s.seen("m17"), s.seen("m17")}; int first = -1; for (int i = 0; i < 7; i++) if (in[i] && !has(i)) { joined |= 1 << i; if (level[i] == 1) level[i] = Math.max(1, level[hero] * 2 / 3); if (first < 0) first = i; } return first;
    }

    /** The tower: a staged fight on every floor, where nobody is really hurt. */
    static final int TOWER_LAND = 4;
    static int floorLand(int floor) { return Math.min(99, floor + 2); }
    static int floorDust(int floor) { return 3 + floor / 2; }
    static long floorGold(int floor) { return floor % 5 == 0 ? 150L * floor : 40L * floor; }

    /** One gift a day, better on each of seven days in a row; missing a day only pauses the row. */
    boolean giftReady(long now) { return now / 86_400_000L > giftDay; }
    long[] openGift(Kingdom k, long now) { if (!giftReady(now)) return null; giftDay = now / 86_400_000L; int d = gift % 7; gift++; long gold = (40L + 20 * d) * k.territory; int s = d == 6 ? 12 : 2 + d / 2; long iron = d % 2 == 1 ? 5L * k.territory : 0; k.gold += gold; k.iron += iron; dust += s; return new long[] {gold, iron, s}; }
}
