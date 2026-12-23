package com.slavs109.tinykingdom;

import java.util.ArrayList;
import java.util.List;
import java.util.Random;

/** Turn-based battle rules. The stage plays them out; nothing here knows about drawing. */
final class Battle {
    static final int SPEAR = 0, BOW = 1, HORSE = 2;
    /** SPECIAL is the first special; MORE + n is the n-th. */
    static final int ATTACK = 0, SPECIAL = 1, GUARD = 2, RALLY = 3, MORE = 10;
    static final int RALLY_COST = 3, MAX_SPIRIT = 5, ROUND_LIMIT = 25;
    private static final double[] HP = {10, 7, 26}, ATK = {3, 3.6, 8.5};
    private static final String[] FOE = {"Brigands", "Slingers", "Boar riders"};

    static final class Squad {
        int kind, men; String name, look; double hp, hpEach, atk, shield, ember; boolean guard, boss, myth; boolean ally; int color; int burn, stun, weak, fury, calm, hero = -1, tough = -1, soft = -1; boolean rose; Heroes.Move[] moves = {}; final int start;
        Squad(int kind, int men, String name, String look, double hpEach, double atk) { this.kind = kind; this.men = start = men; this.name = name; this.look = look; this.hpEach = hpEach; this.atk = atk; hp = men * hpEach; }
        boolean alive() { return hp > 0; }
        double full() { return start * hpEach; }
        /** Takes damage, through the shield first. Returns what got through. */
        double take(double d) { double s = Math.min(shield, d); shield -= s; lose(d - s); return d - s; }
        void lose(double d) { hp = Math.max(0, hp - d); men = (int) Math.ceil(hp / hpEach - 1e-9); }
        void heal0(double part) { hp = full() * part; men = (int) Math.ceil(hp / hpEach - 1e-9); }
        void heal(double d) { if (!alive()) return; hp = Math.min(full(), hp + d); men = (int) Math.ceil(hp / hpEach - 1e-9); }
    }
    /** One blow as it landed. */
    static final class Blow { boolean crit, heal; String mark = "", say = ""; final Squad on; final int damage, fell; final double edge; Blow(Squad on, int damage, int fell, double edge) { this.on = on; this.damage = damage; this.fell = fell; this.edge = edge; } }

    final Squad[] us; Squad[] them;
    final int land, before[] = new int[3];
    int spirit = 2, round = 1;
    boolean settled, fled, called; int floor, dust, gained, crownXp, levels, mana, bond, pet = -1; private boolean cast; private final int[] spells = new int[6]; private final double magic, petPower; private final int maxMana;
    static final int BOND = 3; private double grown = 1; double petScale() { return grown; }
    private final double might, armour, surgeons;
    private final Random rnd;

    /** The captain in this fight, if one turned up, and what finally stopped them. */
    Rivals.Rival rival; Squad captain; int how; private final Gear gear; private final int pal, palLevel; int mission = -1, step; boolean duel, defending; Realm.House house; Rivals.Rival escaped; Gear.Item find; private double worn(Squad s, int kind, int base) { return s.hero < 0 ? 0 : gear.trick(s.hero, kind, base); }
    /** A trick only one hero needs to carry for everyone to feel it. */
    private double carried(int base) { double v = 0; for (Squad s : us) if (s.hero >= 0 && s.alive()) v = Math.max(v, worn(s, Gear.ARTIFACT, base)); return v; }
    double extra(int base) { double v = 0; for (Squad s : us) if (s.hero >= 0) v = Math.max(v, worn(s, Gear.ARTIFACT, base)); return v; }
    Battle(Kingdom k) { this(k, 0); }
    /** A road fight: heroes only, with the health they have left. */
    Battle(Kingdom k, int mission, int step, int level, List<Integer> party, double[] part, Squad[] foes) {
        this.mission = mission; this.step = step; land = level; floor = 0; Heroes H = k.h; gear = H.gear; pal = H.palLevel[H.pal] > 0 ? H.pal : -1; palLevel = pal < 0 ? 0 : H.palLevel[pal]; magic = 9 + 2.4 * level; mana = maxMana = H.mana() + bonusMana(H, party); for (int i = 0; i < 6; i++) spells[i] = H.knows(i) ? H.spell[i] : 0; petPower = 0; rnd = new Random(level * 7919L + mission * 131L + step * 17L + H.xp[party.get(0)]); might = armour = 1; surgeons = 0;
        us = new Squad[party.size()]; for (int n = 0; n < us.length; n++) { us[n] = hero(H, party.get(n)); us[n].lose(us[n].full() * (1 - part[party.get(n)])); if (!us[n].alive()) us[n].heal0(.1); } them = foes; ready();
    }
    private static int bonusMana(Heroes H, List<Integer> party) { double v = 0; for (int h : party) v = Math.max(v, H.gear.trick(h, Gear.ARTIFACT, 2)); return (int) v; }
    private static Squad hero(Heroes H, int i) { Squad s = new Squad(Heroes.KIND[i], 1, H.name(i), Heroes.LOOK[i], H.hp(i), H.atk(i)); s.hero = i; s.moves = java.util.Arrays.copyOf(Heroes.SKILL[i], H.skills(i)); return s; }
    /** What gear does before the first order. */
    private void ready() { spirit = Math.min(MAX_SPIRIT, spirit + (int) most(Gear.WEAPON, 7)); for (Squad s : us) if (s.hero >= 0) s.shield = s.full() * worn(s, Gear.ARMOUR, 6); int drum = (int) carried(9), glass = (int) carried(4); if (drum > 0) for (Squad s : us) s.fury = drum; for (int i = 0; i < Math.min(glass, them.length); i++) them[i].stun = 1; if (pet >= 0) bond = Math.min(BOND, (int) carried(3)); }
    private double most(int kind, int base) { double v = 0; for (Squad s : us) v = Math.max(v, worn(s, kind, base)); return v; }
    /** A captain with a grudge pushes in beside the others, or in place of the last of four. */
    void ambush(Rivals.Rival r) { if (rival != null) return; Squad c = captain(r, foes(r.level), .45); int n = Math.min(3, them.length); Squad[] t = java.util.Arrays.copyOf(them, n + 1); t[n] = c; them = t; rival = r; captain = c; }
    static Squad captain(Rivals.Rival r, Squad[] like, double share) { double hp = 0, atk = 0; for (Squad q : like) { hp += q.hp; atk += q.men * q.atk; } Squad c = new Squad(Rivals.LOOK_KIND[r.look], 1, r.name(), Rivals.LOOK[r.look], hp * share, atk * share); c.boss = true; c.tough = r.tough; c.soft = r.soft; return c; }
    Battle(Kingdom k, int floor) {
        gear = k.h.gear; pal = k.h.palLevel[k.h.pal] > 0 ? k.h.pal : -1; palLevel = pal < 0 ? 0 : k.h.palLevel[pal]; this.floor = floor; land = floor > 0 ? Heroes.floorLand(floor) : k.territory; Heroes H = k.h; magic = 9 + 2.4 * land; mana = maxMana = H.mana() + (int) H.gear.trick(H.hero, Gear.ARTIFACT, 2); for (int i = 0; i < 6; i++) spells[i] = H.knows(i) ? H.spell[i] : 0; if (H.pet >= 0 && H.petLevel[H.pet] > 0) pet = H.pet; grown = pet < 0 ? 1 : H.petSize(pet); petPower = pet < 0 ? 0 : .7 + .04 * H.petLevel[pet]; rnd = new Random(land * 7919L + k.soldiers * 31L + k.archers * 17L + k.knights); might = 1 + .12 * k.tech[Kingdom.STEEL] + (k.page(4) ? .08 : 0); armour = 1 - .12 * k.tech[Kingdom.SHIELDS]; surgeons = .30 + .15 * k.tech[Kingdom.SURGEONS] + (k.page(6) ? .15 : 0); if (k.page(1)) spirit++;
        List<Squad> a = new ArrayList<>(); String[] look = {"spear" + Progress.soldierTier(land), "archer", "knight"};
        for (int u = 0; u < 3; u++) { before[u] = k.count(u); if (before[u] > 0) { Squad s = new Squad(u, before[u], Kingdom.UNITS[u], look[u], HP[u] * (1 + .015 * H.drill[u]), ATK[u] * (1 + .03 * H.drill[u])); s.moves = H.drill[u] >= Heroes.VETERAN ? Heroes.UNIT[u] : new Heroes.Move[] {Heroes.UNIT[u][0]}; a.add(s); } }
        if (floor == 0) { Realm.House f = k.realm.helper(-1); if (f != null) { int u = Realm.KIND[f.id], men = Math.max(1, (int) Math.round((1 + .45 * land) / (u == HORSE ? 2.4 : 1))); Squad s = new Squad(u, men, Realm.NAME[f.id] + " allies", new String[] {"liege", "liegebow", "liegehorse"}[u], HP[u], ATK[u]); s.ally = true; s.color = Realm.COLOR[f.id]; s.moves = new Heroes.Move[] {Heroes.UNIT[u][0]}; if (a.size() < 3) a.add(s); } }
        a.add(hero(H, H.hero));
        us = a.toArray(new Squad[0]); them = foes(land); ready();
    }
    /** The first six follow the story; after that old rivals come back for sport. */
    static final Object[][] CHAMPION = {{"Baron Crease", "baron", HORSE}, {"Mother Inkblot", "witch", BOW}, {"Sir Snip", "snip", SPEAR}, {"The Moth Queen", "moth", BOW}, {"Captain Smudge", "smudge", HORSE}, {"Mother Inkblot", "witch", BOW}, {"The Big Blot", "blot", SPEAR}, {"Sir Snip, again", "snip", SPEAR}, {"Captain Smudge, again", "smudge", HORSE}, {"The Moth Queen, again", "moth", BOW}};
    /** The host guarding the next land. Every fifth is led by a champion. */
    static Squad[] foes(int land) {
        Random r = new Random(land * 104729L + 5); double men = land == 1 ? 3 : 3.6 * land, tough = 1 + .035 * Math.min(land, 40) + .012 * Math.max(0, land - 40); List<Squad> f = new ArrayList<>(); boolean inked = land > 25 && (land - 1) / 5 % 6 == 5; String[] look = {inked ? "blot" : "brigand", "slinger", "rider"};
        if (land % 5 == 0) { int c = land / 5 - 1; Object[] q = CHAMPION[c < 6 ? c : 6 + (c - 6) % 4]; double b = men * .5; men -= b; Squad s = new Squad((Integer) q[2], 1, (String) q[0], (String) q[1], b * 12 * tough, b * 2.5 * Math.sqrt(tough)); s.boss = true; f.add(s); }
        int myth = -1; for (int i = 0; i < 6; i++) if (Heroes.MYTH_LAND[i] == land) myth = i; boolean again = land > 30 && land % 5 == 3; if (again) myth = land / 5 % 6;
        if (myth >= 0) { double b = men * .45; men -= b; Squad s = new Squad(Heroes.MYTH_KIND[myth], 1, (again ? "Elder " : "Wild ") + Heroes.MYTH_NAME[myth].toLowerCase(java.util.Locale.ROOT), Heroes.MYTH[myth], b * 12 * tough, b * 2.5 * Math.sqrt(tough)); s.boss = s.myth = true; f.add(s); }
        double[] share = {land < 2 ? 1 : .35 + .4 * r.nextDouble(), land < 2 ? 0 : .25 + .35 * r.nextDouble(), land < 4 ? 0 : .2 + .35 * r.nextDouble()}; double sum = share[0] + share[1] + share[2];
        for (int u = 0; u < 3; u++) { int n = (int) Math.round(men * share[u] / sum / (u == HORSE ? 2.4 : 1)); if (n > 0) f.add(new Squad(u, n, inked && u == SPEAR ? "Blotlings" : FOE[u], look[u], HP[u] * tough, ATK[u] * Math.sqrt(tough))); }
        return f.toArray(new Squad[0]);
    }
    /** A single number for comparing hosts before a fight. */
    static int strength(Squad[] s) { double h = 0, a = 0; for (Squad q : s) { h += q.hp; a += q.men * q.atk; } return (int) Math.round(Math.sqrt(h * a)); }
static int strength(Kingdom k) { double h = 0, a = 0; for (int u = 0; u < 3; u++) { h += k.count(u) * HP[u] * (1 + .015 * k.h.drill[u]); a += k.count(u) * ATK[u] * (1 + .03 * k.h.drill[u]); } if (k.troops() > 0) { h += k.h.hp(k.h.hero); a += k.h.atk(k.h.hero); } return (int) Math.round(Math.sqrt(h * a * (1 + .12 * k.tech[Kingdom.STEEL]) / (1 - .12 * k.tech[Kingdom.SHIELDS]))); }

    /** Spears stop horses, horses trample bows, bows pick off spears. */
    static double edge(int a, int d) { return a == d ? 1 : (a + 1) % 3 == d ? .75 : 1.5; }
    static boolean beats(int a, int d) { return edge(a, d) > 1; }

    boolean lost() { for (Squad s : us) if (s.alive()) return false; return true; }
    boolean won() { if (fled || lost()) return false; for (Squad s : them) if (s.alive()) return false; return true; }
    boolean over() { return fled || lost() || won() || round > ROUND_LIMIT; }

    private Blow hit(Squad a, Squad d, double power, boolean ours) { return hit(a, d, power, ours, 0); }
    private Blow hit(Squad a, Squad d, double power, boolean ours, double luck) {
        double e = edge(a.kind, d.kind), x = a.men * a.atk * e * power * .62 * (.92 + .16 * rnd.nextDouble()) * (ours ? might : armour) * (a.weak > 0 ? .7 : 1) * (a.fury > 0 ? 1.25 : 1); boolean crit = ours && rnd.nextDouble() < .08 + luck + worn(a, Gear.WEAPON, 1); if (ours && d.boss) x *= 1 + worn(a, Gear.WEAPON, 6); if (ours) how = Rivals.BLADE; if (ours && a.kind == BOW) how = Rivals.ARROW; if (style != null) how = kindOf(style, how); Blow b = deal(d, crit ? x * 1.5 : x, e, crit);
        if (ours && a.hero >= 0 && d.alive()) { double burn = worn(a, Gear.WEAPON, 2), ice = worn(a, Gear.WEAPON, 3); if (burn > 0 && rnd.nextDouble() < burn) { d.burn = 3; d.ember = Math.max(d.ember, a.atk * .13); b.mark = "burn"; } if (ice > 0 && d.calm == 0 && rnd.nextDouble() < ice) { d.stun = 1; d.calm = d.boss ? 4 : 2; b.mark = "frozen"; } } if (ours && a.hero >= 0) a.heal(b.damage * worn(a, Gear.WEAPON, 5)); return b;
    }
    /** The flavour of the move being carried out, for captains who have learned to stand it, or to dread it. */
    private String style; private static int kindOf(String fx, int plain) { switch (fx) { case "fire": case "star": return Rivals.FIRE; case "ice": return Rivals.ICE; case "arrows": case "feather": return Rivals.ARROW; case "bolt": case "storm": case "holy": case "ink": case "leaf": case "wind": case "wave": return Rivals.MAGIC; default: return plain; } }
    private Blow deal(Squad d, double x, double e, boolean crit) { boolean theirs = d.hero < 0; for (Squad q : us) theirs &= q != d; String say = ""; if (theirs && d.tough >= 0 && how == d.tough) { x *= .55; say = "Used to it!"; } if (theirs && d.soft >= 0 && how == d.soft) { x *= 1.4; say = "Not that!"; } if (d.hero >= 0) { if (rnd.nextDouble() < worn(d, Gear.ARMOUR, 4)) x = 0; x *= 1 - worn(d, Gear.ARMOUR, 2); } if (d.guard) x *= .5; int men = d.men, was = (int) Math.ceil(d.hp); double real = d.take(x); if (!d.alive() && d.hero >= 0 && !d.rose && worn(d, Gear.ARTIFACT, 8) > 0) { d.rose = true; d.heal0(worn(d, Gear.ARTIFACT, 8)); } if (d == captain && !d.alive()) last = how; Blow b = new Blow(d, real <= 0 ? 0 : Math.min(was, Math.max(1, (int) Math.round(real))), men - d.men, e); b.crit = crit; b.say = say; return b; }
    private Blow mend(Squad s, double part) { double was = s.hp; s.heal(s.full() * part); Blow b = new Blow(s, (int) Math.round(s.hp - was), 0, 1); b.heal = true; return b; }
    /** Bosses shake off a second freeze for a few rounds, so nobody can be held for ever. */
    private void afflict(Squad d, Heroes.Move m, double ember, Blow b) {
        if (!d.alive()) return; if (m.burn > 0 && worn(d, Gear.ARMOUR, 5) == 0) { d.burn = m.burn; d.ember = Math.max(d.ember, ember); b.mark = "burn"; } if (m.weak > 0) { d.weak = m.weak; b.mark = "weak"; } if (m.stun > 0 && d.calm == 0 && rnd.nextInt(100) < m.stun) { d.stun = 1; d.calm = d.boss ? 4 : 2; b.mark = m.fx.equals("ice") ? "frozen" : "stunned"; }
    }
    /** Help for our side: healing, shields, guard, fury and new hope. */
    private void aid(Heroes.Move m, double scale, List<Blow> out) {
        for (Squad q : us) { if (m.revive && !q.alive()) { q.hp = q.full() * .3; q.men = (int) Math.ceil(q.hp / q.hpEach - 1e-9); Blow b = new Blow(q, (int) Math.round(q.hp), 0, 1); b.heal = true; b.mark = "back"; out.add(b); } if (!q.alive()) continue; if (m.heal > 0) out.add(mend(q, m.heal * scale)); if (m.shield > 0) q.shield = Math.max(q.shield, q.full() * m.shield * scale); if (m.guard) q.guard = true; if (m.fury > 0) q.fury = m.fury; }
    }
    private List<Blow> strike(Heroes.Move m, int target, double base, double kind, double scale) {
        List<Blow> out = new ArrayList<>(); if (target < 0 || target >= them.length || !them[target].alive()) target = firstFoe(); if (m.power > 0) for (int i = 0; i < them.length; i++) if (them[i].alive() && (m.aim == Heroes.FOES || i == target)) { how = m.cost == 0 ? Rivals.BEAST : kindOf(m.fx, Rivals.MAGIC); Blow b = deal(them[i], base * m.power * scale * (.92 + .16 * rnd.nextDouble()), 1, false); afflict(them[i], m, base * .16 * scale, b); out.add(b); } aid(m, Math.min(1.6, kind), out); return out;
    }

    // ---- magic and creatures
    int maxMana() { return maxMana; }
    int spellLevel(int s) { return spells[s]; }
    boolean canCast(int s) { return spells[s] > 0 && !cast && mana >= Heroes.SPELL[s].cost && !over(); }
    boolean castDone() { return cast; }
    List<Blow> cast(int s, int target) { if (!canCast(s)) return new ArrayList<>(); cast = true; mana -= Heroes.SPELL[s].cost; double k = 1 + .12 * (spells[s] - 1); return strike(Heroes.SPELL[s], target, magic, k, k); }
    boolean canCall() { return pet >= 0 && bond >= BOND && !over(); }
    List<Blow> call(int target) { if (!canCall()) return new ArrayList<>(); bond = 0; called = true; return strike(Heroes.CALL[pet], target, magic, .8 + .02 * petPower * 10, petPower); }
    /** A spell worth casting now, or -1. */
    int wish() { double hurt = 0; for (Squad q : us) hurt += q.alive() ? 1 - q.hp / q.full() : .5; if (canCast(1) && hurt / us.length > .3) return 1; int best = -1; for (int i = 0; i < 6; i++) if (i != 1 && canCast(i) && (best < 0 || Heroes.SPELL[i].cost > Heroes.SPELL[best].cost)) best = i; return best; }

    Heroes.Move move(int who, int cmd) { int i = cmd == SPECIAL ? 0 : cmd - MORE; Heroes.Move[] m = us[who].moves; return i >= 0 && i < m.length ? m[i] : null; }
    boolean can(int who, int cmd) { if (!us[who].alive()) return false; if (cmd == RALLY) return spirit >= RALLY_COST; if (cmd == ATTACK || cmd == GUARD) return true; Heroes.Move m = move(who, cmd); return m != null && spirit >= m.cost; }
    boolean needsTarget(int who, int cmd) { if (cmd == ATTACK) return true; Heroes.Move m = move(who, cmd); return m != null && cmd != GUARD && cmd != RALLY && m.aim == Heroes.ONE; }

    /** Carries out an order. timing is 1 for a plain blow, up to 1.3 for a perfect one. */
    List<Blow> order(int who, int cmd, int target, double timing) {
        List<Blow> out = new ArrayList<>(); if (!can(who, cmd)) return out; Squad s = us[who]; s.guard = false; if (target < 0 || target >= them.length || !them[target].alive()) target = firstFoe();
        switch (cmd) {
            case ATTACK: out.add(hit(s, them[target], timing, true, timing > 1.2 ? .14 : 0)); if (timing > 1.2) bond = Math.min(BOND, bond + 1); if (timing > 1.2 || !them[target].alive()) spirit(1); break;
            case GUARD: s.guard = true; spirit(1); break;
            case RALLY: spirit(-RALLY_COST); for (Squad q : us) if (q.alive()) out.add(mend(q, .22)); break;
            default: { Heroes.Move m = move(who, cmd); style = m.fx; double skill = 1 + worn(s, Gear.WEAPON, 4); spirit(-m.cost); if (m.power > 0) for (int i = 0; i < them.length; i++) if (them[i].alive() && (m.aim == Heroes.FOES || i == target)) { Blow b = hit(s, them[i], m.power * timing * skill, true, timing > 1.2 ? .14 : 0); afflict(them[i], m, s.men * s.atk * .13, b); out.add(b); } style = null; if (timing > 1.2) bond = Math.min(BOND, bond + 1); aid(m, 1, out); }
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
        if (sweeps(foe)) { Heroes.Move m = curse(f); for (Squad q : us) if (q.alive()) { Blow b = hit(f, q, .5 * block, false); if (block > .7 && rnd.nextInt(100) < 45) afflict(q, m, f.atk * .10, b); out.add(b); } } else if (target >= 0 && us[target].alive()) { Blow b = hit(f, us[target], block * (f.boss ? 1 - worn(us[target], Gear.ARMOUR, 7) : 1), false); out.add(b); double thorn = worn(us[target], Gear.ARMOUR, 3); if (thorn > 0 && b.damage > 0) { how = Rivals.BLADE; out.add(deal(f, b.damage * thorn, 1, false)); } }
        if (block < .7) spirit(1); return out;
    }
    /** What a champion's great blow leaves behind. */
    static Heroes.Move curse(Squad f) { switch (f.look) { case "dragon": case "phoenix": case "smudge": return new Heroes.Move("", "", "fire", 0, 1).burns(); case "yeti": return new Heroes.Move("", "", "ice", 0, 1).stuns(45); case "moth": case "griffin": return new Heroes.Move("", "", "wind", 0, 1).stuns(45); case "leviathan": return new Heroes.Move("", "", "wave", 0, 1).weakens(); case "witch": case "blot": return new Heroes.Move("", "", "ink", 0, 1).weakens(); case "unicorn": return new Heroes.Move("", "", "holy", 0, 1).weakens(); default: return new Heroes.Move("", "", "slash", 0, 1).weakens(); } }
    /** True, once, when a squad must sit this turn out. */
    boolean skips(Squad s) { if (s.stun <= 0) return false; s.stun = 0; return true; }
    /** Ends the round: burns bite, spells fade, mana and the bond grow. Returns what the fire did. */
    List<Blow> nextRound() {
        List<Blow> out = new ArrayList<>(); round++; cast = false; mana = Math.min(maxMana, mana + 1); if (pet >= 0) bond = Math.min(BOND, bond + 1);
        for (Squad[] side : new Squad[][] {us, them}) for (Squad s : side) { s.guard = false; if (!s.alive()) continue; if (s.burn > 0) { s.burn--; Blow b = deal(s, s.ember, 1, false); b.mark = "burn"; out.add(b); if (s.burn == 0) s.ember = 0; } if (s.weak > 0) s.weak--; if (s.fury > 0) s.fury--; if (s.calm > 0) s.calm--; }
        double ring = carried(5); if (ring > 0 && !over()) for (Squad q : us) if (q.alive() && q.hp < q.full()) out.add(mend(q, ring)); double storm = carried(1); if (storm > 0 && round % 3 == 0) for (Squad q : them) if (q.alive()) { how = Rivals.MAGIC; Blow b = deal(q, magic * storm, 1, false); b.mark = "storm"; out.add(b); } return out;
    }
    int last; boolean pals() { return pal >= 0; } int pal() { return pal; }
    /** The pet does its one trick, every other round. Returns what it did, or null when it is busy scratching. */
    List<Blow> trick() {
        if (pal < 0 || round % 2 == 0 || over()) return null; List<Blow> out = new ArrayList<>(); double n = 1 + .06 * palLevel; Squad big = null; for (Squad q : them) if (q.alive() && (big == null || q.hp > big.hp)) big = q;
        switch (pal) { case 0: how = Rivals.BEAST; out.add(deal(big, magic * .16 * n, 1, false)); break; case 1: spirit(1); break; case 2: for (Squad q : us) if (q.alive() && q.hp < q.full()) out.add(mend(q, .04 * n)); break; case 3: for (Squad q : us) if (q.alive()) q.shield = Math.max(q.shield, q.full() * .05 * n); break; case 4: { big.weak = 2; Blow b = new Blow(big, 0, 0, 1); b.mark = "weak"; out.add(b); break; } default: mana = Math.min(maxMana, mana + 1); } return out;
    }
    /** A sensible order, for the auto button: command and target. */
    int[] suggest(int who) {
        Squad s = us[who]; int t = firstFoe(); double bv = -1; for (int i = 0; i < them.length; i++) if (them[i].alive()) { double v = edge(s.kind, them[i].kind) * (1 + .5 * (1 - them[i].hp / them[i].full())); if (v > bv) { bv = v; t = i; } }
        double hurt = 0; int alive = 0; for (Squad q : us) if (q.alive()) hurt += 1 - q.hp / q.full(); for (Squad q : them) if (q.alive()) alive++;
        if (spirit >= RALLY_COST && hurt / us.length > .35) return new int[] {RALLY, t}; int best = -1; double worth = 1.25; for (int i = 0; i < s.moves.length; i++) { Heroes.Move m = s.moves[i]; if (spirit < m.cost) continue; double v = m.power * (m.aim == Heroes.FOES ? .85 * alive : 1) + m.stun / 160.0 + (m.burn > 0 ? .35 : 0) + (m.weak > 0 ? .3 : 0) + m.heal * 9 * hurt / us.length + (m.shield > 0 ? .7 : 0) + (m.fury > 0 ? .6 : 0); if (v > worth) { worth = v; best = i; } } return new int[] {best < 0 ? ATTACK : MORE + best, t};
    }
    /** Called when the foes have been swapped for a great house. */
    void greet() { ready(); }
    int survivors(int unit) { for (Squad s : us) if (s.kind == unit && s.hero < 0 && !s.ally) return s.men; return 0; }
    int recovered(int unit) { return (int) Math.floor((before[unit] - survivors(unit)) * surgeons); }
    /** Plays the rest without anyone at the controls. */
    void finish() { while (!over()) { trick(); if (over()) return; if (canCall()) call(-1); int w = wish(); if (w >= 0) cast(w, -1); for (int i = 0; i < us.length && !over(); i++) if (us[i].alive() && !skips(us[i])) { int[] o = suggest(i); order(i, o[0], o[1], 1); } for (int i = 0; i < them.length && !over(); i++) if (them[i].alive() && !skips(them[i])) foeActs(i, foeTarget(i), 1); if (!over()) nextRound(); } }
}
