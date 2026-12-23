package com.slavs109.tinykingdom;

/** The realm's economy: goods, workers, taxes, happiness, army and research. */
public final class Kingdom {
    static final int GOLD = 0, WOOD = 1, STONE = 2, FOOD = 3, IRON = 4;
    static final int FORGE = 4, OFFLINE_CAP = 28800;
    public static final String[] NAMES = {"Farm", "Lumber mill", "Quarry", "Mine", "House", "Castle"};
    static final String[] JOB = {"Farmers", "Lumberjacks", "Masons", "Miners", "Smiths"};
    static final String[] TAX = {"Kind", "Fair", "Heavy"};
    static final int FORGE_LAND = 3, SCHOOL_LAND = 5;

    /** Recruiting: food, wood, iron, gold, beds, lands needed. */
    static final int[][] UNIT = {{20, 0, 0, 15, 1, 1}, {20, 30, 0, 25, 1, 2}, {50, 0, 20, 60, 2, 4}};
    static final String[] UNIT_NAME = {"Spearman", "Archer", "Knight"}, UNITS = {"Spearmen", "Archers", "Knights"};
    private static final double[] UPKEEP = {.03, .04, .10};

    static final int CROPS = 0, MASONRY = 1, STEEL = 2, SHIELDS = 3, SURGEONS = 4, ROADS = 5;
    static final String[] TECH = {"Crop rotation", "Masonry", "Steel blades", "Tower shields", "Field surgeons", "Wagon roads"};
    static final String[] TECH_GIVES = {"+20% food", "-8% building costs", "+12% attack", "-12% damage taken", "+15% of the fallen recover", "+1 caravan, better prices"};

    public long gold = 100, wood = 100, stone = 80, food = 100, iron = 0;
    public int soldiers = 0, archers = 0, knights = 0, territory = 1;
    public final int[] levels = {1, 1, 1, 1, 1, 1};
    int forge = 1, tax = 1;
    final int[] jobs = {3, 3, 2, 2, 0}, tech = new int[6];
    boolean autoJobs = true;
    double mood = 60;
    int ornaments;
    /** Torn pages found in the story, one bit each; every one is a small lasting gift. */
    int pages;
    /** Heroes, spells and creatures. */
    final Heroes h = new Heroes();
    /** The people of the village and their lives. */
    final Folk folk = new Folk();
    final Missions road = new Missions();
    final Realm realm = new Realm();
    /** Seconds of play since the kingdom began; seasons, daylight and weather all follow it. */
    double clock = 78, hunted = -999, herd = 100;
    boolean page(int n) { return (pages >> n - 1 & 1) == 1; }
    private final double[] part = new double[5];

    // ---- the very beginning
    /** People who have come to live here. A kingdom founded before anybody had to be invited is simply full. */
    int settled = FULL; static final int FULL = 9999, ARRIVE = 7; private double footsteps;
    /** A new kingdom: a peasant, a field of weeds, and nothing else at all. */
    static Kingdom bare(long seed) { Kingdom k = new Kingdom(); k.gold = k.wood = k.stone = k.food = 0; java.util.Arrays.fill(k.levels, 0); k.settled = 0; k.folk.begin(seed); k.shareJobs(); return k; }
    boolean founded() { return settled == FULL; }
    int built() { int n = 0; for (int l : levels) if (l > 0) n++; return n; }
    /** Until the first five buildings stand, Bram works with his own two hands. */
    boolean byHand() { for (int i = 0; i < 5; i++) if (levels[i] == 0) return true; return false; }
    static final int HANDFUL = 2;
    boolean gather(int good) { if (!byHand() || good != WOOD && good != STONE && good != FOOD) return false; add(good, HANDFUL); return true; }
    int room() { return levels[4] == 0 ? 0 : 8 + 2 * levels[4]; }
    /** Folk come down the road by themselves once there is a roof and something to eat. */
    private void arrivals(long d) { if (founded() || settled >= room()) { footsteps = 0; return; } if (food <= 0) return; footsteps += d; while (footsteps >= ARRIVE && settled < room()) { footsteps -= ARRIVE; settled++; folk.arrive(this); } }

    // ---- stock
    long get(int good) { return good == GOLD ? gold : good == WOOD ? wood : good == STONE ? stone : good == FOOD ? food : iron; }
    void add(int good, long n) {
        switch (good) { case GOLD: gold += n; break; case WOOD: wood += n; break; case STONE: stone += n; break; case FOOD: food += n; break; default: iron += n; }
    }

    // ---- people and work
    int people() { return Math.min(settled, room()); }
    int idle() { int n = people(); for (int j : jobs) n -= j; return n; }
    boolean forgeOpen() { return territory >= FORGE_LAND; }
    /** More hands always help, each a little less than the last. Two and a half workers give full output. */
    static double effort(int workers) { return Math.sqrt(workers / 2.5); }
    boolean works(int job) { return job == FORGE ? forgeOpen() : levels[job] > 0; }
    void shareJobs() { int n = people(), m = 0, at = 0; for (int i = 0; i < 5; i++) if (works(i)) m++; for (int i = 0; i < 5; i++) { jobs[i] = works(i) ? n / m + (at < n % m ? 1 : 0) : 0; if (works(i)) at++; } }
    boolean assign(int job, int d) {
        if (!works(job) || d > 0 && idle() < 1 || jobs[job] + d < 0) return false;
        autoJobs = false; jobs[job] += d; return true;
    }

    // ---- happiness
    double moodGoal() {
        double g = 58 + (tax == 0 ? 18 : tax == 2 ? -26 : 0) + 4 * ornaments + (territory >= 4 ? 4 : 0) + (page(5) ? 5 : 0) + h.friends() + Math.min(10, levels[5]) - Math.max(0, troops() * 1.0 / Math.max(1, capacity()) - .8) * 40;
        return Math.max(0, Math.min(100, food > 0 || people() == 0 ? g : g - 40));
    }
    /** From 0.76 when miserable to 1.16 when delighted; exactly 1 at 60. */
    double spirit() { return .76 + .4 * mood / 100; }

    /** The forge never takes more than this share of what comes in, so it cannot starve the builders. */
    static final double FORGE_SHARE = .4;
    /** Net change per second of gold, wood, stone, food and iron. */
    double[] rates() {
        double s = spirit(), a = 1 + folk.craft(0), b = 1 + folk.craft(1), c = 1 + folk.craft(2), d = 1 + folk.craft(3); double[] r = new double[5]; double out = Seasons.work(this);
        r[FOOD] = 1.5 * a * levels[0] * effort(jobs[0]) * s * Seasons.crop(this) * (1 + .2 * tech[CROPS] + (page(2) ? .1 : 0)) - people() * .02 - upkeep();
        r[WOOD] = b * levels[1] * effort(jobs[1]) * s * out - Seasons.hearth(this); r[STONE] = c * levels[2] * effort(jobs[2]) * s * out;
        r[GOLD] = d * levels[3] * effort(jobs[3]) * s + taxIncome();
        if (forgeOpen()) { double q = Math.min(.5 * forge * effort(jobs[FORGE]) * s, FORGE_SHARE * Math.max(0, Math.min(r[WOOD], r[STONE]))); r[IRON] = q; r[WOOD] -= q; r[STONE] -= q; }
        if (byHand()) { if (wood < 20) r[WOOD] += .12; if (stone < 20) r[STONE] += .08; if (food < 20) r[FOOD] += .12; }
        return r;
    }
    double taxIncome() { return people() * new double[] {.02, .05, .10}[tax]; }
    double upkeep() { return soldiers * UPKEEP[0] + archers * UPKEEP[1] + knights * UPKEEP[2]; }

    public void tick(long seconds) {
        long t = Math.max(0, Math.min(OFFLINE_CAP, seconds)); folk.tick(t, this); realm.tick(t, this);
        while (t > 0) {
            long d = Math.min(25, t); t -= d; clock += d; herd = Math.min(100, herd + d * (Seasons.at(this) == Seasons.SPRING ? .05 : .02)); arrivals(d); if (autoJobs) shareJobs(); double[] r = rates();
            for (int i = 0; i < 5; i++) { part[i] += r[i] * d; long n = (long) Math.floor(part[i]); if (get(i) + n < 0) { n = -get(i); part[i] = 0; } else part[i] -= n; add(i, n); }
            mood += (moodGoal() - mood) * (1 - Math.exp(-d / 90.0));
        }
    }

    // ---- building
    /** Wood and stone for the first of each. Nobody asks for gold before there is any. */
    static final int[][] FIRST = {{16, 6}, {20, 10}, {26, 12}, {40, 30}, {10, 6}, {90, 90}};
    long need(int i, int good) { return levels[i] > 0 ? good == IRON ? ironCost(i) : good == FOOD ? 0 : cost(i) : good == WOOD ? FIRST[i][0] : good == STONE ? FIRST[i][1] : 0; }
    public long cost(int i) { return levels[i] == 0 ? FIRST[i][0] : Math.max(1, Math.round(20.0 * levels[i] * levels[i] * (1 - .08 * tech[MASONRY]))); }
    /** Grand buildings need iron fittings from level 8. */
    long ironCost(int i) { int l = levels[i] - 7; return l <= 0 ? 0 : 6L * l * l; }
    boolean canUpgrade(int i) { if (i < 0 || i >= 6 || levels[i] >= 100) return false; for (int g = 0; g < 5; g++) if (get(g) < need(i, g)) return false; return true; }
    public boolean upgrade(int i) {
        if (i < 0 || i >= 6 || !canUpgrade(i)) return false;
        long[] c = new long[5]; for (int g = 0; g < 5; g++) c[g] = need(i, g); for (int g = 0; g < 5; g++) add(g, -c[g]); levels[i]++; return true;
    }
    long forgeCost() { return 60L * forge * forge; }
    boolean upgradeForge() { long c = forgeCost(); if (!forgeOpen() || forge >= 50 || wood < c || stone < c || gold < c) return false; wood -= c; stone -= c; gold -= c; forge++; return true; }

    // ---- research
    long techGold(int i) { int n = tech[i] + 1; return 300L * n * n; }
    long techIron(int i) { int n = tech[i] + 1; return 25L * n * n; }
    boolean research(int i) { if (territory < SCHOOL_LAND || tech[i] >= 3 || gold < techGold(i) || iron < techIron(i)) return false; long g = techGold(i), f = techIron(i); gold -= g; iron -= f; tech[i]++; return true; }

    // ---- army
    public int capacity() { return levels[4] * 10; }
    int count(int u) { return u == 0 ? soldiers : u == 1 ? archers : knights; }
    void muster(int u, int n) { if (u == 0) soldiers += n; else if (u == 1) archers += n; else knights += n; }
    int troops() { return soldiers + archers + 2 * knights; }
    boolean canRecruit(int u) { int[] c = UNIT[u]; return territory >= c[5] && troops() + c[4] <= capacity() && food >= c[0] && wood >= c[1] && iron >= c[2] && gold >= c[3]; }
    public boolean recruit(int u) { if (!canRecruit(u)) return false; int[] c = UNIT[u]; food -= c[0]; wood -= c[1]; iron -= c[2]; gold -= c[3]; muster(u, 1); return true; }

    // ---- war
    long marchFood() { return 8L * troops(); }
    boolean canMarch() { return territory < 100 && troops() > 0 && food >= marchFood(); }
    /** Pays for the march and returns the battle to be fought. */
    Battle march() { if (!canMarch()) return null; food -= marchFood(); Battle b = new Battle(this); java.util.Random r = new java.util.Random(territory * 31L + food + gold); if (territory >= 3) { Rivals.Rival s = h.rivals.stalker(r); if (s != null) { s.level = Math.max(s.level, territory - 2); b.ambush(s); } } return b; }
    /** Seeks out a captain: your leading hero and troops against them and what is left of their band. */
    Battle duel(Rivals.Rival r) { if (troops() == 0 || r.gone) return null; int was = territory; territory = Math.max(1, Math.min(99, r.level)); Battle b = new Battle(this); territory = was; Battle.Squad[] f = Battle.foes(Math.max(1, Math.min(99, r.level))); Battle.Squad c = Battle.captain(r, f, .6), g = f[f.length - 1]; b.them = new Battle.Squad[] {c, new Battle.Squad(g.kind, Math.max(1, g.men / 2), g.name, g.look, g.hpEach, g.atk)}; b.rival = r; b.captain = c; b.duel = true; return b; }
    /** Fights a great house, at their seat or at your own gate. */
    Battle siege(Realm.House h, boolean defending) { if (troops() == 0) return null; Battle b = new Battle(this); b.them = Realm.host(h, territory, defending); b.house = h; b.defending = defending; b.greet(); return b; }
    /** What a fight leaves between you and a captain. Called once, from settle. */
    private void grudge(Battle b) {
        java.util.Random r = new java.util.Random(territory * 77L + gold); if (b.rival != null) { if (b.won()) h.rivals.lost(b.rival, b.last, h.hero); else if (b.fled) h.rivals.youFled(b.rival); else h.rivals.beatYou(b.rival, this, h.hero); return; }
        if (b.floor > 0 || b.mission >= 0 || territory < 3) return; if (h.rivals.all.isEmpty() || !b.won() || r.nextInt(100) < 25) { Rivals.Rival n = h.rivals.create(r, territory); if (n == null) return; b.escaped = n; if (!b.won()) { if (b.fled) h.rivals.youFled(n); else h.rivals.beatYou(n, this, h.hero); } }
    }
    /** A fight on the next floor of the tower: no food, no losses. */
    Battle trial() { return territory < Heroes.TOWER_LAND || troops() == 0 ? null : new Battle(this, h.tower + 1); }
    /** Experience for everyone who fought. Heroes who stayed home learn half as much. */
    int learn(Battle b) {
        int land = b.land, gain = (20 + 12 * land) * (b.them[0].boss ? 3 : 2) / 2; if (!b.won()) gain /= 4; gain = (int) Math.round(gain * (1 + b.extra(6))); int up = 0; for (int i = 0; i < 7; i++) if (h.has(i)) { int n = h.learn(i, i == h.hero ? gain : gain / 2); if (i == h.hero) up = n; }
        for (int u = 0; u < 3; u++) if (b.before[u] > 0) h.drill(u, gain / 3); if (b.pet >= 0) h.grow(b.pet, b.called ? gain / 2 : gain / 4); h.dust += b.dust = b.won() ? (2 + land / 3) * (b.them[0].boss ? 2 : 1) : 0; b.gained = gain; b.crownXp = b.won() ? 20 + 10 * land : 5; return up;
    }
    /** Applies a finished battle once. Returns gold, iron, wood and food won. */
    long[] settle(Battle b) {
        if (b.settled) return new long[4]; b.settled = true; b.levels = learn(b); h.walked(10); if (b.house == null) grudge(b);
        java.util.Random luck = new java.util.Random(b.land * 1009L + gold * 31L + b.round); if (b.won() && (b.duel || b.floor > 0 && b.floor % 5 == 0 || b.them[0].boss || b.land > 2 && luck.nextDouble() < .22 * (1 + b.extra(7)))) { b.find = Gear.find(luck, b.land, b.extra(7) + (b.duel ? .6 : b.them[0].boss ? .3 : 0)); h.dust += h.gear.add(b.find); }
        if (b.floor > 0) { if (!b.won()) return new long[4]; long[] prize = {Heroes.floorGold(b.floor), 0, 0, 0}; gold += prize[0]; h.dust += Heroes.floorDust(b.floor); b.dust += Heroes.floorDust(b.floor); h.tower = Math.max(h.tower, b.floor); return prize; }
        for (int u = 0; u < 3; u++) { int left = b.survivors(u) + b.recovered(u); muster(u, left - count(u)); } if (b.house != null) { long g = realm.after(b.house, b.won(), b.fled, b.defending, this); mood = Math.max(0, Math.min(100, mood + (b.won() ? 6 : -10))); return new long[] {Math.max(0, g), 0, 0, 0}; }
        if (!b.won()) { mood = Math.max(0, mood - 12); return new long[4]; } if (b.duel) { long g = Math.round(60L * b.land * (1 + b.extra(0))); gold += g; mood = Math.min(100, mood + 4); return new long[] {g, 0, 0, 0}; }
        long[] loot = {Math.round((territory + 1) * 100L * (1 + b.extra(0))), 8L * territory, 40L * territory, 40L * territory};
        territory++; gold += loot[0]; iron += loot[1]; wood += loot[2]; food += loot[3]; mood = Math.min(100, mood + 8); return loot;
    }
}
