package com.slavs109.tinykingdom;

import java.util.ArrayList;
import java.util.List;
import java.util.Random;

/** Weapons, armour and artifacts: what they do, who wears them, and what is in the bag. */
final class Gear {
    static final int WEAPON = 0, ARMOUR = 1, ARTIFACT = 2, BAG = 60;
    static final class Item { int kind, base, rare, owner = -1; Item(int kind, int base, int rare) { this.kind = kind; this.base = base; this.rare = rare; } }
    static final String[] KIND = {"Weapon", "Armour", "Artifact"}, RARE = {"Common", "Fine", "Rare", "Storied", "Legendary"};
    static final int[] COLOR = {0xff9aa5b5, 0xff4fae4d, 0xff3f7fd6, 0xff8a55c4, 0xfff28a2e};
    static final String[][] NAME = {
        {"Turnip Fork", "Letter Opener", "Candle Blade", "Frost Quill", "Thunder Mallet", "Rose Thorn", "Moon Sickle", "Comet Pen"},
        {"Patched Coat", "Cork Vest", "Tin Breastplate", "Thistle Mail", "Owl Cloak", "Snow Mantle", "Dawn Plate", "Dragonscale"},
        {"Lucky Button", "Bottled Storm", "Everfull Inkwell", "Songbird Whistle", "Upside-down Hourglass", "Mushroom Ring", "Old Crown", "Magnet Compass", "Second-chance Feather", "War Drum"}};
    /** Share added to attack or health by rarity, before the item's own trick. */
    static final double[] POWER = {.06, .12, .20, .30, .45}; private static final double[] TRICK = {1, 1.35, 1.8, 2.4, 3.2};
    /** Which are too strong to find early: the lowest land or mission level for each base. */
    private static final int[][] FROM = {{1, 1, 3, 5, 6, 8, 10, 14}, {1, 1, 3, 6, 5, 7, 11, 14}, {1, 6, 4, 4, 9, 3, 5, 5, 10, 8}};

    final List<Item> bag = new ArrayList<>();

    /** The size of an item's trick; each base reads it in its own way, as {@link #gives} says. */
    static double trick(Item i) {
        double t = TRICK[i.rare]; switch (i.kind * 10 + i.base) { case 1: return .06 * t; case 2: return .14 * t; case 3: return .07 * t; case 4: return .10 * t; case 5: return .06 * t; case 6: return .12 * t; case 7: return i.rare > 2 ? 2 : 1;
            case 10: return .02 * t; case 11: return .08 * t; case 12: return .05 * t; case 13: return .09 * t; case 14: return .06 * t; case 15: return .04 * t; case 16: return .08 * t; case 17: return .10 * t;
            case 20: return .10 * t; case 21: return .22 * t; case 22: return i.rare > 2 ? 3 : i.rare > 0 ? 2 : 1; case 23: return i.rare > 2 ? 2 : 1; case 24: return i.rare > 2 ? 2 : 1; case 25: return .02 * t; case 26: return .12 * t; case 27: return .10 * t; case 28: return Math.min(1, .25 * t); case 29: return i.rare > 2 ? 4 : i.rare > 0 ? 3 : 2; default: return .03 * t; }
    }
    static String gives(Item i) {
        String p = Math.round(trick(i) * 100) + "%"; int n = (int) trick(i); switch (i.kind * 10 + i.base) {
            case 1: return "+" + p + " critical chance"; case 2: return p + " chance to set a foe burning"; case 3: return p + " chance to freeze a foe"; case 4: return "Skills hit " + p + " harder"; case 5: return "Heals " + p + " of the damage dealt"; case 6: return "+" + p + " against champions"; case 7: return "Starts with " + n + " more courage";
            case 10: return "+" + p + " health"; case 11: return "+" + p + " health"; case 12: return "Blows land " + p + " softer"; case 13: return "Attackers take " + p + " back"; case 14: return p + " chance to dodge"; case 15: return "Never burns, +" + p + " health"; case 16: return "Starts with a " + p + " shield"; case 17: return "Champions hit " + p + " softer";
            case 20: return "+" + p + " gold from victories"; case 21: return "Lightning every third round"; case 22: return "+" + n + " mana in battle"; case 23: return "The creature's bond starts at " + n; case 24: return "The first " + (n > 1 ? n + " foes miss" : "foe misses") + " a turn"; case 25: return "Heals everyone " + p + " a round"; case 26: return "+" + p + " experience"; case 27: return "Finds items " + p + " more often"; case 28: return "Falls once, rises with " + p + " health"; case 29: return "Everyone is roused for " + n + " rounds"; default: return "+" + p + " attack"; }
    }
    static String name(Item i) { return NAME[i.kind][i.base]; }
    static String icon(Item i) { return "it_" + i.kind + "_" + i.base; }
    static int melt(Item i) { return new int[] {2, 5, 12, 28, 60}[i.rare]; }

    Item worn(int hero, int kind) { for (Item i : bag) if (i.owner == hero && i.kind == kind) return i; return null; }
    double power(int hero, int kind) { Item i = worn(hero, kind); return i == null ? 0 : POWER[i.rare] + (kind == WEAPON && i.base == 0 || kind == ARMOUR && (i.base == 0 || i.base == 1 || i.base == 5) ? trick(i) : 0); }
    double trick(int hero, int kind, int base) { Item i = worn(hero, kind); return i == null || i.base != base ? 0 : trick(i); }
    /** Puts an item on a hero, taking off what was there; again to take it off. */
    void wear(Item i, int hero) { if (i.owner == hero) { i.owner = -1; return; } Item old = worn(hero, i.kind); if (old != null) old.owner = -1; i.owner = hero; }
    /** Adds an item; a full bag turns the plainest spare into stardust. Returns the dust gained. */
    int add(Item i) { bag.add(i); if (bag.size() <= BAG) return 0; Item worst = i; for (Item o : bag) if (o.owner < 0 && o.rare < worst.rare) worst = o; bag.remove(worst); return melt(worst); }
    boolean remove(Item i) { return i.owner < 0 && bag.remove(i); }

    /** A random find. level opens better things; luck is a share added to the odds of a better rarity. */
    static Item find(Random r, int level, double luck) { int kind = r.nextInt(3), base; do base = r.nextInt(NAME[kind].length); while (FROM[kind][base] > level); return new Item(kind, base, rarity(r, level, luck)); }
    static int rarity(Random r, int level, double luck) { double q = r.nextDouble() / (1 + luck + level * .02); return q < .012 && level > 7 ? 4 : q < .06 && level > 4 ? 3 : q < .20 ? 2 : q < .50 ? 1 : 0; }

    String save() { StringBuilder b = new StringBuilder(); for (Item i : bag) b.append(i.kind).append('.').append(i.base).append('.').append(i.rare).append('.').append(i.owner).append(';'); return b.toString(); }
    void load(String s) { bag.clear(); for (String q : s.split(";")) { String[] f = q.split("\\."); if (f.length < 4) continue; int k = Integer.parseInt(f[0]), b = Integer.parseInt(f[1]); if (k > 2 || b >= NAME[k].length) continue; Item i = new Item(k, b, Integer.parseInt(f[2])); i.owner = Integer.parseInt(f[3]); bag.add(i); } }
}
