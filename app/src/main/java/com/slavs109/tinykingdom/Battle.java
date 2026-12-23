package com.slavs109.tinykingdom;

import java.util.ArrayList;
import java.util.List;
import java.util.Random;

/** Turn-based battle rules. The stage plays them out; nothing here knows about drawing. */
final class Battle {
    static final int SPEAR = 0, BOW = 1, HORSE = 2;
    static final int ATTACK = 0, SPECIAL = 1, GUARD = 2, RALLY = 3;
    static final String[] SPECIAL_NAME = {"Shield wall", "Arrow rain", "Thunder charge"};
    static final int[] SPECIAL_COST = {1, 2, 2};
    static final int RALLY_COST = 3, MAX_SPIRIT = 5, ROUND_LIMIT = 25;
    private static final double[] HP = {10, 7, 26}, ATK = {3, 3.6, 8.5};
    private static final String[] FOE = {"Brigands", "Slingers", "Boar riders"};

    static final class Squad {
        int kind, men; String name, look; double hp, hpEach, atk; boolean guard, boss; final int start;
        Squad(int kind, int men, String name, String look, double hpEach, double atk) { this.kind = kind; this.men = start = men; this.name = name; this.look = look; this.hpEach = hpEach; this.atk = atk; hp = men * hpEach; }
        boolean alive() { return hp > 0; }
        double full() { return start * hpEach; }
        void lose(double d) { hp = Math.max(0, hp - d); men = (int) Math.ceil(hp / hpEach - 1e-9); }
        void heal(double d) { if (!alive()) return; hp = Math.min(full(), hp + d); men = (int) Math.ceil(hp / hpEach - 1e-9); }
    }
    /** One blow as it landed. */
    static final class Blow { final Squad on; final int damage, fell; final double edge; Blow(Squad on, int damage, int fell, double edge) { this.on = on; this.damage = damage; this.fell = fell; this.edge = edge; } }

    final Squad[] us, them;
    final int land, before[] = new int[3];
    int spirit = 2, round = 1;
    boolean settled, fled;
    private final double might, armour, surgeons;
    private final Random rnd;

    Battle(Kingdom k) {
        land = k.territory; rnd = new Random(land * 7919L + k.soldiers * 31L + k.archers * 17L + k.knights); might = 1 + .12 * k.tech[Kingdom.STEEL] + (k.page(4) ? .08 : 0); armour = 1 - .12 * k.tech[Kingdom.SHIELDS]; surgeons = .30 + .15 * k.tech[Kingdom.SURGEONS] + (k.page(6) ? .15 : 0); if (k.page(1)) spirit++;
        List<Squad> a = new ArrayList<>(); String[] look = {"spear" + Progress.soldierTier(land), "archer", "knight"};
        for (int u = 0; u < 3; u++) { before[u] = k.count(u); if (before[u] > 0) a.add(new Squad(u, before[u], Kingdom.UNITS[u], look[u], HP[u], ATK[u])); }
        us = a.toArray(new Squad[0]); them = foes(land);
    }
    /** The first six follow the story; after that old rivals come back for sport. */
    static final Object[][] CHAMPION = {{"Baron Crease", "baron", HORSE}, {"Mother Inkblot", "witch", BOW}, {"Sir Snip", "snip", SPEAR}, {"The Moth Queen", "moth", BOW}, {"Captain Smudge", "smudge", HORSE}, {"Mother Inkblot", "witch", BOW}, {"The Big Blot", "blot", SPEAR}, {"Sir Snip, again", "snip", SPEAR}, {"Captain Smudge, again", "smudge", HORSE}, {"The Moth Queen, again", "moth", BOW}};
    /** The host guarding the next land. Every fifth is led by a champion. */
    static Squad[] foes(int land) {
        Random r = new Random(land * 104729L + 5); double men = land == 1 ? 2 : 2.5 * land; List<Squad> f = new ArrayList<>(); boolean inked = land > 25 && (land - 1) / 5 % 6 == 5; String[] look = {inked ? "blot" : "brigand", "slinger", "rider"};
        if (land % 5 == 0) { int c = land / 5 - 1; Object[] q = CHAMPION[c < 6 ? c : 6 + (c - 6) % 4]; double b = men * .5; men -= b; Squad s = new Squad((Integer) q[2], 1, (String) q[0], (String) q[1], b * 12, b * 2.6); s.boss = true; f.add(s); }
        double[] share = {land < 2 ? 1 : .35 + .4 * r.nextDouble(), land < 2 ? 0 : .25 + .35 * r.nextDouble(), land < 4 ? 0 : .2 + .35 * r.nextDouble()}; double sum = share[0] + share[1] + share[2];
        for (int u = 0; u < 3; u++) { int n = (int) Math.round(men * share[u] / sum / (u == HORSE ? 2.4 : 1)); if (n > 0) f.add(new Squad(u, n, inked && u == SPEAR ? "Blotlings" : FOE[u], look[u], HP[u], ATK[u])); }
        return f.toArray(new Squad[0]);
    }
    /** A single number for comparing hosts before a fight. */
    static int strength(Squad[] s) { double h = 0, a = 0; for (Squad q : s) { h += q.hp; a += q.men * q.atk; } return (int) Math.round(Math.sqrt(h * a)); }
    static int strength(Kingdom k) { double h = 0, a = 0; for (int u = 0; u < 3; u++) { h += k.count(u) * HP[u]; a += k.count(u) * ATK[u]; } return (int) Math.round(Math.sqrt(h * a * (1 + .12 * k.tech[Kingdom.STEEL]) / (1 - .12 * k.tech[Kingdom.SHIELDS]))); }

    /** Spears stop horses, horses trample bows, bows pick off spears. */
    static double edge(int a, int d) { return a == d ? 1 : (a + 1) % 3 == d ? .75 : 1.5; }
    static boolean beats(int a, int d) { return edge(a, d) > 1; }

    boolean lost() { for (Squad s : us) if (s.alive()) return false; return true; }
    boolean won() { if (fled || lost()) return false; for (Squad s : them) if (s.alive()) return false; return true; }
    boolean over() { return fled || lost() || won() || round > ROUND_LIMIT; }

    private Blow hit(Squad a, Squad d, double power, boolean ours) {
        double e = edge(a.kind, d.kind), x = a.men * a.atk * e * power * .62 * (.92 + .16 * rnd.nextDouble()) * (ours ? might : armour) * (d.guard ? .5 : 1); int men = d.men, was = (int) Math.ceil(d.hp); d.lose(x); return new Blow(d, Math.min(was, Math.max(1, (int) Math.round(x))), men - d.men, e);
    }
    boolean can(int who, int cmd) { return us[who].alive() && (cmd == SPECIAL ? spirit >= SPECIAL_COST[us[who].kind] : cmd != RALLY || spirit >= RALLY_COST); }
    boolean needsTarget(int who, int cmd) { return cmd == ATTACK || cmd == SPECIAL && us[who].kind == HORSE; }

    /** Carries out an order. timing is 1 for a plain blow, up to 1.3 for a perfect one. */
    List<Blow> order(int who, int cmd, int target, double timing) {
        List<Blow> out = new ArrayList<>(); if (!can(who, cmd)) return out; Squad s = us[who]; s.guard = false; if (target < 0 || target >= them.length || !them[target].alive()) target = firstFoe();
        switch (cmd) {
            case ATTACK: out.add(hit(s, them[target], timing, true)); if (timing > 1.2 || !them[target].alive()) spirit(1); break;
            case GUARD: s.guard = true; spirit(1); break;
            case RALLY: spirit(-RALLY_COST); for (Squad q : us) q.heal(q.full() * .22); break;
            default: spirit(-SPECIAL_COST[s.kind]);
                if (s.kind == SPEAR) for (Squad q : us) q.guard = true; else if (s.kind == BOW) { for (Squad q : them) if (q.alive()) out.add(hit(s, q, .62 * timing, true)); } else out.add(hit(s, them[target], 1.8 * timing, true));
        }
        return out;
    }
    private void spirit(int d) { spirit = Math.max(0, Math.min(MAX_SPIRIT, spirit + d)); }
    int firstFoe() { for (int i = 0; i < them.length; i++) if (them[i].alive()) return i; return 0; }
    boolean sweeps(int foe) { return them[foe].boss && round % 3 == 0; }
    /** Who a foe goes for: usually where it hurts most. */
    int foeTarget(int foe) { int best = -1; double bv = -1; for (int i = 0; i < us.length; i++) if (us[i].alive()) { double v = edge(them[foe].kind, us[i].kind) * (us[i].guard ? .5 : 1) * (.8 + .4 * rnd.nextDouble()); if (v > bv) { bv = v; best = i; } } return best; }
    /** block is 1 for an open hit, down to .65 for a perfect block. */
    List<Blow> foeActs(int foe, int target, double block) {
        List<Blow> out = new ArrayList<>(); Squad f = them[foe]; if (!f.alive() || lost()) return out;
        if (sweeps(foe)) { for (Squad q : us) if (q.alive()) out.add(hit(f, q, .5 * block, false)); } else if (target >= 0 && us[target].alive()) out.add(hit(f, us[target], block, false));
        if (block < .7) spirit(1); return out;
    }
    void nextRound() { round++; for (Squad s : us) s.guard = false; }
    /** A sensible order, for the auto button: command and target. */
    int[] suggest(int who) {
        Squad s = us[who]; int t = firstFoe(); double bv = -1; for (int i = 0; i < them.length; i++) if (them[i].alive()) { double v = edge(s.kind, them[i].kind) * (1 + .5 * (1 - them[i].hp / them[i].full())); if (v > bv) { bv = v; t = i; } }
        double hurt = 0; int alive = 0; for (Squad q : us) if (q.alive()) hurt += 1 - q.hp / q.full(); for (Squad q : them) if (q.alive()) alive++;
        if (spirit >= RALLY_COST && hurt / us.length > .35) return new int[] {RALLY, t}; if (s.kind == HORSE && spirit >= 2) return new int[] {SPECIAL, t}; if (s.kind == BOW && spirit >= 2 && alive > 1) return new int[] {SPECIAL, t}; return new int[] {ATTACK, t};
    }
    int survivors(int unit) { for (Squad s : us) if (s.kind == unit) return s.men; return 0; }
    int recovered(int unit) { return (int) Math.floor((before[unit] - survivors(unit)) * surgeons); }
    /** Plays the rest without anyone at the controls. */
    void finish() { while (!over()) { for (int i = 0; i < us.length && !over(); i++) if (us[i].alive()) { int[] o = suggest(i); order(i, o[0], o[1], 1); } for (int i = 0; i < them.length && !over(); i++) if (them[i].alive()) foeActs(i, foeTarget(i), 1); if (!over()) nextRound(); } }
}
