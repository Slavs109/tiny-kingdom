package com.slavs109.tinykingdom;

import java.util.ArrayList;
import java.util.List;
import java.util.Random;

/**
 * Brigand captains who got away and have not forgotten. Each one is shaped only by their own meetings
 * with you: how the last fight ended decides what they say, what they wear, what they have learned to
 * withstand and what they are now afraid of. Nothing that happens to one captain changes another, there
 * are no ranks among them, and enough mercy ends a grudge for good.
 */
final class Rivals {
    static final int BLADE = 0, ARROW = 1, FIRE = 2, ICE = 3, BEAST = 4, MAGIC = 5, MAX = 5, PEACE = 3;
    /** How a meeting ended, from their side. */
    static final int NEW = 0, BEAT_YOU = 1, YOU_FLED = 2, LOST = 3, SPARED = 4;
    static final class Rival {
        int id, look, first, last, level, wins, losses, mercy, tough = -1, soft = -1, mark = -1, memory, how = -1, hero = -1; long loot, seen; boolean gone, friend;
        String name() { return FIRST[first] + " " + title(); }
        String title() { return memory == NEW ? LAST[last] : wins > losses + 1 ? "the Unfolded" : mark >= 0 ? MARKED[mark] : memory == YOU_FLED ? "the Door-watcher" : memory == BEAT_YOU ? "King-tripper" : LAST[last]; }
    }
    static final String[] LOOK = {"captain0", "captain1", "captain2"}, FIRST = {"Grub", "Matilda", "Snagg", "Odo", "Brine", "Hexa", "Tuck", "Wilma", "Crag", "Pewter", "Nettle", "Bosk", "Rusk", "Ivy", "Dregs", "Agnes"},
        LAST = {"Papercut", "of the Low Road", "Half-Boot", "the Loud", "Turnip-thief", "Two-Hats", "the Punctual", "Muddlethwaite"}, MARKED = {"the Dented", "the Pincushion", "the Singed", "the Thawed", "the Chewed", "the Star-struck"},
        KIND = {"blades", "arrows", "fire", "ice", "creatures", "spells"};
    static final int[] LOOK_KIND = {Battle.SPEAR, Battle.BOW, Battle.HORSE};
    /** What each kind of defeat leaves on their head: the sprite drawn there. */
    static final String[] WEAR = {"w_bandage", "w_arrow", "w_soot", "w_icicle", "w_plaster", "w_stars"};

    final List<Rival> all = new ArrayList<>(); private int next = 1;

    int open() { int n = 0; for (Rival r : all) if (!r.gone) n++; return n; }
    Rival find(int id) { for (Rival r : all) if (r.id == id) return r; return null; }
    /** A captain steps out of the crowd. */
    Rival create(Random rnd, int land) { if (open() >= MAX) return null; if (all.size() > 30) for (Rival r : new ArrayList<>(all)) if (r.gone) { all.remove(r); break; } Rival r = new Rival(); r.id = next++; r.look = rnd.nextInt(3); boolean used; int tries = 0; do { r.first = rnd.nextInt(FIRST.length); used = false; for (Rival o : all) used |= o.first == r.first; } while (used && tries++ < 40); r.last = rnd.nextInt(LAST.length); r.level = Math.max(2, land); r.soft = rnd.nextInt(6); all.add(r); return r; }
    /** Somebody with a grudge who might turn up today, or null. */
    Rival stalker(Random rnd) { List<Rival> l = new ArrayList<>(); for (Rival r : all) if (!r.gone) l.add(r); return l.isEmpty() || rnd.nextInt(100) >= 35 ? null : l.get(rnd.nextInt(l.size())); }

    // ---- what one meeting does to one captain
    void beatYou(Rival r, Kingdom k, int hero) { r.memory = BEAT_YOU; r.wins++; r.level += 2; r.hero = hero; long g = Math.min(k.gold / 20, 60L * r.level); k.gold -= g; r.loot += g; }
    void youFled(Rival r) { r.memory = YOU_FLED; r.level++; }
    /** Beaten: they learn to stand what beat them, and wear the proof of it. */
    void lost(Rival r, int how, int hero) { r.memory = LOST; r.losses++; r.how = how; r.hero = hero; r.level++; r.tough = how; r.mark = how; if (r.soft == how) r.soft = (how + 2 + r.id % 3) % 6; }
    /** Let go. Three mercies and the grudge is over: they hang up the club and move to the village. */
    boolean spare(Rival r) { r.memory = SPARED; r.mercy++; if (r.mercy < PEACE) return false; r.gone = r.friend = true; return true; }
    /** Sent packing for good, and everything they took comes back. */
    long banish(Rival r, Kingdom k) { r.gone = true; long g = r.loot; r.loot = 0; k.gold += g; return g; }

    /** What they shout across the stage. */
    static String taunt(Rival r) {
        String h = r.hero >= 0 ? Heroes.NAME[r.hero] : "you"; switch (r.memory) {
            case BEAT_YOU: return pick(r, "Back so soon? I'm still spending your gold.", "Last time you fell over MY foot. On purpose, I might add.", "Tell " + h + " I kept the hat.");
            case YOU_FLED: return pick(r, "You ran! I've told everyone. EVERYONE.", "Shall I hold the door for you again?", "I was in the middle of a sentence, and you left.");
            case LOST: switch (r.how) { case FIRE: return pick(r, "My eyebrows took a month to grow back!", "I've brought a bucket this time."); case ICE: return pick(r, "I was a snowman for a week. They gave me a carrot!", "Three pairs of socks. Try me."); case ARROW: return pick(r, "I found another arrow this morning. Guess where.", "Tell your archers I'm keeping them all."); case BEAST: return pick(r, "It CHEWED me! Keep it on a lead!", "I smell of fish now, so it won't like me."); case MAGIC: return pick(r, "I still see stars when I sit down.", "Stop throwing the sky at people!"); default: return pick(r, "This dent is your doing!", h + "! I've been practising in a mirror."); }
            case SPARED: return r.mercy > 1 ? pick(r, "You again. I baked... no. FIGHT ME.", "I don't even know why I'm cross any more.") : pick(r, "You let me go. Why did you let me go?", "Don't think I'm grateful! I'm only a bit grateful.");
            default: return pick(r, "Your lunch, your purse and your hat, please.", "You won't remember me. You will after this."); }
    }
    private static String pick(Rival r, String... s) { return s[(r.wins + r.losses + r.id) % s.length]; }
    /** One line for the board: how things stand between you. */
    static String standing(Rival r) { if (r.friend) return "Made peace, and lives in the village"; if (r.gone) return "Sent packing"; if (r.mercy > 0) return "You let them go " + (r.mercy == 1 ? "once" : "twice") + ". It bothers them"; switch (r.memory) { case BEAT_YOU: return "Beat you" + (r.wins > 1 ? " " + r.wins + " times" : ""); case YOU_FLED: return "You ran away from them"; case LOST: return "Beaten by " + KIND[r.how] + (r.hero >= 0 ? " and " + Heroes.NAME[r.hero] : ""); default: return "Slipped away from a battle"; } }

    String save() { StringBuilder b = new StringBuilder(); for (Rival r : all) b.append(r.id).append(',').append(r.look).append(',').append(r.first).append(',').append(r.last).append(',').append(r.level).append(',').append(r.wins).append(',').append(r.losses).append(',').append(r.mercy).append(',').append(r.tough).append(',').append(r.soft).append(',').append(r.mark).append(',').append(r.memory).append(',').append(r.how).append(',').append(r.hero).append(',').append(r.loot).append(',').append(r.gone ? 1 : 0).append(',').append(r.friend ? 1 : 0).append(';'); return b.toString(); }
    void load(String s) { all.clear(); next = 1; for (String q : s.split(";")) { String[] f = q.split(","); if (f.length < 17) continue; int[] v = new int[17]; for (int i = 0; i < 17; i++) v[i] = i == 14 ? 0 : Integer.parseInt(f[i]); Rival r = new Rival(); r.id = v[0]; r.look = v[1]; r.first = v[2]; r.last = v[3]; r.level = v[4]; r.wins = v[5]; r.losses = v[6]; r.mercy = v[7]; r.tough = v[8]; r.soft = v[9]; r.mark = v[10]; r.memory = v[11]; r.how = v[12]; r.hero = v[13]; r.loot = Long.parseLong(f[14]); r.gone = v[15] == 1; r.friend = v[16] == 1; all.add(r); next = Math.max(next, r.id + 1); } }
}
