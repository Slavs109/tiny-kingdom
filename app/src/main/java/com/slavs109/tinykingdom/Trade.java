package com.slavs109.tinykingdom;

import java.util.Random;

/** Prices, caravans and the travelling merchant. Everything runs on the clock, so it also moves while you are away. */
final class Trade {
    static final int OPEN_LAND = 2, SLOTS = 4;
    static final int[] GOODS = {Kingdom.WOOD, Kingdom.STONE, Kingdom.FOOD, Kingdom.IRON};
    static final String[] NAME = {"Gold", "Wood", "Stone", "Food", "Iron"}, ICON = {"gold", "wood", "stone", "food", "iron"};
    static final double[] BASE = {1, .8, 1, .7, 4};
    private static final long BEAT = 60_000, OFFER = 600_000;

    /** name, words, wants, pays in, profit, seconds, lands needed. */
    static final Object[][] TOWN = {
        {"Foldhaven", "Hungry fishermen, honest coin.", Kingdom.FOOD, Kingdom.GOLD, 1.5, 180, 2},
        {"Quillmere", "Scribes need endless timber.", Kingdom.WOOD, Kingdom.GOLD, 1.7, 600, 3},
        {"Inkwell Port", "Paying well for good stone.", Kingdom.STONE, Kingdom.GOLD, 1.9, 1500, 5},
        {"Vellum Keep", "Mountain smiths who trade in iron.", Kingdom.FOOD, Kingdom.IRON, 2.0, 2700, 6},
        {"Cardwick", "A great city with an appetite for iron.", Kingdom.IRON, Kingdom.GOLD, 2.3, 7200, 8}};

    static final class Caravan { int town, escort; long cargo, leaves, back, pay; boolean raided; }

    final double[] price = {1, 1, 1, 1, 1};
    final float[][] past = new float[5][16];
    final Caravan[] caravans = new Caravan[SLOTS];
    long beat = -1, offerBeat = -1; int offersTaken, trips;

    Trade() { for (float[] p : past) java.util.Arrays.fill(p, 1); }

    /** Moves the market to the present. Prices wander, then drift home. */
    void advance(long now) {
        long b = now / BEAT; if (beat < 0 || b < beat) beat = b; if (b - beat > 90) beat = b - 90;
        while (beat < b) { beat++; for (int g : GOODS) { Random r = new Random(beat * 31 + g * 7 + 3); r.nextInt(); price[g] = limit(price[g] + (1 - price[g]) * .10 + (r.nextDouble() - .5) * .16); note(g); } }
        long o = now / OFFER; if (o != offerBeat) { offerBeat = o; offersTaken = 0; }
    }
    private void note(int g) { System.arraycopy(past[g], 1, past[g], 0, 15); past[g][15] = (float) price[g]; }
    private static double limit(double v) { return Math.max(.4, Math.min(2.4, v)); }

    private static double depth(Kingdom k) { return 260 + 90.0 * k.territory; }
    double spread(Kingdom k) { return .14 - .03 * k.tech[Kingdom.ROADS]; }
    /** What n units cost, including how the purchase itself moves the price. */
    long buyCost(int g, long n, Kingdom k) { return Math.max(1, (long) Math.ceil(n * BASE[g] * price[g] * (1 + spread(k)) * (1 + .5 * n / depth(k)))); }
    long sellGain(int g, long n, Kingdom k) { return (long) Math.floor(n * BASE[g] * price[g] * (1 - spread(k)) / (1 + .5 * n / depth(k))); }
    boolean buy(int g, long n, Kingdom k) { if (n <= 0) return false; long c = buyCost(g, n, k); if (k.gold < c) return false; k.gold -= c; k.add(g, n); price[g] = limit(price[g] * (1 + n / depth(k))); past[g][15] = (float) price[g]; return true; }
    boolean sell(int g, long n, Kingdom k) { if (n <= 0 || k.get(g) < n) return false; long c = sellGain(g, n, k); if (c <= 0) return false; k.add(g, -n); k.gold += c; price[g] = limit(price[g] / (1 + n / depth(k))); past[g][15] = (float) price[g]; return true; }

    // ---- caravans
    int slots(Kingdom k) { return 1 + k.tech[Kingdom.ROADS]; }
    int freeSlot(Kingdom k) { for (int i = 0; i < slots(k); i++) if (caravans[i] == null) return i; return -1; }
    boolean waiting(long now) { for (Caravan c : caravans) if (c != null && now >= c.back) return true; return false; }
    static int wants(int t) { return (Integer) TOWN[t][2]; }
    static int pays(int t) { return (Integer) TOWN[t][3]; }
    static long load(int size, Kingdom k) { return 30L * k.territory * new int[] {1, 3, 8}[size]; }
    static int risk(int t, int escort, Kingdom k) { return Math.max(0, risk(t, escort) - (k.page(3) ? 6 : 0)); }
    static int risk(int t, int escort) { return Math.max(0, 14 + 5 * t - 4 * escort); }
    long payFor(int t, long cargo) { int w = wants(t), p = pays(t); return Math.max(1, Math.round(cargo * BASE[w] * (Double) TOWN[t][4] / BASE[p])); }
    /** Sends goods to a town. Escorting spearmen leave the army until it returns. */
    boolean send(int t, int size, int escort, Kingdom k, long now) {
        int slot = freeSlot(k); long cargo = load(size, k); int w = wants(t); if (slot < 0 || k.territory < (Integer) TOWN[t][6] || k.get(w) < cargo || k.soldiers < escort || escort < 0) return false;
        Caravan c = new Caravan(); c.town = t; c.escort = escort; c.cargo = cargo; c.leaves = now; c.back = now + (Integer) TOWN[t][5] * 1000L; c.pay = Math.round(payFor(t, cargo) * (1 + k.realm.tradeBonus())); trips++;
        Random r = new Random(now / 1000 * 31 + trips * 977L + t); r.nextInt(); c.raided = r.nextInt(100) < risk(t, escort, k); if (c.raided) c.pay = Math.max(1, c.pay * 2 / 5); k.add(w, -cargo); k.soldiers -= escort; caravans[slot] = c; return true;
    }
    /** Unloads a returned caravan. */
    Caravan collect(int slot, Kingdom k, long now) { Caravan c = caravans[slot]; if (c == null || now < c.back) return null; caravans[slot] = null; k.add(pays(c.town), c.pay); k.soldiers += c.escort; return c; }

    // ---- the travelling merchant: three swaps, renewed every ten minutes
    /** give good, amount, get good, amount. */
    long[] offer(int i, Kingdom k) {
        Random r = new Random(offerBeat * 53 + i * 11 + 1); r.nextInt(); int a = GOODS[r.nextInt(4)], b = a; while (b == a) b = r.nextInt(5); long n = (20 + 10 * r.nextInt(6)) * (long) Math.max(1, k.territory) / (a == Kingdom.IRON ? 4 : 1); double deal = .95 + .5 * r.nextDouble(); return new long[] {a, Math.max(1, n), b, Math.max(1, Math.round(n * BASE[a] / BASE[b] * deal))};
    }
    boolean taken(int i) { return (offersTaken >> i & 1) == 1; }
    boolean swap(int i, Kingdom k) { long[] o = offer(i, k); if (taken(i) || k.get((int) o[0]) < o[1]) return false; k.add((int) o[0], -o[1]); k.add((int) o[2], o[3]); offersTaken |= 1 << i; return true; }
    long offerLeft(long now) { return (OFFER - now % OFFER) / 1000; }
}
