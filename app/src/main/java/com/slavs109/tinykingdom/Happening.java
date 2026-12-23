package com.slavs109.tinykingdom;

import java.util.ArrayList;
import java.util.List;
import java.util.Random;

/** Something happens in the village, and everybody does what somebody like them would do. How it ends depends on who turned up. */
final class Happening {
    static final int DANGER = 0, JOY = 1, WONDER = 2, SORROW = 3;
    static final int HELP = 0, FLEE = 1, WATCH = 2, JOIN = 3, IGNORE = 4, MEDDLE = 5;
    static final String[] DOES = {"helped", "ran for it", "came to look", "joined in", "did not notice", "made it worse"};
    /** name, mood, site (a building, or any), season (-1 any), lands, helpers needed, good end, bad end */
    static final Object[][] KIND = {
        {"Fire!", DANGER, "farm", 1, 1, 3, "The barn is singed, but standing", "The barn burned down to the hinges"},
        {"A wolf in the fold", DANGER, "farm", 3, 2, 3, "The wolf has gone home hungry", "The wolf has gone home full"},
        {"Flood at the bridge", DANGER, "bridge", 0, 2, 4, "Sandbags held, and so did the bridge", "The river took the woodpile"},
        {"The roof has blown off", DANGER, "house", 2, 1, 3, "The roof is back on, more or less straight", "Somebody will be sleeping under a table"},
        {"A child is missing", DANGER, "windmill", -1, 4, 3, "Found, asleep in a wheelbarrow", "Found at last, cold and cross, by the dog"},
        {"A thief at the market", DANGER, "market", -1, 2, 3, "Caught, with both hands in the jam", "Gone, and so is the cash box"},
        {"Midsummer dance", JOY, "monument", 1, 1, 2, "They danced until the fiddle gave up", "Everybody was too shy to go first"},
        {"Harvest supper", JOY, "monument", 2, 1, 2, "The table broke, and nobody minded", "The soup was thin, and so was the company"},
        {"Snowball fight", JOY, "monument", 3, 1, 2, "Victory was claimed by all four sides", "It ended in tears, and a wet hat"},
        {"May games", JOY, "monument", 0, 1, 2, "The ribbons are in a glorious knot", "It rained on the ribbons"},
        {"A travelling circus", JOY, "market", -1, 3, 2, "The bear juggled. The mayor juggled. The bear was better", "The tent fell down on the good bit"},
        {"A comet", WONDER, "chapel", -1, 1, 2, "Everybody made a wish", "Half the village hid under the bed"},
        {"Something in the well", WONDER, "well", -1, 1, 2, "It was an echo with a very good memory", "It is still down there"},
        {"The talking pig", WONDER, "farm", -1, 2, 2, "The pig has asked for a lawyer", "The pig will not say it again"},
        {"An old map in a wall", WONDER, "tavern", -1, 3, 3, "There was a box, right where it said", "They dug up the wrong garden"},
        {"The sneezes", SORROW, "apothecary", 3, 2, 3, "Soup was carried to every door", "Nobody has slept, or stopped sneezing"},
        {"A failed crop", SORROW, "farm", 1, 2, 3, "Neighbours shared what they had", "There was shouting at the granary door"}};
    static final float LENGTH = 34;

    final int kind; final String site; final Random r; float t; boolean over, good, aided; int help, harm; final List<Integer> who = new ArrayList<>(), does = new ArrayList<>(); final List<String> says = new ArrayList<>();
    static String name(int k) { return (String) KIND[k][0]; } static int mood(int k) { return (Integer) KIND[k][1]; } static int need(int k) { return (Integer) KIND[k][5]; }
    String title() { return name(kind); }

    Happening(int kind, Kingdom k, long seed) { this.kind = kind; site = (String) KIND[kind][2]; r = new Random(seed); for (Folk.Person p : k.folk.living()) { int st = p.stage(k.folk.year); if (st == Folk.BABY) continue; int a = react(p, mood(kind), st, r); who.add(p.id); does.add(a); says.add(line(p, a, mood(kind), r)); } count(); }
    /** Something that could happen now, or null when the village is having a quiet day. */
    static Happening pick(Kingdom k, long seed) { if (k.folk.living().size() < 4) return null; Random q = new Random(seed); int season = Seasons.at(k); List<Integer> l = new ArrayList<>(); for (int i = 0; i < KIND.length; i++) if (((Integer) KIND[i][3] < 0 || (Integer) KIND[i][3] == season) && k.territory >= (Integer) KIND[i][4] && stands((String) KIND[i][2], k)) { l.add(i); if ((Integer) KIND[i][3] == season) l.add(i); } return l.isEmpty() ? null : new Happening(l.get(q.nextInt(l.size())), k, seed); }

    /** Nothing can happen to a barn nobody has built. */
    private static boolean stands(String site, Kingdom k) { for (int i = 0; i < 6; i++) if (Progress.KEY[i].equals(site)) return k.levels[i] > 0; return true; }

    /** What somebody does comes from their two traits, their age and their mood, and only then from chance. */
    static int react(Folk.Person p, int mood, int stage, Random r) {
        int[] w = new int[6]; w[IGNORE] = 8; if (mood == DANGER) { w[HELP] = 22; w[FLEE] = 18; w[WATCH] = 18; } else if (mood == JOY) { w[JOIN] = 45; w[WATCH] = 16; } else if (mood == WONDER) { w[WATCH] = 32; w[JOIN] = 10; w[FLEE] = 8; w[HELP] = 8; } else { w[HELP] = 28; w[WATCH] = 10; w[FLEE] = 8; }
        for (int i = 0; i < 2; i++) switch (i == 0 ? p.trait : p.trait2) {
            case 0: w[HELP] += 45; w[FLEE] = 0; break; case 1: w[HELP] += 38; w[JOIN] += 8; break; case 2: w[WATCH] += 40; w[HELP] += mood == WONDER ? 25 : 0; w[IGNORE] = 0; break; case 3: w[HELP] += 14; w[IGNORE] += 22; break;
            case 4: w[IGNORE] += 45; break; case 5: w[MEDDLE] += 30; w[JOIN] += 25; break; case 6: w[HELP] += 20; w[MEDDLE] = 0; break; case 7: w[JOIN] += mood == JOY ? 40 : 0; w[MEDDLE] += mood == JOY ? 0 : 8; break;
            case 8: w[FLEE] += mood == JOY ? 10 : 48; w[WATCH] += 8; break; case 9: w[MEDDLE] += mood == JOY ? 8 : 34; break; case 10: w[JOIN] += 45; w[HELP] += 8; break; default: w[HELP] += 30; w[IGNORE] = 0; }
        if (stage == Folk.CHILD) { w[HELP] /= 3; w[WATCH] += 25; w[JOIN] += 20; } if (stage == Folk.ELDER) { w[HELP] /= 2; w[JOIN] /= 2; w[WATCH] += 12; } if (p.like > 2) w[HELP] += 12; if (p.like < 0) w[HELP] /= 2;
        int sum = 0; for (int v : w) sum += v; int q = r.nextInt(Math.max(1, sum)); for (int i = 0; i < 6; i++) if ((q -= w[i]) < 0) return i; return WATCH;
    }
    private static final String[][] SAYS = {
        {"Out of the way! I've got this!", "Let me help, dear.", "How does it work? I'll find out!", "I'll do it MY way.", "Oh! Was I meant to help?", "Dibs on the big bucket!", "Form a line. A STRAIGHT line.", "Will there be sandwiches?", "I d-don't want to, but I'm coming.", "What does it pay? Fine. FINE.", "All together now, and sing!", "The Vale looks after its own."},
        {"Tactical retreat!", "I'll fetch... somebody!", "I can observe from over here!", "I was leaving anyway.", "Is it Tuesday?", "Last one out's a turnip!", "My good shoes!", "Save the cheese!", "NOPE. Nope nope nope.", "Not my insurance!", "Running! With style!", "I'll guard the... back!"},
        {"I'm ready if you need me.", "Oh, the poor things.", "Fascinating. FASCINATING.", "I've seen better.", "It's rather pretty, really.", "Ten turnips it falls over.", "That's going to leave a mark.", "Anyone selling pies?", "I'll watch from behind you.", "I could sell tickets.", "Somebody should write a song!", "Our Vale. Always something."},
        {"Bet I can jump higher!", "Come on, nobody left out!", "What happens if I press this?", "I don't dance. One dance.", "It's like a dream...", "Watch THIS!", "One, two, three, and turn.", "Seconds? Thirds!", "Is it safe? Then... yes!", "Who's paying? Then yes!", "This is the BEST day!", "To the Vale! And to Bram!"},
        {"Hm? I was sharpening.", "Sorry, I was feeding the cat.", "Shh. Reading.", "Not interested.", "...do clouds have elbows?", "Too busy being funny.", "I'm folding.", "Lunch.", "La la la, can't hear it.", "Time is money.", "La-la, lovely day!", "I trust them to manage."},
        {"Stand back! ...oops.", "I only wanted to help!", "I wondered what that did.", "I told them it'd break.", "Did I leave the gate open?", "Hee hee hee!", "Well, it WAS tidy.", "I ate the evidence.", "I panicked!", "Finders keepers.", "I got carried away!", "I meant well!"}};
    private static String line(Folk.Person p, int a, int mood, Random r) { return SAYS[a][r.nextInt(5) < 3 ? p.trait : p.trait2]; }
    private void count() { help = harm = 0; for (int i = 0; i < who.size(); i++) { int a = does.get(i); if (a == HELP || a == JOIN) help++; if (a == MEDDLE) harm++; } }
    int does(int id) { int i = who.indexOf(id); return i < 0 ? -1 : does.get(i); } String says(int id) { int i = who.indexOf(id); return i < 0 ? "" : says.get(i); }
    int needed(Kingdom k) { return need(kind) + k.folk.living().size() / 9; }
    static long aidCost(Kingdom k) { return 15L + 12L * k.territory; }
    /** Bram rolls up his sleeves: worth three pairs of hands. */
    boolean aid(Kingdom k) { if (aided || over || k.gold < aidCost(k)) return false; k.gold -= aidCost(k); aided = true; return true; }
    void update(float dt, Kingdom k) { if (over) return; t += dt; if (t >= LENGTH) end(k); }
    private long won; long prize() { return won; }
    /** Settles it: goods, moods, memories, and what neighbours now think of each other. */
    void end(Kingdom k) {
        if (over) return; over = true; int score = help - harm + (aided ? 3 : 0); good = score >= needed(k); Folk F = k.folk; int m = mood(kind); if (good) { won = (12L + 10L * k.territory) * (m == WONDER ? 3 : m == JOY ? 1 : 2); k.gold += won; k.mood = Math.min(100, k.mood + (m == JOY ? 8 : 5)); } else { won = m == DANGER ? -Math.min(k.wood / 10, 25L * k.territory) : m == SORROW ? -Math.min(k.food / 10, 25L * k.territory) : 0; if (m == DANGER) k.wood += won; if (m == SORROW) k.food += won; k.mood = Math.max(0, k.mood - 5); }
        Folk.Person hero = null, second = null, rogue = null, runaway = null; for (int i = 0; i < who.size(); i++) { Folk.Person p = F.find(who.get(i)); if (p == null || p.died >= 0) continue; int a = does.get(i); if (a == HELP || a == JOIN && m == JOY) { if (hero == null || r.nextInt(3) == 0) { second = hero; hero = p; } else if (second == null) second = p; } if (a == MEDDLE) rogue = p; if (a == FLEE) runaway = p; if (aided) p.like = Math.min(5, p.like + (r.nextInt(3) == 0 ? 1 : 0)); }
        F.happened(kind, good, hero, second, rogue, runaway, m); 
    }
    String ending() { return (String) KIND[kind][good ? 6 : 7]; }
}
