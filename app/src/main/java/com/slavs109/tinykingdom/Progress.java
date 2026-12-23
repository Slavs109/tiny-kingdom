package com.slavs109.tinykingdom;

/** Presentation of progress: tiers, landmarks, quests, achievements. The economy itself stays in Kingdom. */
final class Progress {
    static final int FARM = 0, LUMBER = 1, QUARRY = 2, MINE = 3, HOUSE = 4, CASTLE = 5;
    static final String[] KEY = {"farm", "lumber", "quarry", "mine", "house", "castle"};
    static final String[] ID = {"farm", "lumber_mill", "quarry", "mine", "house", "castle"};
    static final String[] FACE = {"farmer", "lumberjack", "builder", "miner", "woman", "king"};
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
        {"barracks", "barracks", 1, "Barracks"}, {"market", "market", 2, "Marketplace"}, {"blacksmith", "blacksmith", 3, "Blacksmith"},
        {"bakery", "bakery", 2, "Bakery"}, {"tavern", "tavern", 3, "Tavern"}, {"windmill", "windmill", 4, "Windmill"}, {"stable", "stable", 4, "Stables"}, {"townhall", "townhall", 5, "Town Hall"}, {"school", "school", 5, "School"}, {"fishery", "fishery", 6, "Fishery"}, {"chapel", "chapel", 8, "Chapel"}, {"apothecary", "apothecary", 11, "Apothecary"}, {"library", "library", 12, "Library"}, {"watchtower", "watchtower", 6, "Watchtower"},
        {"gatehouse", "gatehouse", 7, "Gatehouse and walls"}, {"watchtower", "watchtower2", 9, "Eastern watchtower"}};
    static final int WALL_WOOD = 7, WALL_STONE = 10, LAST_UNLOCK = 12;
    static String unlockAt(int lands) {
        String s = lands == WALL_STONE ? "Stone town walls" : null; for (Object[] l : LANDMARK) if ((Integer) l[2] == lands) s = s == null ? (String) l[3] : s + ", " + ((String) l[3]).toLowerCase(java.util.Locale.ROOT); return s;
    }
    static int nextUnlock(int lands) { for (int i = lands + 1; i <= LAST_UNLOCK; i++) if (unlockAt(i) != null) return i; return 0; }

    static final String[] DECOR = {"well", "garden", "fountain", "goldenoak", "monument"};
    static final String[] DECOR_NAME = {"Village well", "Rose garden", "Marble fountain", "Golden oak", "Founder's statue"};
    static final long[] DECOR_COST = {150, 400, 900, 2000, 5000};

    /** kind, target, reward gold, title, words, portrait. */
    /** Before the first quest of all: from a bare field to somewhere worth ruling. Counted backwards, so older saves keep their place. */
    static final Object[][] STEP = {
        {"l4", 1, 15, "A roof", "Chop some wood, dig some stone, and build a house. I'll hold the nails.", "pip"},
        {"folk", 3, 15, "Smoke from the chimney", "People follow smoke. Keep some food about, and they will come by themselves.", "quill"},
        {"l0", 1, 15, "Something to eat", "Berries are lovely, but not for every meal. Build us a farm.", "farmer"},
        {"l1", 1, 20, "Saw, not axe", "Put up a mill and I'll do the chopping from now on.", "lumberjack"},
        {"l2", 1, 20, "One stone, two stones", "There is a good rock face to the east. It only wants a quarry.", "builder"},
        {"l3", 1, 40, "Something glitters", "Dig me a mine. Gold does not walk out of a hill by itself.", "miner"},
        {"l5", 1, 60, "A seat to sit on", "It can be a very small castle. They all start small.", "quill"}};
    static Object[] quest(int i) { return i < 0 ? STEP[STEP.length + i] : QUEST[i]; }
    static final Object[][] QUEST = {
        {"l0", 2, 40, "First harvest", "Our bellies are grumbling, sire. Improve the farm and the village eats.", "farmer"},
        {"l1", 2, 40, "Timber!", "Give me a proper mill and I'll give you a proper kingdom.", "lumberjack"},
        {"army", 3, 60, "To arms", "Three stout volunteers could see off the brigands by the south road.", "spear0"},
        {"land", 2, 100, "The south road", "March out and win new land. Tap as the ring closes to hit harder!", "king"},
        {"trips", 1, 120, "On the road", "Load a caravan for Foldhaven. They are hungry, and they pay in gold.", "trader"},
        {"l4", 2, 60, "Room at the hearth", "Folk are sleeping in the hayloft. More houses mean more hands to work.", "woman"},
        {"bows", 2, 120, "Eyes and arrows", "Brigands carry clubs. My bows can drop them before they reach us.", "archer"},
        {"l5", 3, 120, "A keep of stone", "Timber burns. A castle ought to be made of better stuff.", "builder"},
        {"land", 3, 160, "Fire and iron", "Clear the hills and I'll light my forge here for good.", "smith"},
        {"iron", 30, 200, "The first ingots", "Put a few hands in my forge, and we shall have iron.", "smith"},
        {"land", 4, 260, "Wind in the sails", "One more land, and the miller can raise her sails.", "woman"},
        {"horse", 1, 250, "Knight's oath", "Iron for my armour, a horse, and I am yours to command.", "knight"},
        {"land", 5, 320, "A hall for the people", "A champion bars the way to the fifth land. Block well, sire.", "king"},
        {"tech", 1, 400, "Bright ideas", "The school is open! Choose something for our scholars to study.", "trader"},
        {"decor", 1, 200, "Something beautiful", "A kingdom is more than walls. Buy an ornament at the market.", "woman"},
        {"l5", 6, 500, "Banners high", "Raise the castle until its banners can be seen from the pass.", "builder"},
        {"land", 7, 700, "Walls of our own", "With seven lands to guard, the town needs a gate.", "spear1"},
        {"all", 5, 800, "Even hands", "Bring every building to level five. Leave no trade behind.", "king"},
        {"land", 10, 1500, "Duchy of the vale", "Ten lands, and stone walls to match them.", "spear2"},
        {"l5", 16, 3000, "The royal seat", "Finish the great castle. They will sing of it for ages.", "king"},
        {"tale", 6, 600, "A good listener", "Folk have stories, sire. Look for a star over their heads.", "pip"},
        {"land", 12, 1800, "Somewhere to keep the books", "Win me two more lands and I shall open a proper library.", "quill"},
        {"land", 15, 2400, "Past the snow line", "Sir Snip's tower stands beyond the fifteenth land. Wrap up warm.", "wren"},
        {"page", 5, 3000, "Five torn pages", "Follow the story and the pages will find us, brother.", "vesper"},
        {"land", 20, 4000, "Something is eating the plot", "The Moth Queen hides in the old wood. Bring a lantern.", "granny"},
        {"land", 25, 5500, "The edge of the page", "There's a harbour at the margin, and a captain with a paper sail.", "fisher"},
        {"tale", 30, 6000, "Everybody's story", "I have written down thirty tales. I may need a bigger book.", "quill"},
        {"land", 31, 9000, "The last page", "Only the Ink Country is left. Whatever happens there, happens to all of us.", "vesper"},
        {"land", 50, 20000, "Halfway to the cover", "Fifty lands, and I'm baking for all of them.", "baker"},
        {"hero", 5, 800, "A leader of leaders", "Let a hero lead the army, and they will grow with every battle.", "king"},
        {"pet", 1, 1000, "Something in the nest", "Beat a creature that guards a land, and hatch the egg it leaves behind.", "granny"},
        {"floor", 5, 1500, "Up the Paper Tower", "Climb five floors. It is only a play, but the stardust is real.", "bard"},
        {"crown", 10, 2500, "A weighty crown", "Reach crown level ten, and the big spells will start to listen.", "quill"},
        {"pet", 4, 8000, "Quite a menagerie", "Four mythical creatures, sire? I'll need a bigger stable.", "farmer"},
        {"floor", 25, 15000, "Head in the clouds", "Twenty-five floors up, you can see the edge of the page.", "wren"},
        {"road", 1, 300, "Boot prints", "Something ate the turnips. Follow the boot prints, on the Adventure page.", "king"},
        {"pals", 3, 900, "A dog, a cat and company", "Three pets about the place would cheer everybody up.", "lark"},
        {"road", 8, 4000, "Well-worn boots", "Eight roads walked to the end. The heroes are better for every one.", "wren"},
        {"peace", 1, 6000, "Bury the hatchet", "Three mercies end a grudge. Try it on somebody who can't stand you.", "granny"},
        {"village", 18, 5000, "Everybody knows everybody", "Eighteen villagers, and I have a story about each of them.", "bard"}};
    static final Object[][] ACH = {
        {"up", 1, "Foundations", "Upgrade a building"}, {"up", 10, "Master builder", "Upgrade 10 times"}, {"up", 50, "Architect of the realm", "Upgrade 50 times"},
        {"rec", 1, "Call to arms", "Recruit a soldier"}, {"rec", 25, "Drill sergeant", "Recruit 25 soldiers"},
        {"land", 2, "Conqueror", "Win your first battle"}, {"land", 5, "Lord of the vale", "Hold 5 lands"}, {"land", 10, "Duke", "Hold 10 lands"}, {"land", 25, "High king", "Hold 25 lands"},
        {"l5", 3, "Stonemason", "Raise a stone castle"}, {"l5", 16, "Royal seat", "Complete the great castle"}, {"l0", 10, "Breadbasket", "Farm at level 10"},
        {"decor", 5, "Patron of the arts", "Own every ornament"}, {"gold", 10000, "Full coffers", "Hold 10,000 gold"},
        {"trips", 10, "Merchant prince", "Send 10 caravans"}, {"tech", 18, "Golden age", "Finish every study"}, {"mood", 90, "Beloved ruler", "Reach 90 happiness"}, {"horse", 10, "Round table", "Command 10 knights"},
        {"tale", 1, "Once upon a time", "Hear your first tale"}, {"tale", 15, "Bookworm", "Hear 15 tales"}, {"tale", 40, "Keeper of tales", "Hear 40 tales"}, {"page", 1, "A torn page", "Find a missing page"}, {"page", 6, "The whole story", "Find all six pages"}, {"land", 31, "Happily, so far", "Reach the last page"},
        {"hero", 10, "Hero of the vale", "Raise a hero to level 10"}, {"pet", 1, "It has teeth!", "Hatch a creature"}, {"pet", 6, "Mythkeeper", "Hatch all six creatures"}, {"floor", 10, "Tower climber", "Reach floor 10"}, {"crown", 20, "Heavy is the head", "Reach crown level 20"}, {"heroes", 7, "All together now", "Meet all seven heroes"}, {"peace", 1, "No hard feelings", "End a rival's grudge with mercy"}, {"road", 30, "Far and wide", "Walk thirty roads to the end"}};

    int quest, upgrades, recruited, decor, ach;
    /** Caravans sent, kept here so quests can count them. */
    int trips;
    /** Tales heard and torn pages found, for the same reason. */
    int tales, pages;

    long value(String kind, Kingdom k) {
        switch (kind) {
            case "folk": return k.people();
            case "army": return Math.max(k.soldiers, k.territory > 1 ? 99 : 0);
            case "bows": return k.archers;
            case "horse": return k.knights;
            case "iron": return k.iron;
            case "trips": return trips;
            case "hero": int best = 0; for (int i = 0; i < 7; i++) best = Math.max(best, k.h.level[i]); return best;
            case "heroes": return Integer.bitCount(k.h.joined);
            case "pet": int pets = 0; for (int l : k.h.petLevel) if (l > 0) pets++; return pets;
            case "road": int roads = 0; for (int d : k.road.done) roads += d; return roads;
            case "peace": int calm = 0; for (Rivals.Rival r : k.h.rivals.all) if (r.friend) calm++; return calm;
            case "pals": return k.h.friends() + 1;
            case "village": return k.folk.living().size();
            case "floor": return k.h.tower;
            case "crown": return k.h.crown;
            case "tale": return tales;
            case "page": return Integer.bitCount(pages);
            case "mood": return (long) k.mood;
            case "tech": int n = 0; for (int v : k.tech) n += v; return n;
            case "land": return k.territory;
            case "decor": return Integer.bitCount(decor);
            case "gold": return k.gold;
            case "up": return upgrades;
            case "rec": return recruited;
            case "all": int m = 100; for (int l : k.levels) m = Math.min(m, l); return m;
            default: return k.levels[kind.charAt(1) - '0'];
        }
    }
    boolean questDone(Kingdom k) { return quest < QUEST.length && value((String) quest(quest)[0], k) >= (Integer) quest(quest)[1]; }
    /** Pays the current quest once and moves on. Returns the gold paid, or 0. */
    int claim(Kingdom k) {
        if (!questDone(k)) return 0;
        int gold = (Integer) quest(quest)[2]; quest++; k.gold += gold; return gold;
    }
    boolean buy(int i, Kingdom k) {
        if (i < 0 || i >= DECOR.length || (decor >> i & 1) == 1 || k.gold < DECOR_COST[i]) return false;
        k.gold -= DECOR_COST[i]; decor |= 1 << i; k.ornaments = Integer.bitCount(decor); return true;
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
