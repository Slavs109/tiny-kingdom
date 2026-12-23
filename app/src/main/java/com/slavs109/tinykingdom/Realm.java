package com.slavs109.tinykingdom;

import java.util.ArrayList;
import java.util.List;
import java.util.Random;

/**
 * The six great houses around the Vale. Each has a ruler with a temper, a memory of how Bram has treated them, and business
 * of its own with the others. A house changes through its own dealings; what the others think of Bram follows one public
 * thing, his honour, which he earns by keeping his word and loses by breaking it.
 */
final class Realm {
    static final int OPEN_LAND = 4, STRANGER = 0, TRADE = 1, ALLY = 2, KIN = 3, WAR = 4, SWORN = 5;
    static final String[] NAME = {"Tallow", "Saltmarsh", "Brasswing", "Deepwell", "Carillon", "Ashlar"}, SEAT = {"Wickhold", "Heronry", "The Carapace", "Lowtide", "Bellfoundry", "Greystair"},
        WORDS = {"We burn last", "Still water, sharp beak", "Every shell a shield", "Slow to rise", "Answer when called", "Stone remembers"}, SIGIL = {"candle", "heron", "beetle", "whale", "bell", "tower"};
    static final int[] COLOR = {0xffe0a030, 0xff3f8f8a, 0xffb5782a, 0xff34548f, 0xff8a4a9a, 0xff70798a}, KIND = {Battle.BOW, Battle.BOW, Battle.SPEAR, Battle.SPEAR, Battle.HORSE, Battle.HORSE};
    static final String[] TREATY = {"No treaty", "Trade pact", "Allies", "Kin by marriage", "At war", "Sworn to you"}, TEMPER = {"proud", "honest", "greedy", "warlike", "gentle", "cunning"};
    private static final String[] MEN = {"Aldous", "Berold", "Corvin", "Drustan", "Emeric", "Fulke", "Garrick", "Hollis", "Idris", "Joss"}, WOMEN = {"Averil", "Beatrix", "Corisande", "Dagny", "Elowen", "Frideswide", "Gisela", "Honora", "Isaura", "Jocosa"};
    static final class House {
        int id, name, temper, age, heir, treaty, strength = 100, wealth = 100, like, beaten, talked = -9, truce = -9, spouse; boolean fem, heirFem; final int[] bond = new int[6]; String memory = "Has heard of you, vaguely";
        String ruler() { return (fem ? "Lady " : "Lord ") + (fem ? WOMEN : MEN)[name]; } String heirName() { return (heirFem ? WOMEN : MEN)[heir]; } String full() { return "House " + NAME[id]; }
        String look() { return "lord" + id + (fem ? "f" : "m"); }
    }
    final House[] house = new House[6]; int honour = 50, moon; final List<String> news = new ArrayList<>(); int unread;
    /** A letter waiting for an answer: what it is, from whom, and about whom. */
    static final class Letter { int what, from, about, moon; Letter(int what, int from, int about, int moon) { this.what = what; this.from = from; this.about = about; this.moon = moon; } }
    static final int PACT = 0, ALLIANCE = 1, WEDDING = 2, TRIBUTE = 3, AID = 4, PLOT = 5, THREAT = 6, PEACE = 7, GIFT = 8;
    final List<Letter> letters = new ArrayList<>();
    /** The host at the gates: which house, and when it arrives. -1 when the road is empty. */
    int raider = -1, raidMoon; private double part;

    Realm() { Random r = new Random(4); for (int i = 0; i < 6; i++) { House h = house[i] = new House(); h.id = i; h.temper = new int[] {2, 5, 3, 4, 1, 0}[i]; crown(h, r); h.age = 34 + r.nextInt(20); h.strength = 80 + 12 * i % 50; h.like = new int[] {0, -5, -20, 15, 10, -10}[i]; } for (int i = 0; i < 6; i++) for (int j = i + 1; j < 6; j++) house[i].bond[j] = house[j].bond[i] = r.nextInt(3) - 1; }
    private void crown(House h, Random r) { h.fem = r.nextBoolean(); h.name = r.nextInt(10); h.heirFem = r.nextBoolean(); h.heir = r.nextInt(10); h.age = 22 + r.nextInt(14); }
    private void tell(String s) { news.add(0, s); if (news.size() > 30) news.remove(news.size() - 1); unread++; }
    static String others(int bond) { return bond > 1 ? "allies" : bond < -1 ? "at war" : bond > 0 ? "friendly" : bond < 0 ? "cool" : "indifferent"; }
    int count(int treaty) { int n = 0; for (House h : house) if (h.treaty == treaty) n++; return n; }
    int friends() { return count(ALLY) + count(KIN) + count(SWORN); }
    private void warm(House h, int n) { h.like = Math.max(-100, Math.min(100, h.like + n)); }
    void honour(int n) { honour = Math.max(0, Math.min(100, honour + n)); }

    // ---- time: one moon is one season
    void tick(double seconds, Kingdom k) { if (k.territory < OPEN_LAND) return; away = seconds > 60; part += Math.min(seconds, 4.0 * Seasons.SEASON) / Seasons.SEASON; while (part >= 1) { part--; moon(k); } }
    private boolean away; float phase() { return (float) part; }
    void moon(Kingdom k) {
        moon++; Random r = new Random(moon * 104729L + k.territory * 31L); for (House h : house) { h.strength = Math.min(130 + 2 * k.territory, h.strength + 4 + (h.temper == 3 ? 2 : 0)); h.wealth = Math.min(200, h.wealth + 5); warm(h, Integer.signum((honour - 50) / 12) + (h.like > 0 && h.treaty == STRANGER ? -1 : h.like < 0 ? 1 : 0)); if (moon % 4 == 0) { h.age++; if (h.age > 58 && r.nextInt(100) < (h.age - 56) * 6) succeed(h, r); } }
        for (House h : house) if (h.treaty == SWORN) k.gold += tax(k); quarrels(r);
        for (int i = letters.size() - 1; i >= 0; i--) if (moon - letters.get(i).moon > 3) { Letter l = letters.remove(i); House h = house[l.from]; warm(h, -4); h.memory = "Wrote to you, and heard nothing"; }
        if (raider >= 0) { if (!away && moon > raidMoon + 1) after(house[raider], false, false, true, k); return; } if (letters.size() < 3 && r.nextInt(100) < 72) write(house[r.nextInt(6)], k, r);
        for (House h : house) if (h.treaty == WAR && raider < 0 && moon > h.truce && r.nextInt(100) < 34) { raider = h.id; raidMoon = moon + 1; tell(h.full() + " is marching on the Vale"); }
    }
    static long tax(Kingdom k) { return 40L + 22L * k.territory; }
    private void succeed(House h, Random r) { String old = h.ruler(); boolean fem = h.heirFem; int name = h.heir, temper = r.nextInt(6); crown(h, r); h.fem = fem; h.name = name; h.temper = temper; h.like = h.like / 2 + (h.treaty == KIN ? 15 : 0); h.memory = "Only knows you from stories"; tell(old + " of " + h.full() + " is dead. Long live " + h.ruler() + ", who is " + TEMPER[temper]); if (h.treaty == ALLY && temper == 5 && r.nextInt(100) < 45) { h.treaty = STRANGER; burn(h); tell(h.ruler() + " does not feel bound by old promises"); } }
    /** The houses have lives of their own. */
    private void quarrels(Random r) {
        int a = r.nextInt(6), b = (a + 1 + r.nextInt(5)) % 6; House x = house[a], y = house[b]; int q = r.nextInt(100), bond = x.bond[b]; if (bond <= -2) { if (q < 45) { boolean won = x.strength + r.nextInt(60) > y.strength + r.nextInt(60); House l = won ? y : x; l.strength = Math.max(30, l.strength - 14); tell((won ? x : y).full() + " beat " + l.full() + " in the field"); } else if (q < 75) { bond(a, b, -1); tell(x.full() + " and " + y.full() + " signed a peace nobody likes"); } return; }
        if (q < 22) { bond(a, b, Math.min(2, bond + 1)); tell(bond + 1 >= 2 ? "A wedding joins " + x.full() + " and " + y.full() : x.full() + " and " + y.full() + " feast together"); } else if (q < 44) { boolean betrayal = bond >= 2; bond(a, b, betrayal ? -2 : bond - 1); tell(betrayal ? x.full() + " has betrayed " + y.full() + " at a banquet. The pudding was untouched" : bond - 1 <= -2 ? x.full() + " and " + y.full() + " are at war" : x.full() + " insulted " + y.full() + "'s hat"); }
    }
    private void bond(int a, int b, int v) { house[a].bond[b] = house[b].bond[a] = v; }
    private void write(House h, Kingdom k, Random r) {
        for (Letter l : letters) if (l.from == h.id) return; int what; if (h.treaty == WAR) what = h.strength < 60 || r.nextInt(3) == 0 ? PEACE : THREAT; else if (h.treaty == STRANGER) what = h.like > 8 ? PACT : h.like < -25 || h.temper == 3 && r.nextInt(3) == 0 ? TRIBUTE : GIFT; else if (h.treaty == TRADE) what = h.like > 30 ? r.nextBoolean() ? ALLIANCE : WEDDING : r.nextInt(3) == 0 && h.temper == 2 ? TRIBUTE : GIFT; else what = r.nextInt(3) == 0 ? PLOT : r.nextBoolean() ? AID : GIFT;
        int about = -1; if (what == PLOT || what == AID) { for (int i = 0; i < 6; i++) if (i != h.id && h.bond[i] < 0 && house[i].treaty != SWORN && (about < 0 || h.bond[i] < h.bond[about])) about = i; if (about < 0) what = GIFT; } if (what == WEDDING && k.folk.match(h.heirFem) == null) what = ALLIANCE; letters.add(new Letter(what, h.id, about, moon)); unread++;
    }

    // ---- letters
    String text(Letter l, Kingdom k) {
        House h = house[l.from]; String who = l.about < 0 ? "" : house[l.about].full(); switch (l.what) { case PACT: return "Your turnips are spoken of. Shall we trade?"; case ALLIANCE: return "The roads grow dark. Stand with us, and we shall stand with you."; case WEDDING: { Folk.Person p = k.folk.match(h.heirFem); return "My heir, " + h.heirName() + ", danced with " + (p == null ? "somebody" : p.full()) + " and has talked of nothing else."; } case TRIBUTE: return "Send " + demand(k) + " gold, and we shall go on not noticing you."; case AID: return who + " is at our gates. You gave us your word. Will you send men?"; case PLOT: return who + " sleeps badly, and trusts us. It would be so easy. Join us?"; case THREAT: return "We have counted your spears. It did not take long."; case PEACE: return "Enough. My people want their harvest, and so do yours."; default: return "A small thing for the table. One hears you eat from one."; }
    }
    static String[] answers(int what) { switch (what) { case PACT: return new String[] {"Agree to trade", "Not now"}; case ALLIANCE: return new String[] {"Swear alliance", "Decline kindly"}; case WEDDING: return new String[] {"Bless the match", "Decline kindly"}; case TRIBUTE: return new String[] {"Pay", "Refuse"}; case AID: return new String[] {"Send help", "Break your word"}; case PLOT: return new String[] {"Join the plot", "Refuse"}; case THREAT: return new String[] {"Offer peace", "Count them again"}; case PEACE: return new String[] {"Make peace", "Fight on"}; default: return new String[] {"Send thanks", "Send a gift back"}; } }
    /** What an answer will do, in a few words. */
    String effect(Letter l, boolean yes, Kingdom k) { switch (l.what) { case PACT: return yes ? "Caravans earn more" : "They will shrug"; case ALLIANCE: return yes ? "They fight beside you. Your word is given" : "They will be a little hurt"; case WEDDING: return yes ? "A villager marries, and two houses are kin" : "Somebody will cry"; case TRIBUTE: return yes ? "-" + demand(k) + " gold" : "It may come to blows"; case AID: return yes ? "-" + aidFood(k) + " food, +honour" : "Your honour will suffer"; case PLOT: return yes ? "+" + plunder(k) + " gold. Everyone will know" : "+honour"; case THREAT: return yes ? "-" + demand(k) + " gold for peace" : "The war goes on"; case PEACE: return yes ? "The war ends" : "The war goes on"; default: return yes ? "They will be pleased" : "-" + giftGold(k) + " gold, and they will be delighted"; } }
    static long demand(Kingdom k) { return 60L * k.territory; } static long giftGold(Kingdom k) { return 35L * k.territory; } static long aidFood(Kingdom k) { return 40L * k.territory; } static long plunder(Kingdom k) { return 120L * k.territory; }
    /** Answers a letter. Returns what to tell the player, or null when it cannot be afforded. */
    String answer(Letter l, boolean yes, Kingdom k) {
        House h = house[l.from]; String s; switch (l.what) {
            case PACT: if (yes) { h.treaty = TRADE; warm(h, 10); h.memory = "Trades with you"; s = "The first carts are already rolling"; } else { warm(h, -4); s = "Another time, perhaps"; } break;
            case ALLIANCE: if (yes) { h.treaty = ALLY; warm(h, 18); honour(2); h.memory = "Swore an alliance with you"; s = h.full() + " will stand with you"; } else { warm(h, -6); s = "They understand. Mostly"; } break;
            case WEDDING: if (yes) { Folk.Person p = k.folk.match(h.heirFem); if (p == null) { s = "The moment has passed"; break; } k.folk.wedAway(p, h.heirName(), h.full()); h.treaty = KIN; h.spouse = p.id; warm(h, 30); h.memory = "Your " + p.first() + " married their heir"; k.mood = Math.min(100, k.mood + 8); s = p.first() + " and " + h.heirName() + " are married!"; } else { warm(h, -10); s = "A long letter comes back, slightly damp"; } break;
            case TRIBUTE: if (yes) { if (k.gold < demand(k)) return null; k.gold -= demand(k); warm(h, 8); h.wealth += 10; h.memory = "Took your gold once"; s = "They have stopped noticing you"; } else { warm(h, -14); h.memory = "Asked for tribute, and got a turnip"; s = "You send a turnip instead"; if (h.like < -30 || h.temper == 3) { h.treaty = WAR; tell(h.full() + " declares war on the Vale"); s = "They have declared war"; } } break;
            case AID: if (yes) { if (k.food < aidFood(k)) return null; k.food -= aidFood(k); warm(h, 20); honour(6); h.strength += 8; h.memory = "You came when they called"; s = "They held, because you came"; } else { warm(h, -35); honour(-12); h.treaty = STRANGER; h.memory = "You gave your word, and stayed home"; s = "Nobody says anything. That is the worst part"; } break;
            case PLOT: if (yes) { k.gold += plunder(k); warm(h, 12); honour(-22); House v = house[l.about]; v.like = -80; v.treaty = WAR; burn(v); v.strength = Math.max(30, v.strength - 30); v.memory = "You broke bread with them, and their gate"; tell("By night, " + h.full() + " and the Vale fell on " + v.full()); s = "It worked. You do not sleep well"; } else { honour(8); warm(h, -6); s = "You burn the letter, and feel lighter"; } break;
            case THREAT: if (yes) { if (k.gold < demand(k)) return null; k.gold -= demand(k); peace(h, k); s = "Peace, at a price"; } else { warm(h, -3); s = "There are more than they thought"; } break;
            case PEACE: if (yes) { peace(h, k); honour(4); s = "The fields will be planted after all"; } else { warm(h, -8); s = "So be it"; } break;
            default: if (yes) { warm(h, 5); s = "A very polite reply is sent"; } else { if (k.gold < giftGold(k)) return null; k.gold -= giftGold(k); warm(h, 16); h.memory = "Sends you presents"; s = "They have put it on the mantelpiece"; }
        } letters.remove(l); return s;
    }
    /** A letter written under an old treaty means nothing once that treaty has changed. */
    private void burn(House h) { for (int i = letters.size() - 1; i >= 0; i--) if (letters.get(i).from == h.id) letters.remove(i); }
    private void peace(House h, Kingdom k) { burn(h); h.treaty = STRANGER; h.like = Math.max(h.like, -15); h.truce = moon + 4; h.memory = "Made peace with you"; if (raider == h.id) raider = -1; tell(h.full() + " and the Vale are at peace"); }

    // ---- what Bram can do himself, once a moon with each house
    boolean may(House h) { return moon > h.talked; }
    boolean gift(House h, Kingdom k) { if (!may(h) || h.treaty == WAR || k.gold < giftGold(k)) return false; k.gold -= giftGold(k); h.talked = moon; warm(h, h.temper == 2 ? 18 : h.temper == 0 ? 8 : 12); h.memory = "Sends you presents".equals(h.memory) ? h.memory : "Received a gift from you"; return true; }
    /** The liking needed for the next step up, or 999. */
    static int needs(House h) { return h.treaty == STRANGER ? 10 : h.treaty == TRADE ? 35 + (h.temper == 5 ? 10 : 0) : 999; }
    boolean propose(House h, Kingdom k) { if (!may(h) || needs(h) == 999) return false; h.talked = moon; if (h.like < needs(h)) { warm(h, -2); h.memory = "Turned down your offer"; return false; } h.treaty++; burn(h); warm(h, 8); h.memory = h.treaty == TRADE ? "Trades with you" : "Swore an alliance with you"; tell(h.full() + (h.treaty == TRADE ? " and the Vale will trade" : " and the Vale are allies")); return true; }
    /** Declares war. Turning on a friend is remembered by everybody. */
    void war(House h) { int cost = h.treaty == TRADE ? 8 : h.treaty == ALLY ? 30 : h.treaty == KIN ? 40 : h.treaty == SWORN ? 35 : 2; honour(-cost); if (h.treaty >= ALLY) tell("The Vale has turned on " + h.full()); else tell("The Vale declares war on " + h.full()); h.treaty = WAR; burn(h); h.like = Math.min(h.like, -50); h.memory = cost > 20 ? "You swore an oath, and broke it" : "You declared war on them"; h.truce = moon; }
    /** Their host, dressed in their own colours. defending is a little easier: they have walked all night. */
    static Battle.Squad[] host(House h, int land, boolean defending) { double z = h.strength / 100.0 * (defending ? .85 : 1); Battle.Squad[] f = Battle.foes(Math.max(3, land)); List<Battle.Squad> l = new ArrayList<>(); double hp = 0, atk = 0; for (Battle.Squad s : f) { hp += s.hp; atk += s.men * s.atk; } hp *= z; atk *= z; Battle.Squad c = new Battle.Squad(KIND[h.id], 1, h.ruler(), h.look(), hp * .38, atk * .38); c.boss = true; l.add(c); int[] u = {KIND[h.id], (KIND[h.id] + 1) % 3}; double[] each = {10, 7, 26}; for (int i = 0; i < 2; i++) { double part = i == 0 ? .38 : .24; int men = Math.max(1, (int) Math.round(hp * part / (each[u[i]] * (1 + .035 * Math.min(land, 40))))); Battle.Squad s = new Battle.Squad(u[i], men, NAME[h.id] + new String[] {" spears", " bows", " riders"}[u[i]], new String[] {"liege", "liegebow", "liegehorse"}[u[i]], hp * part / men, atk * part / men); s.color = COLOR[h.id]; l.add(s); } return l.toArray(new Battle.Squad[0]); }
    /** What a battle between the Vale and a house leaves behind. Only that house changes. Returns gold won or lost. */
    long after(House h, boolean won, boolean fled, boolean defending, Kingdom k) {
        if (defending) raider = -1; burn(h); h.truce = moon + 2; if (won) { h.beaten++; h.strength = Math.max(25, h.strength - 26); h.memory = defending ? "Marched on you, and marched home" : "Lost to you on their own ground"; long g = (defending ? 60L : 110L) * k.territory; k.gold += g; if (h.beaten >= 3 && !defending) { h.beaten = 0; h.treaty = SWORN; if (raider == h.id) raider = -1; h.like = 5; h.memory = "Bent the knee to you"; tell(h.full() + " bends the knee"); } else tell("The Vale beat " + h.full() + (defending ? " at the gate" : " at " + SEAT[h.id])); return g; }
        h.memory = fled ? "Saw your back" : "Beat you in the field"; h.beaten = Math.max(0, h.beaten - 1); if (!defending) { tell(h.full() + " held " + SEAT[h.id]); return 0; } long g = Math.min(k.gold / 8, 90L * k.territory); k.gold -= g; k.food -= Math.min(k.food / 8, 60L * k.territory); tell(h.full() + " broke through the gate and went home with a full cart"); return -g;
    }
    /** A friendly house that will send a squad to a fight, or null. */
    House helper(int against) { House b = null; for (House h : house) if (h.id != against && (h.treaty == ALLY || h.treaty == KIN || h.treaty == SWORN) && (b == null || h.like > b.like)) b = h; return b; }
    double tradeBonus() { return Math.min(.40, .08 * (count(TRADE) + friends())); }

    String save() { StringBuilder b = new StringBuilder(); b.append(honour).append(',').append(moon).append(',').append((int) (part * 1000)).append(',').append(raider).append(',').append(raidMoon); for (House h : house) { b.append(';'); int[] v = {h.name, h.temper, h.age, h.heir, h.treaty, h.strength, h.wealth, h.like, h.beaten, h.talked, h.truce, h.spouse, h.fem ? 1 : 0, h.heirFem ? 1 : 0}; for (int x : v) b.append(x).append(','); for (int x : h.bond) b.append(x).append(','); b.append(h.memory.replace(',', ' ').replace(';', ' ')); } for (Letter l : letters) b.append(";L").append(l.what).append(',').append(l.from).append(',').append(l.about).append(',').append(l.moon); for (int i = 0; i < Math.min(12, news.size()); i++) b.append(";!").append(news.get(i).replace(';', '.')); return b.toString(); }
    void load(String s) {
        if (s.isEmpty()) return; String[] q = s.split(";"), f = q[0].split(","); honour = Integer.parseInt(f[0]); moon = Integer.parseInt(f[1]); part = Integer.parseInt(f[2]) / 1000.0; raider = Integer.parseInt(f[3]); raidMoon = Integer.parseInt(f[4]); letters.clear(); news.clear();
        for (int i = 0; i < 6; i++) { String[] v = q[i + 1].split(",", 21); int[] n = new int[20]; for (int j = 0; j < 20; j++) n[j] = Integer.parseInt(v[j]); House h = house[i]; h.name = n[0]; h.temper = n[1]; h.age = n[2]; h.heir = n[3]; h.treaty = n[4]; h.strength = n[5]; h.wealth = n[6]; h.like = n[7]; h.beaten = n[8]; h.talked = n[9]; h.truce = n[10]; h.spouse = n[11]; h.fem = n[12] == 1; h.heirFem = n[13] == 1; System.arraycopy(n, 14, h.bond, 0, 6); h.memory = v[20]; }
        for (int i = 7; i < q.length; i++) if (q[i].startsWith("L")) { String[] v = q[i].substring(1).split(","); letters.add(new Letter(Integer.parseInt(v[0]), Integer.parseInt(v[1]), Integer.parseInt(v[2]), Integer.parseInt(v[3]))); } else if (q[i].startsWith("!")) news.add(q[i].substring(1)); unread = 0;
    }
}
