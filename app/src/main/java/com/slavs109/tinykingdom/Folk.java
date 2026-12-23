package com.slavs109.tinykingdom;

import java.util.ArrayList;
import java.util.List;
import java.util.Random;

/** The people of the village: born, schooled, in and out of love, at work, grown old, and remembering it all. */
final class Folk {
    /** A village year passes every ten minutes of play, and at most a few while you are away. */
    static final long YEAR = 600; static final int AWAY_YEARS = 3, FLOOR = 8, CAP = 30;
    static final int BABY = 0, CHILD = 1, YOUTH = 2, ADULT = 3, ELDER = 4;
    static final String[] STAGE = {"Baby", "Child", "Youth", "Grown-up", "Elder"}, JOB = {"Farmer", "Woodcutter", "Mason", "Miner", "Smith", "Baker", "Fisher", "Teacher", "Guard", "Minstrel"};
    static final String[] TRAIT = {"brave", "kind", "curious", "stubborn", "dreamy", "cheeky", "tidy", "hungry", "timid", "greedy", "merry", "loyal"};
    private static final String[] MEN = {"Alder", "Bertie", "Cob", "Dunstan", "Edmund", "Finch", "Gil", "Hamish", "Ivo", "Jasper", "Kit", "Linus", "Milo", "Ned", "Oswin", "Perry", "Rufus", "Silas", "Toby", "Wat"}, WOMEN = {"Ada", "Briar", "Clover", "Dora", "Elsie", "Fern", "Greta", "Hazel", "Isolde", "Juniper", "Kestrel", "Lottie", "Mabel", "Nell", "Olive", "Poppy", "Rosa", "Saffron", "Tilda", "Willow"},
        HOUSE = {"Foldwell", "Inkpen", "Thatcher", "Paperwright", "Millbrook", "Crumpet", "Hedgerow", "Tallow", "Quire", "Marsh"};
    private static final String[] OVER = {"a borrowed ladder", "a goat", "whose turnip was bigger", "a song sung at midnight", "a fence one step too far left", "the last bun", "a joke that went too far", "a chess game"};
    /** Things worth remembering. o is another person's id, or a number that goes with it. */
    static final int BORN = 0, SCHOOL = 1, CALLING = 2, FRIEND = 3, QUARREL = 4, MADE_UP = 5, LOVE = 6, WED = 7, PARENT = 8, LOST = 9, MASTER = 10, GIFT = 11, ADVICE = 12, CONTEST = 13, RESCUE = 14, MOVED = 15, HEARTBREAK = 16, WAR = 17, GRANDPARENT = 18, FORGAVE = 19, TAKES_AFTER = 20, DEED = 21, FLED = 22, MISCHIEF = 23, SAVED = 24;
    static final class Memory { int year, what, who; Memory(int year, int what, int who) { this.year = year; this.what = what; this.who = who; } }
    static final class Person {
        int id, name, house, look, trait, trait2, job = -1, born, died = -1, mum, dad, spouse, sweet, friend, foe, craft, like, gift = -9; boolean fem, schooled; final List<Memory> past = new ArrayList<>();
        int age(int year) { return (died < 0 ? year : died) - born; }
        int stage(int year) { int a = age(year); return a < 3 ? BABY : a < 13 ? CHILD : a < 18 ? YOUTH : a < 60 ? ADULT : ELDER; }
        String first() { return (fem ? WOMEN : MEN)[name]; } String full() { return first() + " " + HOUSE[house]; }
        /** The figure drawn for them: younger people are the same card, smaller; elders have gone white. */
        String kind(int year) { return (stage(year) == ELDER ? "old" : "folk") + (fem ? "f" : "m") + look; }
        float size(int year) { int a = age(year); return a < 3 ? .42f : a < 18 ? .50f + .5f * (a - 3) / 15f : stage(year) == ELDER ? .95f : 1; }
    }

    final List<Person> all = new ArrayList<>(); int year = 1; private double part; private int next = 1; private long seed = 7;
    /** What has happened lately, newest first, for the news page. */
    final List<String> news = new ArrayList<>(); int unread;

    Person find(int id) { if (id <= 0) return null; for (Person p : all) if (p.id == id) return p; return null; }
    List<Person> living() { List<Person> l = new ArrayList<>(); for (Person p : all) if (p.died < 0) l.add(p); return l; }
    int count(int stage) { int n = 0; for (Person p : all) if (p.died < 0 && p.stage(year) == stage) n++; return n; }
    static int room(Kingdom k) { return k.levels[Progress.HOUSE] == 0 ? 0 : Math.min(CAP, FLOOR + k.levels[Progress.HOUSE] * 2); }
    /** Masters of a trade lift what the kingdom makes of it: farm, wood, stone and iron, up to a tenth. */
    double craft(int job) { int n = 0; for (Person p : all) if (p.died < 0 && p.job == job && p.craft >= 12) n++; return Math.min(.10, n * .02); }

    /** An empty valley, waiting for its first villager. */
    void begin(long s) { all.clear(); news.clear(); year = 1; next = 1; part = 0; unread = 0; seed = new Random(s).nextInt(1 << 20); }
    /** Somebody with a bundle comes down the road and decides, all by themselves, to stay and what to do. */
    void arrive(Kingdom k) { if (living().size() >= Math.min(FLOOR, k.people())) return; Random r = new Random(seed + next * 131L + year); boolean first = living().isEmpty(); Person p = add(r, next % 2 == 0, year - 18 - r.nextInt(9), next % HOUSE.length); p.past.clear(); note(p, MOVED, 0); call(p, next % 3 == 0 ? r.nextInt(JOB.length) : next % 2); p.craft = 3; tell(first ? p.full() + " saw your chimney, and is staying" : p.full() + " has moved in"); }
    /** The first families. */
    void settle(Random r) { all.clear(); news.clear(); year = 1; next = 1; part = 0; seed = r.nextInt(1 << 20); for (int i = 0; i < 3; i++) { Person a = add(r, false, year - 27 - r.nextInt(6), i), b = add(r, true, year - 26 - r.nextInt(6), i); a.job = new int[] {0, 1, 4}[i]; b.job = new int[] {5, 0, 6}[i]; a.craft = 6; b.craft = 5; marry(a, b, false); if (i < 2) { Person c = add(r, r.nextBoolean(), year - 2 - r.nextInt(6), i); c.mum = b.id; c.dad = a.id; } } unread = 0; }
    private Person add(Random r, boolean fem, int born, int house) { Person p = new Person(); p.id = next++; p.fem = fem; p.born = born; p.house = house % HOUSE.length; int n = fem ? WOMEN.length : MEN.length; for (int t = 0; t < 40; t++) { p.name = r.nextInt(n); boolean used = false; for (Person o : all) used |= o.died < 0 && o.fem == fem && o.name == p.name; if (!used) break; } p.look = r.nextInt(4); p.trait = r.nextInt(TRAIT.length); do p.trait2 = r.nextInt(TRAIT.length); while (p.trait2 == p.trait); all.add(p); note(p, BORN, 0); p.past.get(0).year = born; return p; }
    private void note(Person p, int what, int who) { p.past.add(new Memory(year, what, who)); while (p.past.size() > 14) { int out = 1; for (int i = 1; i < p.past.size() - 1; i++) { int w = p.past.get(i).what; if (w == CONTEST || w == GIFT || w == QUARREL || w == MADE_UP || w == FRIEND || w == RESCUE || w == DEED || w == FLED || w == MISCHIEF) { out = i; break; } } p.past.remove(out); } }
    private void tell(String s) { news.add(0, "Year " + year + ": " + s); if (news.size() > 40) news.remove(news.size() - 1); unread++; }
    private void marry(Person a, Person b, boolean loud) { a.spouse = b.id; b.spouse = a.id; a.sweet = b.sweet = 0; note(a, WED, b.id); note(b, WED, a.id); b.house = a.house; if (loud) tell(a.first() + " and " + b.first() + " were married"); }

    /** Lets time pass. Returns how many years went by. */
    int tick(long seconds, Kingdom k) { if (all.isEmpty() && k.founded()) settle(new Random(k.territory * 31L + 5)); part += Math.min(seconds, AWAY_YEARS * YEAR) / (double) YEAR; int n = 0; while (part >= 1) { part--; year(k); n++; } return n; }
    float season() { return (float) part; }

    private void year(Kingdom k) {
        year++; Random r = new Random(seed * 7919 + year * 104729L); List<Person> now = living(); boolean school = k.territory >= Kingdom.SCHOOL_LAND;
        for (Person p : now) {
            if (p.died >= 0) continue; int a = p.age(year);
            if (a == 6 && school) { p.schooled = true; note(p, SCHOOL, 0); tell(p.first() + " started school"); }
            if (a == 15 && p.job < 0) call(p, p.schooled && r.nextInt(5) == 0 ? 7 : r.nextInt(3) == 0 && parent(p) != null && parent(p).job >= 0 ? parent(p).job : r.nextInt(JOB.length));
            if (p.job >= 0 && a < 72) { p.craft += p.schooled && r.nextInt(3) == 0 ? 2 : 1; if (p.craft == 12 || p.craft == 13 && !has(p, MASTER)) { note(p, MASTER, p.job); tell(p.first() + " is now a master " + JOB[p.job].toLowerCase(java.util.Locale.ROOT)); } }
            if (p.stage(year) != BABY && r.nextInt(100) < 16) meet(p, now, r);
            if (a >= 18 && a < 55 && p.spouse == 0) court(p, now, r);
            if (p.fem && a >= 19 && a <= 42 && p.spouse > 0 && find(p.spouse) != null && find(p.spouse).died < 0 && living().size() < room(k) && children(p).size() < 4 && r.nextInt(100) < 13) birth(p, r);
            if (a > 66 && r.nextInt(100) < (a - 66) * 3 + 2) pass(p);
        }
        // the road brings new people when the village grows thin
        if (living().size() < Math.min(FLOOR, k.people()) || living().size() < room(k) - 4 && r.nextInt(100) < 16) { Person p = add(r, r.nextBoolean(), year - 18 - r.nextInt(8), r.nextInt(HOUSE.length)); p.past.clear(); note(p, MOVED, 0); call(p, r.nextInt(JOB.length)); tell(p.full() + " moved in from down the road"); }
        prune();
    }
    private static boolean has(Person p, int what) { for (Memory m : p.past) if (m.what == what) return true; return false; }
    private Person parent(Person p) { Person q = find(p.id % 2 == 0 ? p.mum : p.dad); return q != null ? q : find(p.mum); }
    private void call(Person p, int job) { p.job = job; note(p, CALLING, job); if (p.age(year) < 18) tell(p.first() + " took up work as a " + JOB[job].toLowerCase(java.util.Locale.ROOT)); }
    List<Person> children(Person p) { List<Person> l = new ArrayList<>(); for (Person q : all) if (q.mum == p.id || q.dad == p.id) l.add(q); return l; }
    boolean kin(Person a, Person b) { if (a.mum > 0 && (a.mum == b.mum || a.mum == b.id) || a.dad > 0 && (a.dad == b.dad || a.dad == b.id) || b.mum == a.id || b.dad == a.id) return true; int[] ga = elders(a), gb = elders(b); for (int x : ga) for (int y : gb) if (x > 0 && x == y) return true; return false; }
    private int[] elders(Person p) { Person m = find(p.mum), d = find(p.dad); return new int[] {m == null ? 0 : m.mum, m == null ? 0 : m.dad, d == null ? 0 : d.mum, d == null ? 0 : d.dad}; }
    /** Two people cross paths, and one of the usual things happens. Old friends and old feuds shape what comes next. */
    private void meet(Person p, List<Person> now, Random r) {
        Person foe = find(p.foe), friend = find(p.friend); if (foe != null && foe.died < 0) { int q = r.nextInt(10); if (q < 3 || is(p, 1) && q < 6) { p.foe = 0; if (foe.foe == p.id) foe.foe = 0; note(p, MADE_UP, foe.id); note(foe, MADE_UP, p.id); tell(p.first() + " and " + foe.first() + " made up at last"); } else if (q < 6) { boolean won = p.craft + r.nextInt(8) > foe.craft + r.nextInt(8); Person w = won ? p : foe, l = won ? foe : p; note(w, CONTEST, l.id); tell(w.first() + " beat " + l.first() + " at the fair, and will not stop mentioning it"); } else if (q == 6) { p.foe = foe.foe = 0; p.friend = foe.id; foe.friend = p.id; note(p, RESCUE, foe.id); tell(foe.first() + " pulled " + p.first() + " out of the river. The feud is over"); } return; }
        Person o = now.get(r.nextInt(now.size())); if (o == p || o.died >= 0 || o.stage(year) == BABY || Math.abs(o.age(year) - p.age(year)) > 25) return; if (o.id == p.spouse || o.id == p.sweet) return;
        int sour = (is(p, 3) ? 20 : 0) + (is(p, 5) ? 15 : 0) + (is(p, 9) ? 12 : 0) - (is(p, 1) ? 20 : 0) - (is(p, 10) ? 12 : 0) - (is(p, 11) ? 12 : 0) + (kin(p, o) ? -15 : 0); if (r.nextInt(100) < 35 + sour) { p.foe = o.id; if (o.foe == 0) o.foe = p.id; int over = r.nextInt(OVER.length); note(p, QUARREL, o.id * 10 + over); note(o, QUARREL, p.id * 10 + over); if (p.friend == o.id) p.friend = 0; if (o.friend == p.id) o.friend = 0; tell(p.first() + " and " + o.first() + " fell out over " + OVER[over]); }
        else if (friend == null || friend.died >= 0) { p.friend = o.id; if (o.friend == 0) o.friend = p.id; note(p, FRIEND, o.id); note(o, FRIEND, p.id); }
    }
    private void court(Person p, List<Person> now, Random r) {
        Person s = find(p.sweet); if (s != null && s.died < 0 && s.sweet == p.id) { int q = r.nextInt(100); if (q < 55) marry(p.fem ? s : p, p.fem ? p : s, true); else if (q > 90) { p.sweet = s.sweet = 0; note(p, HEARTBREAK, s.id); note(s, HEARTBREAK, p.id); tell(p.first() + " and " + s.first() + " are no longer walking out"); } return; }
        if (r.nextInt(100) > 45) return; List<Person> l = new ArrayList<>(); for (Person o : now) if (o.fem != p.fem && o.died < 0 && o.spouse == 0 && o.sweet == 0 && o.age(year) >= 18 && Math.abs(o.age(year) - p.age(year)) < 12 && !kin(p, o) && o.id != p.foe) l.add(o); if (l.isEmpty()) return;
        Person o = l.get(r.nextInt(l.size())); for (Person f : l) if (f.id == p.friend) o = f; p.sweet = o.id; o.sweet = p.id; note(p, LOVE, o.id); note(o, LOVE, p.id); tell(p.first() + " and " + o.first() + " were seen holding hands");
    }
    private void birth(Person mum, Random r) { Person dad = find(mum.spouse), c = add(r, r.nextBoolean(), year, mum.house); c.mum = mum.id; c.dad = dad.id; inherit(c, mum, dad, r); note(mum, PARENT, c.id); note(dad, PARENT, c.id); for (int g : elders(c)) { Person q = find(g); if (q != null && q.died < 0) note(q, GRANDPARENT, c.id); } tell(mum.first() + " and " + dad.first() + " had a baby, " + c.first()); }
    /** A child takes one trait from each parent, and now and then surprises both of them. */
    private void inherit(Person c, Person mum, Person dad, Random r) {
        Person like = r.nextBoolean() ? mum : dad, other = like == mum ? dad : mum; c.look = like.fem == c.fem ? like.look : r.nextBoolean() ? mum.look : dad.look; c.trait = r.nextInt(100) < 88 ? r.nextInt(3) < 2 ? like.trait : like.trait2 : r.nextInt(TRAIT.length); c.trait2 = r.nextInt(100) < 80 ? r.nextInt(3) < 2 ? other.trait : other.trait2 : r.nextInt(TRAIT.length); while (c.trait2 == c.trait) c.trait2 = r.nextInt(TRAIT.length); if (c.trait == like.trait || c.trait == like.trait2) note(c, TAKES_AFTER, like.id);
    }
    boolean is(Person p, int trait) { return p.trait == trait || p.trait2 == trait; }
    static String nature(Person p) { return TRAIT[p.trait] + " and " + TRAIT[p.trait2]; }
    /** An unmarried grown-up who could marry a house's heir, or null. */
    Person match(boolean heirFem) { for (Person p : all) if (p.died < 0 && p.spouse == 0 && p.fem != heirFem && p.age(year) >= 18 && p.age(year) < 42) return p; return null; }
    /** A match with one of the great houses: the heir comes to live in the Vale, with rather a lot of luggage. */
    Person wedAway(Person p, String heir, String from) { Random r = new Random(seed + year * 77L + p.id); Person o = find(p.sweet); if (o != null) { o.sweet = 0; note(o, HEARTBREAK, p.id); } Person h = add(r, !p.fem, year - 20 - r.nextInt(8), r.nextInt(HOUSE.length)); String[] names = h.fem ? WOMEN : MEN; h.past.clear(); note(h, MOVED, 0); h.job = 9; h.craft = 5; marry(p, h, false); tell(p.first() + " married " + heir + " of " + from + ", who asks to be called " + names[h.name] + " here"); return h; }
    /** What a village event leaves behind in the people who were part of it. */
    void happened(int kind, boolean good, Person hero, Person second, Person rogue, Person runaway, int mood) {
        if (hero != null) note(hero, DEED, kind); if (hero != null && second != null && hero.foe != second.id && hero.friend == 0) { hero.friend = second.id; if (second.friend == 0) second.friend = hero.id; note(second, FRIEND, hero.id); } else if (hero != null && second != null && hero.foe == second.id) { hero.foe = 0; if (second.foe == hero.id) second.foe = 0; note(hero, MADE_UP, second.id); note(second, MADE_UP, hero.id); }
        if (rogue != null) { note(rogue, MISCHIEF, kind); if (hero != null && !good && hero.foe == 0 && hero.id != rogue.spouse) { hero.foe = rogue.id; if (rogue.foe == 0) rogue.foe = hero.id; } } if (runaway != null && mood == Happening.DANGER) { note(runaway, FLED, kind); }
        tell(Happening.name(kind).replace("!", "") + ". " + (hero != null && good ? hero.first() + " led the way" : rogue != null && !good ? rogue.first() + " says it was like that already" : good ? "It ended well" : "It ended badly"));
    }
    private void pass(Person p) { p.died = year; Person s = find(p.spouse); if (s != null && s.died < 0) { note(s, LOST, p.id); s.spouse = 0; } for (Person c : children(p)) if (c.died < 0) note(c, LOST, p.id); Person f = find(p.friend); if (f != null && f.died < 0 && f != s) note(f, LOST, p.id); for (Person o : all) { if (o.foe == p.id) { o.foe = 0; if (o.died < 0) note(o, FORGAVE, p.id); } if (o.sweet == p.id) o.sweet = 0; } tell(p.full() + " turned the last page, at " + p.age(year) + ". There is a new star over the Vale"); }
    /** Forgets the long gone once nobody living is their child, spouse or grandchild. */
    private void prune() { for (int i = all.size() - 1; i >= 0; i--) { Person p = all.get(i); if (p.died < 0 || year - p.died < 25) continue; boolean held = false; for (Person o : all) if (o.died < 0) { held |= o.mum == p.id || o.dad == p.id; for (Memory m : o.past) held |= (m.what != DEED && m.what != FLED && m.what != MISCHIEF && m.what != CALLING && m.what != MASTER && m.what != ADVICE && m.who == p.id) || m.what == QUARREL && m.who / 10 == p.id; } if (!held) all.remove(i); } }

    // ---- what you can do for them
    boolean canGift(Person p) { return p.died < 0 && year > p.gift; }
    static long giftFood(Kingdom k) { return 20L + 6L * k.territory; }
    boolean give(Person p, Kingdom k) { if (!canGift(p) || k.food < giftFood(k)) return false; k.food -= giftFood(k); p.gift = year; p.like = Math.min(5, p.like + 1); k.mood = Math.min(100, k.mood + 1); note(p, GIFT, 0); return true; }
    boolean canAdvise(Person p) { int a = p.age(year); return p.died < 0 && a >= 12 && a < 18 && !has(p, ADVICE); }
    /** You suggest a calling. Stubborn ones like it less, but they go. */
    boolean advise(Person p, int job) { if (!canAdvise(p)) return false; p.job = job; p.craft = Math.max(0, p.craft - 1); p.like += is(p, 3) ? -1 : 1; note(p, ADVICE, job); tell(p.first() + " will be a " + JOB[job].toLowerCase(java.util.Locale.ROOT) + ", on " + (is(p, 3) ? "your orders" : "your advice")); return true; }
    /** A brigand who has made peace starts over. */
    Person welcome(String name, boolean fem, Random r) { Person p = add(r, fem, year - 30 - r.nextInt(10), r.nextInt(HOUSE.length)); p.past.clear(); note(p, MOVED, -1); p.job = 8; p.craft = 8; p.like = 5; tell(name + " has given up banditry. The village knows them as " + p.full()); return p; }

    String memory(Memory m) {
        Person o = find(m.what == QUARREL ? m.who / 10 : m.who); String n = o == null ? "someone long gone" : o.first(); switch (m.what) { case BORN: return "Born in the Vale"; case SCHOOL: return "Started school"; case CALLING: return "Began work as a " + JOB[m.who].toLowerCase(java.util.Locale.ROOT); case FRIEND: return "Became friends with " + n; case QUARREL: return "Fell out with " + n + " over " + OVER[m.who % 10 % OVER.length]; case MADE_UP: return "Made up with " + n; case LOVE: return "Fell in love with " + n; case WED: return "Married " + n; case PARENT: return n + " was born"; case GRANDPARENT: return "Became a grandparent to " + n; case LOST: return "Said goodbye to " + n; case MASTER: return "Became a master " + JOB[m.who].toLowerCase(java.util.Locale.ROOT); case GIFT: return "Bram came by with a basket"; case ADVICE: return "Bram said: be a " + JOB[m.who].toLowerCase(java.util.Locale.ROOT); case CONTEST: return "Beat " + n + " at the fair"; case RESCUE: return n + " pulled them out of the river"; case MOVED: return m.who < 0 ? "Gave up banditry and settled here" : "Moved to the Vale"; case HEARTBREAK: return "Parted from " + n; case TAKES_AFTER: return "Takes after " + n; case DEED: return Happening.KIND[m.who][1].equals(Happening.DANGER) ? "Was a hero: " + Happening.name(m.who).replace("!", "").toLowerCase(java.util.Locale.ROOT) : "Was at the heart of it: " + Happening.name(m.who).toLowerCase(java.util.Locale.ROOT); case FLED: return "Ran away: " + Happening.name(m.who).replace("!", "").toLowerCase(java.util.Locale.ROOT); case MISCHIEF: return "Made it worse: " + Happening.name(m.who).replace("!", "").toLowerCase(java.util.Locale.ROOT); case FORGAVE: return "Forgave " + n + ", too late to say so"; default: return "Marched with the army"; }
    }
    /** Something they might say, drawn from their own life; null when nothing comes to mind. */
    String says(Person p, Random r) {
        if (p.stage(year) == BABY) return null; List<String> l = new ArrayList<>(); Person s = find(p.spouse), w = find(p.sweet), f = find(p.foe), d = find(p.friend); if (f != null && f.died < 0) { l.add("If I see " + f.first() + ", I'm crossing the road."); l.add(f.first() + "? We don't speak."); } if (w != null) l.add("Have you seen " + w.first() + "? No reason!"); if (s != null && s.died < 0) l.add(s.first() + " snores. I wouldn't change it."); if (d != null && d.died < 0) l.add("Me and " + d.first() + ", thick as thieves."); if (p.like >= 2) l.add("You're all right, Bram."); if (p.like < 0) l.add("Oh. It's you, Bram."); int kids = 0; for (Person c : children(p)) if (c.died < 0) { kids++; if (kids == 1) l.add("My " + c.first() + " is " + c.age(year) + " now. " + c.age(year) + "!"); }
        int st = p.stage(year); if (st == CHILD) { l.add(p.schooled ? "We learned the letter Q. It has a tail!" : "I'm going to be a dragon."); l.add("I'm " + p.age(year) + " and a half!"); } if (st == YOUTH) l.add("Nobody understands me. Except the goat."); if (st == ELDER) { l.add("I remember when this was all hill."); l.add("I'm " + p.age(year) + ". I've earned this bench."); } if (st == ADULT && p.job >= 0) l.add(p.craft >= 12 ? "Best " + JOB[p.job].toLowerCase(java.util.Locale.ROOT) + " in the Vale, me." : "Still learning the trade."); if (!p.past.isEmpty()) { Memory m = p.past.get(p.past.size() - 1); if (year - m.year < 2) { if (m.what == GIFT) l.add("Thank you for the basket!"); if (m.what == DEED) l.add("Did you see me? DID YOU?"); if (m.what == FLED) l.add("I wasn't running. I was leaving quickly."); if (m.what == MISCHIEF) l.add("It was like that when I got here."); if (m.what == LOST) l.add("I look up at the stars more, now."); if (m.what == HEARTBREAK) l.add("I'm fine. It's dust in my eye."); if (m.what == CONTEST) l.add("Did you hear I won? Sit down, I'll tell you."); } } return l.isEmpty() ? null : l.get(r.nextInt(l.size()));
    }

    String save() {
        StringBuilder b = new StringBuilder(); b.append(year).append(',').append((int) (part * 1000)).append(',').append(next).append(',').append(seed); for (Person p : all) { int[] v = {p.id, p.name, p.house, p.look, p.trait, p.job, p.born, p.died, p.mum, p.dad, p.spouse, p.sweet, p.friend, p.foe, p.craft, p.like, p.gift, p.fem ? 1 : 0, p.schooled ? 1 : 0, p.trait2}; b.append(';'); for (int i = 0; i < v.length; i++) b.append(i > 0 ? "," : "").append(v[i]); for (Memory m : p.past) b.append(',').append(m.year).append(':').append(m.what).append(':').append(m.who); }
        for (int i = 0; i < Math.min(12, news.size()); i++) b.append(";!").append(news.get(i).replace(';', '.')); return b.toString();
    }
    void load(String s) {
        all.clear(); news.clear(); unread = 0; if (s.isEmpty()) return; String[] q = s.split(";"), h = q[0].split(","); year = Integer.parseInt(h[0]); part = Integer.parseInt(h[1]) / 1000.0; next = Integer.parseInt(h[2]); seed = Long.parseLong(h[3]);
        for (int i = 1; i < q.length; i++) { if (q[i].startsWith("!")) { news.add(q[i].substring(1)); continue; } String[] f = q[i].split(","); int from = f.length > 19 && f[19].indexOf(':') < 0 ? 20 : 19; int[] v = new int[20]; for (int j = 0; j < from; j++) v[j] = Integer.parseInt(f[j]); Person p = new Person(); p.id = v[0]; p.name = v[1]; p.house = v[2]; p.look = v[3]; p.trait = v[4]; p.job = v[5]; p.born = v[6]; p.died = v[7]; p.mum = v[8]; p.dad = v[9]; p.spouse = v[10]; p.sweet = v[11]; p.friend = v[12]; p.foe = v[13]; p.craft = v[14]; p.like = v[15]; p.gift = v[16]; p.fem = v[17] == 1; p.schooled = v[18] == 1; p.trait2 = from == 20 ? v[19] : (p.trait + 1 + p.id % (TRAIT.length - 1)) % TRAIT.length; for (int j = from; j < f.length; j++) { String[] m = f[j].split(":"); p.past.add(new Memory(Integer.parseInt(m[0]), Integer.parseInt(m[1]), Integer.parseInt(m[2]))); } all.add(p); }
    }
}
