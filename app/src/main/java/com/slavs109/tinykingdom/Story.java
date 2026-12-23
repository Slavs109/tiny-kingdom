package com.slavs109.tinykingdom;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.TreeSet;

/** The storylines: chapters, character episodes and visitors, what has been told, and what it changed. */
final class Story {
    static final class Line { char op; String who = "", text = ""; float x; String flag; boolean not; int pick; }
    static final class Tale { String id, group, title, bg; String[] needs; final List<Line> lines = new ArrayList<>(); String end = ""; boolean main() { return group.equals("main"); } boolean guest() { return group.equals("guest"); } }
    static final String[] PAGE = {"The Page of Courage", "The Page of Harvest", "The Page of Roads", "The Page of Steel", "The Page of Hearths", "The Blank Page"};
    static final String[] PAGE_GIVES = {"Battles start with one more star", "+10% food", "Bandits find caravans less often", "+8% attack", "+5 happiness", "+15% of the fallen recover"};
    /** Minutes of play between visitors. */
    private static final long GUEST_GAP = 300_000;

    final List<Tale> tales = new ArrayList<>(); final Map<String, String> names = new LinkedHashMap<>(); final TreeSet<String> allFlags = new TreeSet<>();
    /** How each told tale ended: 1 for no choice, 2 for the first choice, 3 for the second. */
    final Map<String, Integer> told = new LinkedHashMap<>(); final TreeSet<String> flags = new TreeSet<>();
    int pages; String guest; long guestAt;

    Story(String text) {
        Tale t = null; for (String raw : text.split("\n")) {
            String s = raw.trim(); if (s.isEmpty() || s.startsWith("#")) continue;
            if (s.startsWith("~ ")) { String[] f = s.substring(2).split(" ", 2); names.put(f[0], f[1]); continue; }
            if (s.startsWith("== ")) { String[] f = s.substring(3).split("\\|"); t = new Tale(); t.id = f[0].trim(); t.group = f[1].trim(); t.title = f[2].trim(); t.bg = f[3].trim(); t.needs = f[4].trim().split(", *"); tales.add(t); continue; }
            if (t == null) throw new IllegalStateException("Line outside a tale: " + s);
            if (s.startsWith("$ ")) { t.end = s.substring(2); marks(t.end); continue; }
            Line l = new Line(); if (s.matches("[12]> .*")) { l.pick = s.charAt(0) - '0'; s = s.substring(3).trim(); } if (s.startsWith("[")) { int e = s.indexOf(']'); l.flag = s.substring(1, e); l.not = l.flag.startsWith("!"); if (l.not) l.flag = l.flag.substring(1); s = s.substring(e + 1).trim(); }
            char c = s.charAt(0); String r = s.substring(1).trim(); l.op = c;
            switch (c) {
                case ':': l.text = r; break;
                case '+': case '%': { String[] f = r.split(" "); l.who = f[0]; l.x = f.length > 1 ? Float.parseFloat(f[1]) : 50; break; }
                case '-': case '!': l.who = r; break;
                case '*': { String[] f = r.split(" "); l.who = f[0]; l.text = f[1]; break; }
                case '?': { String[] f = r.split(" = "); l.text = f[0].trim(); l.who = f[1].trim(); marks(l.who); break; }
                default: { int e = s.indexOf(": "); if (e < 0) throw new IllegalStateException(t.id + ": " + s); l.op = 's'; l.who = s.substring(0, e); l.text = s.substring(e + 2); }
            }
            t.lines.add(l);
        }
    }
    private void marks(String effects) { for (String e : effects.split(" ")) if (e.startsWith("flag:")) allFlags.add(e.substring(5)); }
    String name(String look) { String n = names.get(look); return n != null ? n : Character.toUpperCase(look.charAt(0)) + look.substring(1); }
    Tale find(String id) { for (Tale t : tales) if (t.id.equals(id)) return t; return null; }
    boolean seen(String id) { return told.containsKey(id); }
    int count(boolean guests) { int n = 0; for (Tale t : tales) if (t.guest() == guests && seen(t.id)) n++; return n; }

    // ---- what may be told now
    boolean ready(Tale t, Kingdom k, Progress p) {
        for (String n : t.needs) { String[] f = n.split(" "); if (f[0].equals("seen") ? !seen(f[1]) : p.value(f[0], k) < Integer.parseInt(f[1])) return false; }
        if (t.main()) for (Tale o : tales) { if (o == t) break; if (o.main() && !seen(o.id)) return false; } return true;
    }
    /** The first untold tale of a group that can be told, or null. Chapters always come in order. */
    Tale next(String group, Kingdom k, Progress p) { for (Tale t : tales) if (t.group.equals(group) && !seen(t.id) && ready(t, k, p)) return t; return null; }
    Tale chapter(Kingdom k, Progress p) { return next("main", k, p); }
    /** Words for a tale that is not ready yet. */
    static String hint(Tale t, Kingdom k, Progress p) {
        for (String n : t.needs) { String[] f = n.split(" "); if (f[0].equals("seen")) continue; int v = Integer.parseInt(f[1]); if (p.value(f[0], k) >= v) continue; switch (f[0]) { case "land": return "At " + v + " lands"; case "trips": return "After " + v + (v == 1 ? " caravan" : " caravans"); case "horse": return "With " + v + (v == 1 ? " knight" : " knights"); default: return Kingdom.NAMES[f[0].charAt(1) - '0'] + " level " + v; } }
        return "Hear the tale before it";
    }
    /** Sends a visitor to the gate now and then. Returns true when somebody has just arrived. */
    boolean visit(long now, Kingdom k, Progress p) {
        if (guest != null) return false; if (guestAt == 0 || guestAt > now + 2 * GUEST_GAP) { guestAt = now + GUEST_GAP / 2; return false; } if (now < guestAt) return false;
        List<Tale> fresh = new ArrayList<>(), any = new ArrayList<>(); for (Tale t : tales) if (t.guest() && ready(t, k, p)) { any.add(t); if (!seen(t.id)) fresh.add(t); }
        List<Tale> from = fresh.isEmpty() ? any : fresh; if (from.isEmpty()) return false; guest = from.get(new Random(now / 1000).nextInt(from.size())).id; return true;
    }

    // ---- what a tale changes
    private static int good(String s) { switch (s) { case "gold": return 0; case "wood": return 1; case "stone": return 2; case "food": return 3; case "iron": return 4; default: return -1; } }
    private static long amount(String e, Kingdom k) { int i = Math.max(e.indexOf('+'), e.indexOf('-')); boolean x = e.endsWith("x"); long n = Long.parseLong(e.substring(i + 1, e.length() - (x ? 1 : 0))) * (x ? k.territory : 1); return e.charAt(i) == '-' ? -n : n; }
    /** Goods gained and lost, in the order gold, wood, stone, food, iron. */
    static long[] goods(String effects, Kingdom k) { long[] v = new long[5]; for (String e : effects.split(" ")) { int i = Math.max(e.indexOf('+'), e.indexOf('-')); if (e.startsWith("flag:") || i < 0) continue; int g = good(e.substring(0, i)); if (g >= 0) v[g] += amount(e, k); } return v; }
    static boolean affordable(String effects, Kingdom k) { long[] v = goods(effects, k); for (int i = 0; i < 5; i++) if (k.get(i) + v[i] < 0) return false; return true; }
    void apply(String effects, Kingdom k) {
        for (String e : effects.split(" ")) {
            if (e.startsWith("flag:")) { flags.add(e.substring(5)); continue; } int i = Math.max(e.indexOf('+'), e.indexOf('-')); if (i < 0) continue; String w = e.substring(0, i); long n = amount(e, k); int g = good(w);
            if (g >= 0) k.add(g, Math.max(-k.get(g), n)); else switch (w) { case "mood": k.mood = Math.max(0, Math.min(100, k.mood + n)); break; case "page": pages |= 1 << (n - 1); k.pages = pages; break; case "soldiers": k.muster(0, (int) n); break; case "archers": k.muster(1, (int) n); break; default: throw new IllegalStateException(e); }
        }
    }
    /** Records a tale the first time it is told, or a visitor each time, and pays out once. pick is 0 without a choice, else 1 or 2. */
    boolean finish(Tale t, int pick, Kingdom k, long now) {
        boolean first = !seen(t.id), visitor = t.id.equals(guest); if (!first && !visitor) return false; if (visitor) { guest = null; guestAt = now + GUEST_GAP; }
        int n = 0; for (Line l : t.lines) if (l.op == '?' && ++n == pick) apply(l.who, k); apply(t.end, k); told.put(t.id, pick + 1); return true;
    }
    boolean shows(Line l, int pick) { return (l.pick == 0 || l.pick == pick) && (l.flag == null || flags.contains(l.flag) != l.not); }
}
