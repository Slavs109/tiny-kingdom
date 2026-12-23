package com.slavs109.tinykingdom;

import java.util.ArrayList;
import java.util.List;
import java.util.Random;

/** Adventures for heroes alone: three fights on one road, with a choice at every rest, and something to bring home. */
final class Missions {
    private static final String[] PLACE = {"hills", "marsh", "forest", "snow", "coast", "ink"};
    static final int STEPS = 3, PARTY = 3;
    /** name, land needed, backdrop, level, what it is about, the last foe, how that foe looks, the kind of find (-1 any) */
    static final Object[][] LIST = {
        {"The Turnip Thief", 1, 0, 1, "Something has been at the turnips. It left boot prints.", "The Turnip Thief", "brigand", 0},
        {"Ducks on the Bridge", 2, 0, 2, "Slingers have taken the bridge, and the ducks have taken sides.", "Bridge Boss Bobbin", "captain1", 1},
        {"Lantern Hollow", 3, 1, 4, "The lanterns in the hollow light themselves. Nobody asked them to.", "The Lamplighter", "witch", 2},
        {"The Howling Cellar", 5, 5, 6, "Fennick's cellar has started to sing back.", "The Echo", "blot", 0},
        {"Wolfless Wood", 6, 2, 8, "There are no wolves in Wolfless Wood. So what is chasing the wolves?", "Old Tusk", "rider", 1},
        {"The Frozen Post", 8, 3, 10, "A sack of letters is stuck in the ice, and one of them is ticking.", "The Postmaster", "snip", 2},
        {"Griffin's Laundry", 10, 0, 12, "Someone must fetch the washing from the griffin's nest.", "Mother Griffin", "griffin", 1},
        {"The Drowned Inn", 12, 4, 14, "At low tide the inn opens. It has been a long time since low tide.", "The Drowned Landlord", "smudge", 2},
        {"A Knight for Hire", 14, 2, 17, "A suit of armour is taking jobs. There is nobody in it.", "The Empty Knight", "snip", 1},
        {"Moonmilk", 17, 3, 20, "The yeti has the only cow that gives moonmilk, and the yeti is very fond of her.", "The Cowherd", "yeti", 2},
        {"The Paper Mines", 20, 5, 24, "They are digging for blank pages, down where the ink comes from.", "The Foreman", "captain0", 0},
        {"Tea with a Dragon", 24, 1, 28, "The invitation says four o'clock, and to bring a fireproof cup.", "The Hostess", "dragon", 1},
        {"The Lighthouse Below", 28, 4, 32, "A light shines up from the sea bed every night at nine.", "The Keeper", "leviathan", 2},
        {"The Unwritten Road", 34, 5, 38, "The road ends where the author stopped. Somebody is still walking on it.", "The Draft", "blot", 0},
        {"The Bird That Was Yesterday", 40, 2, 45, "It has burned down every tomorrow so far.", "Yesterday", "phoenix", 2}};
    static String name(int m) { return (String) LIST[m][0]; } static int land(int m) { return (Integer) LIST[m][1]; } static String place(int m) { return PLACE[(Integer) LIST[m][2]]; } static String about(int m) { return (String) LIST[m][4]; } static int find(int m) { return (Integer) LIST[m][7]; }
    /** Times each road has been walked to the end; it grows harder, and pays better, every time. */
    final int[] done = new int[LIST.length];
    int level(int m) { return Math.min(60, (Integer) LIST[m][3] + 4 * Math.min(done[m], 10)); }
    boolean open(int m, Kingdom k) { return k.territory >= land(m); }

    /** One journey under way. */
    static final class Run { int mission, step, level; final List<Integer> party = new ArrayList<>(); final double[] part = {1, 1, 1, 1, 1, 1, 1}; int xp, dust, blessing; long gold; final List<Gear.Item> found = new ArrayList<>(); boolean over, won; int[] choice = {0, 1}; final int[] up = new int[7]; }
    Run run;
    Run start(int m, List<Integer> party, Kingdom k) { if (!open(m, k) || party.isEmpty() || party.size() > PARTY) return null; for (int h : party) if (!k.h.has(h) || k.h.busy(h)) return null; run = new Run(); run.mission = m; run.level = level(m); run.party.addAll(party); return run; }

    /** The hosts on the road are measured against heroes of the road's level, one for each who walks it. */
    static Battle.Squad[] foes(int m, int step, int level, int party) {
        Random r = new Random(m * 101L + step * 7L + level); double n = (.5 + .5 * party) * (level < 2 ? .8 : level < 3 ? 1 : 1.18 + .008 * level), hp = (34 + 13 * level) * n * new double[] {.9, 1.2, 1.9}[step], atk = (9 + 2.8 * level) * n * new double[] {.50, .62, .80}[step] * (level < 3 ? .8 : 1.12); List<Battle.Squad> f = new ArrayList<>(); String[] look = place(m).equals("ink") ? new String[] {"blot", "slinger", "rider"} : new String[] {"brigand", "slinger", "rider"}, name = {place(m).equals("ink") ? "Blotlings" : "Brigands", "Slingers", "Boar riders"}; double[] each = {10, 7, 26};
        if (step == 2) { String who = (String) LIST[m][6]; int kind = who.equals("rider") || who.equals("smudge") || who.equals("dragon") || who.equals("captain2") ? Battle.HORSE : who.equals("captain1") || who.equals("witch") || who.equals("griffin") || who.equals("phoenix") ? Battle.BOW : Battle.SPEAR; Battle.Squad b = new Battle.Squad(kind, 1, (String) LIST[m][5], who, hp * .62, atk * .62); b.boss = true; b.myth = Puppet.mythical(who); f.add(b); hp *= .38; atk *= .38; }
        int kinds = step == 1 && level > 3 ? 2 : 1, first = r.nextInt(level < 4 ? 2 : 3); for (int i = 0; i < kinds; i++) { int u = (first + i) % 3, men = Math.max(1, (int) Math.round(hp / kinds / (each[u] * (1 + .05 * level)))); f.add(new Battle.Squad(u, men, name[u], look[u], hp / kinds / men, atk / kinds / men)); } return f.toArray(new Battle.Squad[0]);
    }
    Battle battle(Kingdom k) { Battle b = new Battle(k, run.mission, run.step, run.level, run.party, run.part, foes(run.mission, run.step, run.level, run.party.size())); if (run.blessing == 1) b.spirit = 5; else if (run.blessing == 2) for (Battle.Squad s : b.us) s.shield = Math.max(s.shield, s.full() * .25); run.blessing = 0; return b; }

    static final String[] REST = {"Rest by a fire", "Search the wagon", "Follow the music", "Drink from the well", "Sharpen everything"}, REST_GIVES = {"Everyone recovers 45% health", "Gold, and perhaps a find", "Start the next fight with full courage", "Everyone gets a shield", "Experience for the party"};
    /** After a fight: carry the wounds on, and either offer two ways or finish the road. */
    void after(Battle b, Kingdom k) {
        Run q = run; if (q == null || q.over) return; for (Battle.Squad s : b.us) q.part[s.hero] = Math.max(0, s.hp / s.full()); b.settled = true; if (!b.won()) { finish(k, false); return; }
        q.xp += 14 + 9 * q.level; q.gold += 15 + 9L * q.level; q.step++; if (q.step >= STEPS) { finish(k, true); return; } Random r = new Random(q.level * 31L + q.step + k.h.dust); int a = q.step == 1 ? r.nextInt(2) : 0, c = 1 + r.nextInt(4); q.choice = new int[] {a, c == a ? 2 : c};
    }
    void choose(int which, Kingdom k) {
        Run q = run; Random r = new Random(q.level * 131L + q.step * 17L + k.gold); switch (q.choice[which]) { case 0: for (int h : q.party) q.part[h] = Math.min(1, q.part[h] + .45); break; case 1: q.gold += 25 + 14L * q.level; if (r.nextInt(100) < 45) q.found.add(Gear.find(r, q.level, 0)); break; case 2: q.blessing = 1; break; case 3: q.blessing = 2; break; default: q.xp += 16 + 10 * q.level; }
    }
    /** Pays out. Heroes who gave up on the road still learned from what they won. */
    private void finish(Kingdom k, boolean won) {
        Run q = run; q.over = true; q.won = won; Heroes h = k.h; if (won) { q.xp += 30 + 16 * q.level; q.dust = 3 + q.level / 3; double luck = .4 + .1 * done[q.mission]; for (int p : q.party) luck = Math.max(luck, .4 + h.gear.trick(p, Gear.ARTIFACT, 7)); Random r = new Random(q.level * 977L + k.gold + h.dust); Gear.Item i = Gear.find(r, q.level + 2, luck); int want = find(q.mission); for (int t = 0; t < 60 && i.kind != want; t++) i = Gear.find(r, q.level + 2, luck); if (done[q.mission] == 0 && i.rare == 0) i.rare = 1; q.found.add(i); done[q.mission]++; }
        double more = 0; for (int p : q.party) more = Math.max(more, h.gear.trick(p, Gear.ARTIFACT, 6)); q.xp = (int) Math.round(q.xp * (1 + more)); for (int p : q.party) q.up[p] = h.learn(p, q.xp); k.gold += q.gold; h.dust += q.dust; for (Gear.Item i : q.found) h.dust += h.gear.add(i); h.walked(won ? 14 : 5);
    }
}
