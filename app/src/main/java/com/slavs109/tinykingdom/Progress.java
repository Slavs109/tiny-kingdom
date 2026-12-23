package com.slavs109.tinykingdom;

/** Presentation of progress: tiers, landmarks, quests, achievements. The economy itself stays in Kingdom. */
final class Progress {
    static final int FARM = 0, LUMBER = 1, QUARRY = 2, MINE = 3, HOUSE = 4, CASTLE = 5;
    static final String[] KEY = {"farm", "lumber", "quarry", "mine", "house", "castle"};
    static final String[] ID = {"farm", "lumber_mill", "quarry", "mine", "house", "castle"};
    static final String[] FACE = {"farmer", "lumberjack", "miner", "miner", "woman", "king"};
    static final String[] FLAVOR = {
        "Golden wheat for every table in the realm.",
        "The saws sing from dawn until dusk.",
        "Good stone, squared and ready for the masons.",
        "Deep under the mountain, the veins still glitter.",
        "Warm hearths make loyal subjects. Room for more soldiers.",
        "The seat of your crown. Watch it rise."};
    private static final int[] TIER = {1, 3, 6, 10, 16};

    /** Architectural style, 0 to 4, for a building level. */
    static int tier(int level) { int t = 0; while (t < 4 && level >= TIER[t + 1]) t++; return t; }
    /** Level at which the next style arrives, or 0 when fully grown. */
    static int nextTier(int level) { int t = tier(level); return t == 4 ? 0 : TIER[t + 1]; }
    /** Yard decorations: one more with every level. */
    static int dressing(int level) { return Math.min(15, level - 1); }
    /** 0 bronze, 1 silver, 2 gold, 3 royal. */
    static int plaque(int level) { return level < 10 ? 0 : level < 25 ? 1 : level < 50 ? 2 : 3; }

    static String rank(int lands) {
        return lands < 2 ? "Hamlet" : lands < 4 ? "Village" : lands < 7 ? "Town" : lands < 10 ? "March"
            : lands < 15 ? "Duchy" : lands < 25 ? "Kingdom" : lands < 50 ? "High Kingdom" : "Empire";
    }
    static int soldierTier(int lands) { return lands < 4 ? 0 : lands < 10 ? 1 : 2; }
    static String soldierName(int lands) { return new String[] {"Militia", "Men-at-arms", "Royal knights"}[soldierTier(lands)]; }

    /** Landmarks that appear as lands are won: sprite, site, lands needed, name. */
    static final Object[][] LANDMARK = {
        {"barracks", "barracks", 1, "Barracks"}, {"windmill", "windmill", 2, "Windmill"}, {"townhall", "townhall", 3, "Town Hall"},
        {"market", "market", 4, "Marketplace"}, {"blacksmith", "blacksmith", 5, "Blacksmith"}, {"watchtower", "watchtower", 6, "Watchtower"},
        {"gatehouse", "gatehouse", 7, "Gatehouse and walls"}, {"watchtower", "watchtower2", 9, "Eastern watchtower"}};
    static final int WALL_WOOD = 7, WALL_STONE = 10;
    static String unlockAt(int lands) {
        for (Object[] l : LANDMARK) if ((Integer) l[2] == lands) return (String) l[3];
        return lands == WALL_STONE ? "Stone town walls" : null;
    }
    static int nextUnlock(int lands) { for (int i = lands + 1; i <= WALL_STONE; i++) if (unlockAt(i) != null) return i; return 0; }

    static final String[] DECOR = {"well", "garden", "fountain", "goldenoak", "monument"};
    static final String[] DECOR_NAME = {"Village well", "Rose garden", "Marble fountain", "Golden oak", "Founder's statue"};
    static final long[] DECOR_COST = {150, 400, 900, 2000, 5000};

    /** kind, target, reward gold, title, words, portrait. */
    static final Object[][] QUEST = {
        {"l0", 2, 40, "First harvest", "Our bellies are grumbling, sire. Improve the farm and the village eats.", "farmer"},
        {"l1", 2, 40, "Timber!", "Give me a proper mill and I'll give you a proper kingdom.", "lumberjack"},
        {"army", 3, 60, "To arms", "Three stout volunteers could see off the raiders by the south road.", "soldier0"},
        {"land", 2, 100, "The south road", "Drive the raiders out and claim new land in your name.", "king"},
        {"l4", 2, 60, "Room at the hearth", "Folk are sleeping in the hayloft. Build more houses, please!", "woman"},
        {"l5", 3, 120, "A keep of stone", "Timber burns. A castle ought to be made of better stuff.", "builder"},
        {"land", 3, 160, "A hall for the people", "Win a third land and the town hall can open its doors.", "king"},
        {"l3", 4, 200, "Glitter in the deep", "There's a fine seam further down. We only need better props.", "miner"},
        {"land", 4, 260, "Market day", "Secure the trade road and I shall bring wares from every port.", "trader"},
        {"decor", 1, 200, "Something beautiful", "A kingdom is more than walls. Buy an ornament at the market.", "woman"},
        {"land", 5, 320, "Fire and iron", "Clear the hills and I'll set my anvil here for good.", "smith"},
        {"l5", 6, 500, "Banners high", "Raise the castle until its banners can be seen from the pass.", "builder"},
        {"land", 7, 700, "Walls of our own", "With seven lands to guard, the town needs a gate.", "soldier1"},
        {"all", 5, 800, "Even hands", "Bring every building to level five. Leave no trade behind.", "king"},
        {"land", 10, 1500, "Duchy of the vale", "Ten lands, and stone walls to match them.", "soldier2"},
        {"l5", 16, 3000, "The royal seat", "Finish the great castle. They will sing of it for ages.", "king"}};
    static final Object[][] ACH = {
        {"up", 1, "Foundations", "Upgrade a building"}, {"up", 10, "Master builder", "Upgrade 10 times"}, {"up", 50, "Architect of the realm", "Upgrade 50 times"},
        {"rec", 1, "Call to arms", "Recruit a soldier"}, {"rec", 25, "Drill sergeant", "Recruit 25 soldiers"},
        {"land", 2, "Conqueror", "Win your first battle"}, {"land", 5, "Lord of the vale", "Hold 5 lands"}, {"land", 10, "Duke", "Hold 10 lands"}, {"land", 25, "High king", "Hold 25 lands"},
        {"l5", 3, "Stonemason", "Raise a stone castle"}, {"l5", 16, "Royal seat", "Complete the great castle"}, {"l0", 10, "Breadbasket", "Farm at level 10"},
        {"decor", 5, "Patron of the arts", "Own every ornament"}, {"gold", 10000, "Full coffers", "Hold 10,000 gold"}};

    int quest, upgrades, recruited, decor, ach;

    long value(String kind, Kingdom k) {
        switch (kind) {
            case "army": return Math.max(k.soldiers, k.territory > 1 ? 99 : 0);
            case "land": return k.territory;
            case "decor": return Integer.bitCount(decor);
            case "gold": return k.gold;
            case "up": return upgrades;
            case "rec": return recruited;
            case "all": int m = 100; for (int l : k.levels) m = Math.min(m, l); return m;
            default: return k.levels[kind.charAt(1) - '0'];
        }
    }
    boolean questDone(Kingdom k) { return quest < QUEST.length && value((String) QUEST[quest][0], k) >= (Integer) QUEST[quest][1]; }
    /** Pays the current quest once and moves on. Returns the gold paid, or 0. */
    int claim(Kingdom k) {
        if (!questDone(k)) return 0;
        int gold = (Integer) QUEST[quest][2]; quest++; k.gold += gold; return gold;
    }
    boolean buy(int i, Kingdom k) {
        if (i < 0 || i >= DECOR.length || (decor >> i & 1) == 1 || k.gold < DECOR_COST[i]) return false;
        k.gold -= DECOR_COST[i]; decor |= 1 << i; return true;
    }
    /** Marks and returns the first newly earned achievement, or -1. */
    int earn(Kingdom k) {
        for (int i = 0; i < ACH.length; i++)
            if ((ach >> i & 1) == 0 && value((String) ACH[i][0], k) >= (Integer) ACH[i][1]) { ach |= 1 << i; return i; }
        return -1;
    }
    static String num(long v) {
        if (v < 10000) return Long.toString(v);
        String u = v < 1000000 ? "k" : v < 1000000000L ? "M" : "B"; double d = v / (v < 1000000 ? 1e3 : v < 1000000000L ? 1e6 : 1e9);
        return (d < 100 ? Math.floor(d * 10) / 10 + "" : (long) d + "").replace(".0", "") + u;
    }
}
