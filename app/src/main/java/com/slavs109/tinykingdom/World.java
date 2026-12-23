package com.slavs109.tinykingdom;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;

/** The living valley: scenery, townsfolk, weather, light and battles, in map pixels. */
final class World {
    static final int SIZE = 3200, TILE = 800;
    private static final float TAU = (float) (Math.PI * 2);

    /** Anything that stands on the ground and is drawn back to front. */
    static class Thing { Sprite s; float x, y, scale = 1, sway, phase, shake; boolean flip; int building = -1; }
    static final class Walker extends Thing {
        String kind; boolean work, going; float speed = 46, step, face = 1, gait, beat, wait, tx, ty; float[] path; int at, node = -1, from = -1, role; float bridge, hello, size = 1; Folk.Person who; float[] spots;
    }
    private static final int WANDER = 0, WORK = 1, PATROL = 2, FIXED = 3, ROAMER = 4, RESIDENT_AT = 5;
    /** Named people: look, the building they keep (or none, if they roam), and the lands, tale or choice that brings them. */
    private static final Object[][] RESIDENT = {{"baker", "bakery", 2, 78, 44}, {"bard", "tavern", 3, -76, 44}, {"fisher", "fishery", 6, 70, 8}, {"granny", "apothecary", 11, 40, 40}, {"quill", "library", 12, -52, 38}, {"pip", "", ""}, {"lark", "", "house1"}, {"wren", "", "m3"}, {"vesper", "", "m12"}, {"blot", "", "blotkind"}, {"witch", "", "m17"}};
    private static final class Edge { int a, b; float[] p; boolean bridge; }

    final Map<String, Sprite> sprites = new HashMap<>();
    final Map<String, float[]> site = new HashMap<>();
    private final List<String> nodes = new ArrayList<>();
    private final List<float[]> nodeAt = new ArrayList<>();
    private final List<Edge> edges = new ArrayList<>();
    private final List<float[]> crops = new ArrayList<>(), fog = new ArrayList<>(), walls = new ArrayList<>();
    private final List<Thing> fixed = new ArrayList<>();
    final List<Walker> folk = new ArrayList<>();
    private Thing[] order = new Thing[64]; private int count;
    private float[] river = new float[0]; private float fallX, fallTop, fallEnd;
    private final Random rnd = new Random(7);
    final Platform os;

    // camera
    float cx = 1640, cy = 1560, zoom = .8f, minZoom = .4f, vx, vy, fx = -1, fy, fz;
    float vw = 1080, vh = 2200;
    // light and weather
    float time, day = .30f, night, rain, rainTarget, nextRain = 70, flash;
    int quality = 2; float density = 1;
    int selected = -1;
    final float[] building = new float[6], pop = new float[6];
    private final int[] tierShown = {-1, -1, -1, -1, -1, -1};
    Kingdom k; Progress p; float sfx = 1; boolean calm;
    /** Seconds since the kingdom was opened; everything pops up from the page at first. */
    float intro = 99;

    // particles: a fixed pool, never allocated while playing
    private static final int MAXP = 260;
    private final float[] qx = new float[MAXP], qy = new float[MAXP], qvx = new float[MAXP], qvy = new float[MAXP], qg = new float[MAXP], ql = new float[MAXP], qm = new float[MAXP], qs = new float[MAXP];
    private final int[] qc = new int[MAXP], qk = new int[MAXP]; private int qn;

    final Puppet dolls = new Puppet(this);
    /** Animals potter about near home; ducks keep to the water. */
    static final class Beast extends Thing { String kind; float hx, hy, r, tx, ty, wait, step, gait, face = 1, seed; }
    final List<Beast> beasts = new ArrayList<>();
    Story story; private final List<String[]> barks = new ArrayList<>(); Walker barker; String bark = ""; float barkT = -3;
    World(Platform os) {
        this.os = os;
        for (String line : os.asset("sprites.txt").split("\n")) {
            String[] f = line.trim().split(" "); if (f.length < 9) continue;
            int n = f.length - 9; char[] kind = new char[n]; float[] ax = new float[n], ay = new float[n];
            for (int i = 0; i < n; i++) { String[] a = f[9 + i].split(":"); kind[i] = a[0].charAt(0); ax[i] = Float.parseFloat(a[1]); ay[i] = Float.parseFloat(a[2]); }
            sprites.put(f[0], new Sprite(f[0], f[1], Integer.parseInt(f[2]), Integer.parseInt(f[3]), Integer.parseInt(f[4]), Integer.parseInt(f[5]), Float.parseFloat(f[6]), Float.parseFloat(f[7]), Float.parseFloat(f[8]), kind, ax, ay));
        }
        for (String line : os.asset("layout.txt").split("\n")) {
            String[] f = line.trim().split(" ");
            switch (f[0]) {
                case "site": site.put(f[1], nums(f, 2)); break;
                case "node": nodes.add(f[1]); nodeAt.add(nums(f, 2)); break;
                case "edge": Edge e = new Edge(); e.a = nodes.indexOf(f[1]); e.b = nodes.indexOf(f[2]); e.p = nums(f, 3); e.bridge = f[1].startsWith("br_") && f[2].startsWith("br_"); edges.add(e); break;
                case "river": river = nums(f, 1); break;
                case "fall": fallX = Float.parseFloat(f[1]); fallTop = Float.parseFloat(f[2]); fallEnd = Float.parseFloat(f[3]); break;
                case "yard": Thing y = new Thing(); y.s = s(f[1]); y.x = Float.parseFloat(f[2]); y.y = Float.parseFloat(f[3]); y.sway = f[1].equals("reeds") || f[1].startsWith("flow") ? .07f : 0; y.phase = y.x * .01f; fixed.add(y); break;
                case "beast": Beast b = new Beast(); b.kind = f[1]; b.x = b.hx = b.tx = Float.parseFloat(f[2]); b.y = b.hy = b.ty = Float.parseFloat(f[3]); b.r = Float.parseFloat(f[4]); b.seed = beasts.size() * 1.7f; b.wait = b.seed % 5; beasts.add(b); break;
                case "crop": crops.add(nums(f, 1)); break;
                case "fog": fog.add(nums(f, 1)); break;
                case "wall": walls.add(nums(f, 1)); break;
                case "tree": Thing t = new Thing(); t.s = s(f[1]); float[] v = nums(f, 2); t.x = v[0]; t.y = v[1]; t.scale = v[2]; t.phase = v[0] * .01f + v[1] * .007f; t.sway = f[1].startsWith("rock") || f[1].startsWith("stump") || f[1].startsWith("lamp") ? 0 : f[1].startsWith("pine") ? .012f : f[1].startsWith("grass") || f[1].startsWith("flow") ? .09f : .02f; fixed.add(t); break;
                default:
            }
        }
        int pets = 0; for (Beast b : beasts) if (b.kind.equals("dog") || b.kind.equals("cat")) settle(b, new String[] {"pl_s", "house", "th_e"}[pets++ % 3]);
    }
    { for (String n : new String[] {"dog", "cat", "cat"}) { Beast b = new Beast(); b.kind = n; b.r = n.equals("dog") ? 230 : 120; b.seed = beasts.size(); beasts.add(b); } }
    private void settle(Beast b, String at) { float[] c = site.containsKey(at) ? site.get(at) : nodeAt.get(nodes.indexOf(at)); b.x = b.hx = b.tx = c[0]; b.y = b.hy = b.ty = c[1] + 70; }
    private static float[] nums(String[] f, int from) { float[] v = new float[f.length - from]; for (int i = from; i < f.length; i++) v[i - from] = Float.parseFloat(f[i]); return v; }
    Sprite s(String name) { return sprites.get(name); }
    private float rand(float a, float b) { return a + rnd.nextFloat() * (b - a); }
    static float clamp(float v, float a, float b) { return Math.max(a, Math.min(b, v)); }
    static float smooth(float v) { v = clamp(v, 0, 1); return v * v * (3 - 2 * v); }

    /** Image pages the current kingdom needs before it can be shown. */
    List<String> pages() {
        List<String> out = new ArrayList<>();
        for (int r = 0; r < SIZE / TILE; r++) for (int c = 0; c < SIZE / TILE; c++) out.add("t" + r + c);
        for (int i = 0; i < 6; i++) out.add(s(Progress.KEY[i] + Progress.tier(k.levels[i])).page);
        for (Object[] l : Progress.LANDMARK) if (k.territory >= (Integer) l[2]) add(out, s((String) l[0]).page);
        for (int i = 0; i < Progress.DECOR.length; i++) if ((p.decor >> i & 1) == 1) add(out, s(Progress.DECOR[i]).page);
        add(out, "props"); add(out, "yard"); add(out, "cast"); add(out, "people"); add(out, "myth"); add(out, s("bridge").page); add(out, s("scaffold").page); if (k.territory >= Progress.WALL_WOOD) add(out, s(k.territory >= Progress.WALL_STONE ? "wall" : "palisade").page);
        return out;
    }
    private static void add(List<String> l, String v) { if (!l.contains(v)) l.add(v); }

    // ------------------------------------------------------------------ population
    /** Fills the valley to match the kingdom; called when anything about it changes. */
    void populate() {
        int low = quality == 0 ? 2 : 1, h = k.levels[4]; String spear = "spear" + Progress.soldierTier(k.territory);
        String[] kind = {"villager", "woman", "farmer", "lumberjack", "miner", spear, "trader", "smith", "king", "builder", "archer", "knight"};
        int[] want = {0, 0, Math.min(6, 1 + k.jobs[0] / 2), Math.min(5, 1 + k.jobs[1] / 2), Math.min(6, 2 + (k.jobs[2] + k.jobs[3]) / 4), Math.min(6, k.soldiers) / low, k.territory >= Trade.OPEN_LAND ? 1 : 0, k.forgeOpen() ? 1 : 0, 1, 1, Math.min(3, k.archers), Math.min(3, k.knights)};
        for (int i = 0; i < 12; i++) {
            int have = 0;
            for (int j = folk.size() - 1; j >= 0; j--) { Walker w = folk.get(j); if (w.kind.equals(kind[i])) { if (++have > want[i]) folk.remove(j); } else if (i == 5 && w.kind.startsWith("spear")) folk.remove(j); }
            while (have++ < want[i]) folk.add(spawn(kind[i], i, have));
        }
        villagers();
        for (Object[] r : RESIDENT) {
            String n = (String) r[0]; boolean here = r[2] instanceof Integer ? k.territory >= (Integer) r[2] : story != null && (((String) r[2]).isEmpty() || story.flags.contains(r[2]) || story.seen((String) r[2])); Walker w = null; for (Walker q : folk) if (q.kind.equals(n) && q.role > PATROL) w = q;
            if (!here) { if (w != null) folk.remove(w); continue; } if (w != null) continue; w = new Walker(); w.kind = n; w.step = rnd.nextFloat() * 6; w.beat = w.step; w.speed = n.equals("lark") || n.equals("pip") ? 62 : 42;
            if (r[1].equals("")) { w.role = ROAMER; w.node = nodes.indexOf(new String[] {"pl_s", "cr", "th_w", "pl_e", "cg", "th_e"}[n.length() % 6]); w.x = nodeAt.get(w.node)[0]; w.y = nodeAt.get(w.node)[1]; w.wait = 1; } else { float[] c = site.get(r[1]); w.role = RESIDENT_AT; w.x = c[0] + (Integer) r[3]; w.y = c[1] + (Integer) r[4]; w.flip = (Integer) r[3] > 0; } folk.add(w);
        }
    }
    /** The villagers out and about: everybody but the babies, up to what the picture settings allow. */
    void villagers() {
        List<Folk.Person> out = new ArrayList<>(); int most = 8 + quality * 5; for (Folk.Person q : k.folk.living()) if (q.stage(k.folk.year) != Folk.BABY && out.size() < most) out.add(q);
        for (int j = folk.size() - 1; j >= 0; j--) if (folk.get(j).who != null && !out.contains(folk.get(j).who)) folk.remove(j);
        for (Folk.Person q : out) { Walker w = null; for (Walker o : folk) if (o.who == q) w = o; if (w == null) { w = new Walker(); w.who = q; w.step = rnd.nextFloat() * 6; w.beat = w.step; w.role = WANDER; do w.node = rnd.nextInt(nodes.size()); while (nodes.get(w.node).equals("out") || nodes.get(w.node).equals("camp")); w.x = nodeAt.get(w.node)[0]; w.y = nodeAt.get(w.node)[1]; w.wait = q.id % 4; folk.add(w); } int st = q.stage(k.folk.year); w.kind = q.kind(k.folk.year); w.size = q.size(k.folk.year); w.speed = st == Folk.CHILD ? 60 + q.id % 5 : st == Folk.ELDER ? 26 + q.id % 4 : 40 + q.id % 9; }
    }
    private Walker of(int id) { if (id <= 0) return null; for (Walker w : folk) if (w.who != null && w.who.id == id) return w; return null; }
    /** Lessons are in the middle of the day. */
    boolean lessons() { return k.territory >= Kingdom.SCHOOL_LAND && day > .36f && day < .56f; }
    /** Where somebody would rather be: children at school, sweethearts and families together, or -1 for anywhere. */
    private int goal(Walker w) {
        if (w.who == null) return -1; if (lessons() && w.who.schooled && w.who.stage(k.folk.year) == Folk.CHILD) return nearest(site.get("school")); Walker o = of(w.who.sweet); if (o == null && w.who.stage(k.folk.year) == Folk.CHILD) o = of(w.who.mum); if (o == null && w.who.id % 3 == 0) o = of(w.who.friend); return o == null || o.node == w.node ? -1 : o.node;
    }
    private int nearest(float[] c) { int best = 0; float bd = 1e9f; for (int i = 0; i < nodes.size(); i++) { if (nodes.get(i).equals("out") || nodes.get(i).equals("camp")) continue; float q = (float) Math.hypot(nodeAt.get(i)[0] - c[0], nodeAt.get(i)[1] - c[1]); if (q < bd) { bd = q; best = i; } } return best; }
    /** The first step of the shortest way from a to b, by counting crossings. */
    private int toward(int a, int b) { int n = nodes.size(); int[] prev = new int[n]; java.util.Arrays.fill(prev, -1); int[] q = new int[n]; int head = 0, tail = 0; q[tail++] = b; prev[b] = b; while (head < tail) { int c = q[head++]; for (Edge e : edges) { int o = e.a == c ? e.b : e.b == c ? e.a : -1; if (o < 0 || prev[o] >= 0 || nodes.get(o).equals("camp") || nodes.get(o).equals("out")) continue; prev[o] = c; if (o == a) return c; q[tail++] = o; } } return -1; }
    private Walker spawn(String kind, int i, int nth) {
        Walker w = new Walker(); w.kind = kind; w.step = rnd.nextFloat() * 6; w.beat = rnd.nextFloat() * 6; w.speed = i == 11 ? 78 : rand(38, 52); w.role = i == 5 || i > 9 ? PATROL : i >= 2 && i <= 4 ? WORK : i >= 6 && i <= 8 ? FIXED : WANDER;
        if (w.role == WANDER || w.role == PATROL) { w.node = i == 5 || i > 9 ? nodes.indexOf(new String[] {"gate", "pl_s", "cg", "bf", "south", "th_w", "wt", "pl_e", "cr"}[nth % 9]) : rnd.nextInt(nodes.size()); if (nodes.get(w.node).equals("out")) w.node = nodes.indexOf("pl_s"); w.x = nodeAt.get(w.node)[0]; w.y = nodeAt.get(w.node)[1]; w.wait = nth % 3 * .9f; return w; }
        float[] sp;
        if (i == 2) { sp = new float[12]; for (int n = 0; n < 6; n++) { float[] c = crops.get(rnd.nextInt(crops.size())); sp[n * 2] = c[0] + rand(-60, 60); sp[n * 2 + 1] = c[1] + rand(-14, 26); } }
        else if (i == 3) { float[] c = site.get("lumber"); sp = new float[] {c[0] - 175, c[1] - 95, c[0] + 128, c[1] - 128, c[0] - 160, c[1] + 125, c[0] + 60, c[1] + 145}; }
        else if (i == 4) { float[] a = site.get("quarry"), b = site.get("mine"); sp = nth % 2 == 0 ? new float[] {a[0] - 120, a[1] + 36, a[0] - 20, a[1] + 44, a[0] + 90, a[1] + 40} : new float[] {b[0] - 110, b[1] + 44, b[0] + 90, b[1] + 48, b[0] - 60, b[1] + 72}; }
        else { float[] c = site.get(i == 6 ? "market" : i == 7 ? "blacksmith" : "castle"); sp = i == 6 ? new float[] {c[0] - 62, c[1] + 40} : i == 7 ? new float[] {c[0] + 44, c[1] + 22} : new float[] {c[0] - 62, c[1] + 58}; }
        w.spots = sp; w.at = i == 4 ? nth % 3 : nth % (sp.length / 2); w.x = sp[w.at * 2 % sp.length]; w.y = sp[(w.at * 2 + 1) % sp.length]; w.wait = rand(3, 8); w.work = i != 6 && i != 8; return w;
    }

    // ------------------------------------------------------------------ camera
    float sx(float x) { return (x - cx) * zoom + vw / 2; }
    float sy(float y) { return (y - cy) * zoom + vh / 2; }
    float mx(float x) { return (x - vw / 2) / zoom + cx; }
    float my(float y) { return (y - vh / 2) / zoom + cy; }
    void view(float w, float h) {
        boolean first = vw != w || vh != h; vw = w; vh = h; minZoom = Math.max(Math.max(w, h) / SIZE * 1.02f, .30f * density / 2.6f);
        if (first) { zoom = clamp(.92f * density / 2.625f, minZoom, maxZoom()); bound(); }
    }
    float maxZoom() { return Math.max(minZoom * 1.7f, 2.4f * density / 2.625f); }
    void focus(float x, float y, float z) { fx = x; fy = y; fz = clamp(z, minZoom, maxZoom()); vx = vy = 0; }
    void pan(float dx, float dy) { fx = -1; cx -= dx / zoom; cy -= dy / zoom; bound(); }
    void zoomBy(float f, float px, float py) { fx = -1; float x = mx(px), y = my(py); zoom = clamp(zoom * f, minZoom, maxZoom()); cx = x - (px - vw / 2) / zoom; cy = y - (py - vh / 2) / zoom; bound(); }
    private void bound() { float a = vw / 2 / zoom, b = vh / 2 / zoom; cx = 2 * a >= SIZE ? SIZE / 2f : clamp(cx, a, SIZE - a); cy = 2 * b >= SIZE ? SIZE / 2f : clamp(cy, b, SIZE - b); }

    // ------------------------------------------------------------------ simulation
    void update(float dt) {
        time += dt; day = (day + dt / 260) % 1;
        night = smooth((Math.abs(day - .5f) - .27f) / .11f);
        if (fx >= 0) { float q = 1 - (float) Math.exp(-dt * 6.5); cx += (fx - cx) * q; cy += (fy - cy) * q; zoom += (fz - zoom) * q; bound(); if (Math.abs(fx - cx) + Math.abs(fy - cy) < 1.5f && Math.abs(fz - zoom) < .004f) fx = -1; }
        else if (vx != 0 || vy != 0) { cx -= vx * dt / zoom; cy -= vy * dt / zoom; float d = (float) Math.exp(-dt * 4.2); vx *= d; vy *= d; if (Math.abs(vx) + Math.abs(vy) < 6) vx = vy = 0; bound(); }
        if (quality > 0 && !calm) { nextRain -= dt; if (nextRain < 0) { rainTarget = rainTarget > 0 ? 0 : 1; nextRain = rainTarget > 0 ? rand(18, 30) : rand(90, 170); } }
        rain += clamp(rainTarget - rain, -dt * .35f, dt * .35f); flash = Math.max(0, flash - dt * 2);
        for (int i = 0; i < 6; i++) {
            if (building[i] > 0) {
                float before = building[i]; building[i] -= dt; float[] c = site.get(Progress.KEY[i]);
                if ((int) (before * 9) != (int) (building[i] * 9)) dust(c[0] + rand(-110, 110), c[1] + rand(-10, 40), 2);
                if (building[i] <= 0) finish(i);
            }
            pop[i] = Math.max(0, pop[i] - dt * 1.7f);
        }
        for (Beast b : beasts) potter(b, dt); companions(dt); for (int i = 0; i < folk.size(); i++) folk.get(i).hello -= dt; barkT -= dt; if (barkT < -2.2f - 3 * (1 - Math.min(1, folk.size() / 14f))) chatter();
        intro += dt; for (int i = 0; i < folk.size(); i++) { Walker w = folk.get(i); w.gait += ((w.going ? 1 : 0) - w.gait) * Math.min(1, dt * 7); w.going = false; walk(w, dt); float want = w.flip ? -1 : 1; w.face += clamp(want - w.face, -dt * 8, dt * 8); }
        for (int i = wagons.size() - 1; i >= 0; i--) if (roll(wagons.get(i), dt)) wagons.remove(i);
        for (Thing t : fixed) if (t.shake > 0) t.shake = Math.max(0, t.shake - dt * 2.5f);
        for (int i = 0; i < qn; i++) { ql[i] -= dt; if (ql[i] <= 0) { qn--; copy(qn, i); i--; continue; } qvy[i] += qg[i] * dt; qx[i] += qvx[i] * dt; qy[i] += qvy[i] * dt; }
    }
    private void copy(int a, int b) { qx[b] = qx[a]; qy[b] = qy[a]; qvx[b] = qvx[a]; qvy[b] = qvy[a]; qg[b] = qg[a]; ql[b] = ql[a]; qm[b] = qm[a]; qs[b] = qs[a]; qc[b] = qc[a]; qk[b] = qk[a]; }
    /** kind: 0 dot, 1 soft puff, 2 spark, 3 leaf. */
    void emit(float x, float y, float vx, float vy, float g, float life, float size, int color, int kind) {
        if (qn >= MAXP * (quality + 1) / 4) return;
        int i = qn++; qx[i] = x; qy[i] = y; qvx[i] = vx; qvy[i] = vy; qg[i] = g; ql[i] = qm[i] = life; qs[i] = size; qc[i] = color; qk[i] = kind;
    }
    void dust(float x, float y, int n) { for (int i = 0; i < n; i++) emit(x + rand(-18, 18), y, rand(-34, 34), rand(-40, -8), 0, rand(.5f, 1.1f), rand(12, 28), 0xd8c39c, 1); }
    void burst(float x, float y, int n, int color) { for (int i = 0; i < n; i++) { float a = rand(0, TAU), v = rand(90, 330); emit(x, y, (float) Math.cos(a) * v, (float) Math.sin(a) * v * .7f - 120, 380, rand(.6f, 1.2f), rand(4, 9), i % 3 == 0 ? 0xfff6d8 : color, 2); } }

    void build(int i) { if (building[i] > 0) finish(i); building[i] = 1.15f; float[] c = site.get(Progress.KEY[i]); dust(c[0], c[1] + 10, 10); near("build", c[0], c[1], .8f); }
    private void finish(int i) { building[i] = 0; pop[i] = 1; float[] c = site.get(Progress.KEY[i]); burst(c[0], c[1] - 90, 34, 0xffc94a); dust(c[0], c[1] + 50, 8); os.sound("upgrade", sfx * .7f); }
    /** Work sounds only carry from the part of the valley on screen. */
    private void near(String name, float x, float y, float v) {
        float d = Math.max(Math.abs(sx(x) - vw / 2) / vw, Math.abs(sy(y) - vh / 2) / vh); if (d < .6f && sfx > 0) os.sound(name, sfx * v * clamp(zoom / (density / 2.6f), .25f, 1.1f) * (1 - d));
    }

    private void potter(Beast b, float dt) {
        boolean go = b.wait <= 0; b.gait += ((go ? 1 : 0) - b.gait) * Math.min(1, dt * 6); b.face += clamp((b.flip ? -1 : 1) - b.face, -dt * 6, dt * 6); if (!go) { b.wait -= dt; if (b.wait <= 0) { float a = rand(0, TAU), q = rand(.3f, 1) * b.r; b.tx = b.hx + (float) Math.cos(a) * q; b.ty = b.hy + (float) Math.sin(a) * q * .55f; } return; }
        float dx = b.tx - b.x, dy = b.ty - b.y, d = (float) Math.hypot(dx, dy * 1.3f), v = (b.kind.equals("dog") ? 66 : b.kind.equals("deer") ? 48 : b.kind.equals("cat") ? 36 : 22) * dt; if (d <= v) { b.wait = rand(1.5f, 7); return; } b.x += dx / d * v; b.y += dy / d * v; b.step += v * (b.kind.equals("hen") || b.kind.equals("duck") ? .42f : .2f); if (Math.abs(dx) > 4) b.flip = dx < 0;
    }
    // ---- companions about the valley, and eggs keeping warm by the castle
    private final Beast[] pets = new Beast[6];
    /** Your own pets: the one that travels with you keeps close to the castle, the others roam the village. */
    private final Beast[] pals = new Beast[6];
    float[] pal(int i) { return pals[i] == null ? null : new float[] {pals[i].x, pals[i].y}; }
    int palAt(float x, float y) { for (int i = 0; i < 6; i++) if (pals[i] != null && Math.abs(pals[i].x - x) < 34 && y < pals[i].y + 14 && y > pals[i].y - 60) return i; return -1; }
    private void menagerie(float dt) { for (int i = 0; i < 6; i++) { if (k.h.palLevel[i] < 1) { pals[i] = null; continue; } if (pals[i] == null) { Beast b = new Beast(); b.kind = Heroes.PAL[i]; b.building = -1; b.seed = 20 + i * 1.3f; b.wait = 1; b.r = 120; b.x = -999; pals[i] = b; } Beast b = pals[i]; float[] c = site.get(k.h.pal == i ? "castle" : new String[] {"bakery", "fishery", "farm", "apothecary", "lumber", "library"}[i]); float hx = c[0] + (k.h.pal == i ? -20 : 70), hy = c[1] + 92; if (b.hx != hx || b.hy != hy) { b.hx = hx; b.hy = hy; if (b.x < -900) { b.x = b.tx = hx; b.y = b.ty = hy; } b.wait = .1f; } potter(b, dt); } }
    private void companions(float dt) { menagerie(dt); for (int i = 0; i < 6; i++) { if (k.h.petLevel[i] < 1) { pets[i] = null; continue; } if (pets[i] == null) { Beast b = new Beast(); b.kind = Heroes.MYTH[i]; b.building = -1; float[] c = i == 4 ? new float[] {river[river.length * 3 / 5 & ~1], river[(river.length * 3 / 5 & ~1) + 1]} : site.get(i == 2 ? "mine" : i == 3 ? "garden" : "castle"); b.hx = b.x = b.tx = c[0] + (i == 2 ? -190 : 0); b.hy = b.y = b.ty = c[1] + (i == 4 ? 0 : 120); b.r = i == 4 ? 26 : 190; b.seed = i * 1.9f; b.wait = 2; pets[i] = b; } if (!Puppet.winged(pets[i].kind)) potter(pets[i], dt); } }
    /** Somebody under this point waves and says something. */
    Folk.Person met;
    boolean greet(float x, float y) { met = null; for (Walker w : folk) if (Math.abs(w.x - x) < 26 && y < w.y + 12 && y > w.y - 96 * w.size) { w.hello = 2.6f; met = w.who; String old = bark; barker = w; speak(w); if (barker == null) { bark = old; } return true; } return false; }
    void barks(String text) { for (String s : text.split("\n")) if (!s.trim().isEmpty() && !s.startsWith("#")) barks.add(s.trim().split(" ", 3)); }
    /** Picks somebody on screen to say something that suits the hour, the weather and the state of the kingdom. */
    private void chatter() {
        barker = null; barkT = 0; int n = 0; for (Walker w : folk) { float x = sx(w.x), y = sy(w.y); if (x > vw * .16f && x < vw * .84f && y > vh * .26f && y < vh * .74f && rnd.nextInt(++n) == 0) barker = w; } if (barker == null) return; speak(barker);
    }
    private void speak(Walker barker) {
        if (barker.who != null) { String s = k.folk.says(barker.who, rnd); if (s == null) { this.barker = null; return; } bark = s; barkT = 3.6f; return; }
        String now = night > .6f ? "night" : "day"; int m = 0; String pick = null; for (String[] q : barks) { if (!q[0].equals(barker.kind)) continue; boolean ok; switch (q[1]) { case "any": ok = true; break; case "rain": ok = rain > .4f; break; case "hungry": ok = k.food < 30 + 10 * k.territory; break; case "happy": ok = k.mood > 70; break; case "sad": ok = k.mood < 42; break; case "war": ok = k.canMarch(); break; default: ok = q[1].equals(now); } if (ok && !q[2].equals(bark) && rnd.nextInt(++m) == 0) pick = q[2]; } if (pick == null) { this.barker = null; return; } bark = pick; barkT = 3.6f;
    }

    private void walk(Walker w, float dt) {
        if (w.role == RESIDENT_AT) return;
        if (w.role == FIXED) { if (w.work) strike(w, dt); w.flip = w.kind.equals("king") ? false : w.flip; return; }
        if (w.wait > 0) {
            w.wait -= dt; if (w.role == WORK && w.work) strike(w, dt); if (w.wait > 0) return;
            if (w.role == WORK) { w.at = (w.at + 1 + rnd.nextInt(Math.max(1, w.spots.length / 2 - 1))) % (w.spots.length / 2); w.tx = w.spots[w.at * 2]; w.ty = w.spots[w.at * 2 + 1]; w.work = false; }
            else route(w);
            return;
        }
        if (w.role == WORK) { if (go(w, w.tx, w.ty, dt)) { w.work = true; w.wait = rand(5, 11); w.flip = rnd.nextBoolean(); w.beat = 0; } return; }
        if (w.path == null) { route(w); return; }
        w.bridge = 0; if (w.phase > 0) { float t = (w.at + .5f) / (w.path.length / 2f); w.bridge = 26 * smooth(Math.min(t, 1 - t) * 3.4f); }
        if (go(w, w.path[w.at * 2] + w.tx, w.path[w.at * 2 + 1] + w.ty, dt)) { w.at++; if (w.at * 2 >= w.path.length) { w.path = null; w.bridge = 0; if (rnd.nextInt(3) == 0) w.wait = rand(.8f, 3.5f); } }
    }
    private boolean go(Walker w, float x, float y, float dt) {
        float dx = x - w.x, dy = y - w.y, d = (float) Math.hypot(dx, dy * 1.3f), m = w.speed * (.35f + .65f * w.gait) * dt; w.going = true; if (d <= m) { w.x = x; w.y = y; return true; }
        w.x += dx / d * m; w.y += dy / d * m; w.step += m * (w.speed > 60 ? .11f : .17f); if (Math.abs(dx) > 5) w.flip = dx < 0; return false;
    }
    private void strike(Walker w, float dt) {
        float before = w.beat; w.beat += dt * .92f; if ((int) (before - .55f + 1) == (int) (w.beat - .55f + 1)) return;
        float x = w.x + (w.flip ? -24 : 24), y = w.y - 14;
        switch (w.kind) {
            case "lumberjack": for (int i = 0; i < 4; i++) emit(x, y - 6, rand(-60, 60), rand(-90, -30), 260, .6f, rand(3, 5), 0xd9a662, 0); near("chop", x, y, .28f); for (Thing t : fixed) if (Math.abs(t.x - w.x) < 90 && Math.abs(t.y - w.y) < 60) t.shake = 1; break;
            case "miner": for (int i = 0; i < 4; i++) emit(x, y, rand(-70, 70), rand(-100, -30), 300, .5f, rand(2, 5), i == 0 ? 0xffe08a : 0xb9b0a4, i == 0 ? 2 : 0); near("pick", x, y, .20f); break;
            case "smith": for (int i = 0; i < 6; i++) emit(x, y - 4, rand(-110, 110), rand(-130, -40), 320, .5f, rand(2, 4), 0xffb648, 2); near("anvil", x, y, .22f); break;
            case "farmer": emit(x, y, rand(-20, 20), rand(-40, -15), 120, .6f, 4, 0xe9c45c, 3); break;
            default:
        }
    }
    private void route(Walker w) {
        int n = 0, pick = -1, goal = goal(w), step = goal < 0 || goal == w.node ? -1 : toward(w.node, goal); if (goal == w.node && w.who != null && lessons()) { w.wait = rand(3, 6); return; } if (step >= 0) for (int i = 0; i < edges.size(); i++) { Edge e = edges.get(i); if (e.a == w.node && e.b == step || e.b == w.node && e.a == step) pick = i; }
        if (pick < 0) for (int i = 0; i < edges.size(); i++) { Edge e = edges.get(i); if (allowed(w, e) && rnd.nextInt(++n) == 0) pick = i; }
        if (pick < 0) { w.from = -1; w.wait = 1; return; }
        Edge e = edges.get(pick); boolean rev = e.b == w.node; int m = e.p.length / 2; w.path = new float[m * 2];
        for (int i = 0; i < m; i++) { int j = rev ? m - 1 - i : i; w.path[i * 2] = e.p[j * 2]; w.path[i * 2 + 1] = e.p[j * 2 + 1]; }
        w.from = w.node; w.node = rev ? e.a : e.b; w.at = 0; w.tx = rand(-13, 13); w.ty = rand(-8, 8); w.phase = e.bridge ? 1 : 0;
    }
    private boolean allowed(Walker w, Edge e) {
        if (e.a != w.node && e.b != w.node) return false; int to = e.a == w.node ? e.b : e.a; String s = nodes.get(to);
        if (s.equals("camp") || s.equals("out")) return false;
        if (w.role == PATROL && !(s.startsWith("pl") || s.startsWith("th") || s.equals("gate") || s.equals("south") || s.equals("cr") || s.equals("cg") || s.equals("bf") || s.equals("wt"))) return false;
        if (to != w.from) return true; for (Edge o : edges) if (o != e && (o.a == w.node || o.b == w.node)) return false; return true;
    }

    // ------------------------------------------------------------------ caravans on the road
    private static final class Wagon { float[] path; int at; float x, y, face = 1, step; boolean flip; }
    private final List<Wagon> wagons = new ArrayList<>();
    private static final String[] ROAD = {"mf", "pl_s", "south", "gate", "camp", "out"};
    /** Rolls a caravan out through the gate, or home again. */
    void wagon(boolean home) {
        Wagon g = new Wagon(); g.path = new float[ROAD.length * 2]; for (int i = 0; i < ROAD.length; i++) { float[] c = nodeAt.get(nodes.indexOf(ROAD[home ? ROAD.length - 1 - i : i])); g.path[i * 2] = c[0]; g.path[i * 2 + 1] = c[1] + (home ? 9 : -9); } g.x = g.path[0]; g.y = g.path[1]; g.at = 1; wagons.add(g);
    }
    private boolean roll(Wagon g, float dt) {
        float x = g.path[g.at * 2], y = g.path[g.at * 2 + 1], dx = x - g.x, dy = y - g.y, d = (float) Math.hypot(dx, dy), m = 92 * dt; if (d <= m) { g.at++; return g.at * 2 >= g.path.length; }
        g.x += dx / d * m; g.y += dy / d * m; g.step += m * .11f; if (Math.abs(dx) > 8) g.flip = dx < 0; g.face += clamp((g.flip ? -1 : 1) - g.face, -dt * 7, dt * 7); return false;
    }

    // ------------------------------------------------------------------ drawing
    private void put(Thing t) { if (count == order.length) order = java.util.Arrays.copyOf(order, count * 2); order[count++] = t; }
    private final List<Thing> pool = new ArrayList<>(); private int used;
    private void put(Sprite s, float x, float y, float scale, int building) { if (s == null) return;  Thing t; if (used < pool.size()) t = pool.get(used); else pool.add(t = new Thing()); used++; t.s = s; t.x = x; t.y = y; t.scale = scale; t.building = building; t.sway = 0; t.flip = false; t.shake = 0; put(t); }
    private static final String[] DRESS = {"barrels", "flowers1", "clutter", "lamp", "bush1", "flowers2", "hay", "bush2", "cart", "flowers3", "apple", "lamp", "bush1", "barrels", "flowers2", "clutter"};
    private static final float[] DX = {-1.05f, .98f, 1.1f, -.72f, -1.18f, .55f, -1.0f, 1.2f, .1f, -.35f, -1.3f, .85f, 1.32f, .3f, -.95f, 1.0f}, DY = {.55f, .72f, .35f, .85f, .15f, .92f, -.12f, 0, 1.05f, .95f, -.3f, .88f, .62f, 1.18f, .95f, -.35f};
    static float[] reach(int i) { return i == 5 ? new float[] {235, 175} : new float[] {168, 118}; }

    void draw(Gfx g) {
        g.push(); g.move(vw / 2, vh / 2); g.scale(zoom, zoom); g.move(-cx, -cy);
        float l = mx(0), t = my(0), r = mx(vw), b = my(vh);
        for (int i = Math.max(0, (int) (t / TILE)); i <= Math.min(3, (int) (b / TILE)); i++) for (int j = Math.max(0, (int) (l / TILE)); j <= Math.min(3, (int) (r / TILE)); j++) { Sprite s = s("t" + i + j); if (os.ready(s.page)) g.sprite(s, j * TILE, i * TILE, 1, 1, false); }
        water(g, l, t, r, b);
        count = used = 0; collect(); sort();
        for (int i = 0; i < count; i++) { Thing o = order[i]; if (o instanceof Walker) person(g, (Walker) o, l, t, r, b); else if (o instanceof Beast) animal(g, (Beast) o, l, t, r, b); else thing(g, o, l, t, r, b); }
        for (int i = 0; i < qn; i++) particle(g, i);
        sky(g, l, t, r, b); g.pop();
        light(g, l, t, r, b); weather(g);
    }
    private void collect() {
        for (Thing o : fixed) put(o); for (Walker w : folk) put(w); for (Beast b : beasts) put(b); for (Beast b : pets) if (b != null && !Puppet.winged(b.kind)) put(b); for (Beast b : pals) if (b != null) put(b); int nest = 0; for (int i = 0; i < 6; i++) if (k.h.egg(i, k)) { float[] c = site.get("castle"); put(s("egg_" + Heroes.MYTH[i]), c[0] + 150 + 46 * nest++, c[1] + 66, .8f, -1); }
        float[] br = site.get("bridge"); put(s("bridge"), br[0], br[1] - 26, 1, -1);
        float grow = (time / 46 + k.levels[0] * .13f) % 3;
        for (int i = 0; i < crops.size(); i++) { float[] c = crops.get(i); put(s("crop" + (int) ((grow + i * .17f) % 3)), c[0], c[1], 1, -1); }
        for (int i = 0; i < 6; i++) {
            float[] c = site.get(Progress.KEY[i]); int tier = Progress.tier(k.levels[i]); Sprite s = s(Progress.KEY[i] + tier);
            if (os.ready(s.page)) tierShown[i] = tier; else if (tierShown[i] >= 0) s = s(Progress.KEY[i] + tierShown[i]);
            put(s, c[0], c[1], 1, i); if (building[i] > 0) put(s("scaffold"), c[0], c[1] + 1, i == 5 ? 1.7f : 1.1f, -1);
            float[] a = reach(i); for (int n = Progress.dressing(k.levels[i]) - 1; n >= 0; n--) put(s(DRESS[(n + i * 5) % 16]), c[0] + DX[(n * 5 + i * 3) % 16] * a[0], c[1] + DY[(n * 5 + i * 3) % 16] * a[1] + 14, .82f, -1);
        }
        for (Object[] m : Progress.LANDMARK) if (k.territory >= (Integer) m[2]) { float[] c = site.get((String) m[1]); put(s((String) m[0]), c[0], c[1], 1, -1); }
        if (k.levels[1] >= 3) { float[] c = site.get("wheel"); put(s("wheel"), c[0], c[1], 1, -1); }
        for (int i = 0; i < wagons.size(); i++) put(s("caravan"), wagons.get(i).x, wagons.get(i).y, 1, -100 - i);
        if (k.territory >= Progress.WALL_WOOD) for (float[] w : walls) put(s(k.territory >= Progress.WALL_STONE ? "wall" : "palisade"), w[0], w[1], 1, -1);
        for (int i = 0; i < Progress.DECOR.length; i++) if ((p.decor >> i & 1) == 1) { float[] c = site.get(Progress.DECOR[i]); put(s(Progress.DECOR[i]), c[0], c[1], 1, -1); }
        int next = Progress.nextUnlock(k.territory); if (next > 0) for (Object[] m : Progress.LANDMARK) if ((Integer) m[2] == next) { float[] c = site.get((String) m[1]); put(s("sign"), c[0], c[1], 1.25f, -1); put(s("clutter"), c[0] + 74, c[1] - 26, 1, -1); }
        if (k.territory < 100) { float[] c = nodeAt.get(nodes.indexOf("camp")); put(s("tent"), c[0] - 165, c[1] + 30, 1.15f, -1); put(s("tent"), c[0] + 170, c[1] + 48, 1.25f, -1); put(s("clutter"), c[0] + 95, c[1] - 30, 1, -1); put(s("barrels"), c[0] - 85, c[1] - 26, 1, -1); }
    }
    private void sort() { for (int i = 1; i < count; i++) { Thing o = order[i]; int j = i - 1; while (j >= 0 && order[j].y > o.y) { order[j + 1] = order[j]; j--; } order[j + 1] = o; } }
    private void thing(Gfx g, Thing o, float l, float t, float r, float b) {
        Sprite s = o.s; if (s == null || o.x + s.wide() * o.scale < l || o.x - s.wide() * o.scale > r || o.y - s.up() * o.scale > b || o.y + (s.tall() - s.up()) * o.scale < t || !os.ready(s.page)) return;
        float a = 1, sc = o.scale, up = rise(o.x, o.y); int i = o.building; if (up <= .01f) return;
        if (o.sway > 0 && quality > 0) { g.push(); g.move(o.x, o.y); g.skew((float) (Math.sin(time * 1.3 + o.phase) * o.sway * (1 + rain * 1.6) + Math.sin(time * 26) * .05 * o.shake)); g.scale(1, up); g.sprite(s, 0, 0, sc, 1, false); g.pop(); return; }
        if (i <= -100) { Wagon c = wagons.get(-100 - i); Puppet.Pose q = dolls.walk(time, 1, c.step, 1); dolls.draw(g, "knight", q, o.x + 98 * c.face, o.y + 2, .9f, c.face, 1); g.push(); g.move(o.x, o.y - 1.6f * Math.abs(Puppet.sin(c.step * 1.4f))); g.scale(Math.abs(c.face) < .07f ? .07f : c.face, 1); g.turn(.8f * Puppet.sin(c.step * 1.4f)); g.sprite(s, 0, 0, 1, 1, false); g.pop(); return; }
        if (s.name.equals("wheel")) { g.push(); g.move(o.x, o.y - 34); g.scale(.82f, 1); g.turn(time * 46 % 360); g.sprite(s, 0, 0, sc, 1, false); g.pop(); return; }
        if (i >= 0) {
            if (i == selected) { float q = .5f + .5f * (float) Math.sin(time * 4), a1 = reach(i)[0], a2 = reach(i)[1] * .62f; ring(g, o.x, o.y + 4, a1 * (1.02f + q * .03f), a2 * (1.02f + q * .03f), 11, 0xffffffff); ring(g, o.x, o.y + 4, a1 * (1.02f + q * .03f), a2 * (1.02f + q * .03f), 5, 0xffffc83a); }
            // the old design folds flat, then the new one springs up from the page
            if (building[i] > 0) up *= Math.max(.03f, 1 - smooth((1.15f - building[i]) / .32f)); else if (pop[i] > 0) up *= Math.max(.03f, Puppet.spring((1 - pop[i]) * 1.25f));
        }
        g.push(); g.move(o.x, o.y); g.scale(1 + .10f * (1 - Math.min(1, up)), up); g.sprite(s, 0, 0, sc, 1, o.flip); g.pop(); if (up < .9f) return;
        if (s.name.equals("windmill")) { g.push(); g.move(o.x, o.y - 146); g.turn(time * 34 * (1 + rain) % 360); g.sprite(s("sail"), 0, 0, .86f, 1, false); g.pop(); }
        for (int n = 0; n < s.kind.length; n++) {
            float x = o.x + s.ax[n] * sc, y = o.y + s.ay[n] * sc;
            if (s.kind[n] == 'f') flag(g, s(i == 5 && k.levels[5] >= 16 ? "flagp" : i == 5 || s.name.equals("watchtower") ? "flagb" : "flagr"), x, y + 9, i == 5 ? 1 : .8f, n * 2 + o.x);
            else if (s.kind[n] == 's') { int puffs = 2 + quality; for (int j = 0; j < puffs; j++) { float u = (time * .2f + j / (float) puffs + n * .37f) % 1; g.sprite(s("puff"), x + (float) Math.sin(u * 5 + n) * 9 + u * 34, y - 6 - u * 92, .3f + u * .62f, .85f * (1 - u) * Math.min(1, u * 6), j % 2 == 0); } }
            else if (s.kind[n] == 't') { float f = 1 + .18f * (float) Math.sin(time * 17 + n * 3 + o.x); g.circle(x, y - 2, 8.5f * f, 0xffffffff); g.circle(x, y - 2, 6.5f * f, 0xffff9a2e); g.circle(x, y - 1, 3.4f * f, 0xffffe27a); }
        }
    }
    /** How far a card at this spot has unfolded while the kingdom opens. */
    private float rise(float x, float y) { if (intro > 2.6f) return 1; return Math.max(0, Puppet.spring((intro - .25f - (float) Math.hypot(x - cx, y - cy) / 1500) * 1.5f)); }
    /** A pennant cut into strips, each riding the same wave a little later. */
    private void flag(Gfx g, Sprite f, float x, float y, float k, float seed) { int n = quality == 0 ? 3 : 8; float w = f.w / (float) n, q = f.unit * k; for (int j = 0; j < n; j++) { float dy = 4.6f * k * (j / (float) n) * Puppet.sin(time * 6.5f + seed - j * .62f); g.part(f, j * w, 0, w + .6f, f.h, x + (j * w - f.px) * q, y - f.py * q + dy, x + ((j + 1) * w + .6f - f.px) * q, y + (f.h - f.py) * q + dy, 1); } }
    static int fade(int color, float a) { return (int) (clamp(a, 0, 1) * (color >>> 24)) << 24 | color & 0xffffff; }
    private static void ring(Gfx g, float x, float y, float a, float b, float w, int c) { float px = x + a, py = y; for (int i = 1; i <= 40; i++) { float q = TAU * i / 40, nx = x + a * (float) Math.cos(q), ny = y + b * (float) Math.sin(q); g.line(px, py, nx, ny, w, c); px = nx; py = ny; } }
    private void person(Gfx g, Walker w, float l, float t, float r, float b) {
        if (w.x < l - 80 || w.x > r + 80 || w.y < t - 40 || w.y > b + 130) return;
        float up = rise(w.x, w.y); if (up <= .01f) return; float u = w.beat % 1; Puppet.Pose q = w.hello > 0 ? w.hello > 1.8f ? dolls.hop(time, 0) : dolls.wave(time, w.speed) : w.work && w.wait > 0 || w.work && w.role == FIXED ? dolls.strike(time, w.speed, u) : w.gait > .06f || w == barker && barkT > 0 && barkT < .5f ? dolls.walk(time, w.speed, w.step, w.gait) : idle(w); q.stretch *= up; if (w.size < .95f && w.who != null && w.who.age(k.folk.year) < 18) q.big = 1 + (1 - w.size) * .55f;
        g.push(); g.move(w.x, w.y); g.scale(1, .3f); g.circle(0, 0, w.kind.equals("knight") ? 40 : 19 * w.size, 0x33402838); g.pop(); dolls.draw(g, w.kind, q, w.x, w.y - w.bridge, w.size, w.face, 1); if (w.who != null) { Walker o = of(w.who.sweet); if (o != null && Math.abs(o.x - w.x) < 70 && Math.abs(o.y - w.y) < 40) g.sprite(s("i_heart"), w.x, w.y - 112 * w.size - 4 * Puppet.sin(time * 4), .34f, 1, false); }
    }
    /** Small things people do while they stand about, so no two are ever quite in step. */
    private Puppet.Pose idle(Walker w) {
        float beat = time / 3.2f + w.speed * 1.37f, u = beat % 1; int n = (int) beat * 7 + (int) w.speed; if (w == barker && barkT > 0) return n % 3 == 0 ? dolls.laugh(time, w.speed) : n % 3 == 1 ? dolls.wave(time, w.speed) : dolls.hop(time, w.speed); if (w.kind.equals("bard")) return n % 3 == 0 ? dolls.bow(time, w.speed, u) : dolls.dance(time, w.speed);
        switch (n % 11) { case 0: return dolls.wave(time, w.speed); case 1: return dolls.look(time, w.speed); case 2: return dolls.yawn(time, w.speed, u); case 3: return dolls.think(time, w.speed); case 4: return k.mood > 55 ? dolls.dance(time, w.speed) : dolls.think(time, w.speed); case 5: return dolls.laugh(time, w.speed); case 6: return night > .6f ? dolls.yawn(time, w.speed, u) : dolls.hop(time, w.speed); case 7: return dolls.bow(time, w.speed, u); default: return dolls.rest(time, w.speed); }
    }
    private void animal(Gfx g, Beast b, float l, float t, float r, float bt) {
        if (b.x < l - 70 || b.x > r + 70 || b.y < t - 30 || b.y > bt + 90) return; float up = rise(b.x, b.y); if (up <= .01f) return; boolean duck = b.kind.equals("duck"); if (duck) ring(g, b.x, b.y - 1, 24 + 3 * Puppet.sin(time * 2 + b.seed), 8, 2.4f, 0x90ffffff); else { g.push(); g.move(b.x, b.y); g.scale(1, .3f); g.circle(0, 0, b.kind.equals("hen") || b.kind.equals("cat") ? 13 : 24, 0x33402838); g.pop(); }
        if (Puppet.mythical(b.kind)) { int i = 0; while (!Heroes.MYTH[i].equals(b.kind)) i++; boolean play = b.gait < .1f && (time * .16f + b.seed) % 1 < .2f; dolls.myth(g, b.kind, play ? Puppet.STRIKE : Puppet.STAND, (time * .16f + b.seed) % 1 / .2f, time, b.seed, b.x, b.y, b.step * .6f, b.gait, b.face, up * 1.25f * k.h.petSize(i), 1); return; }
        dolls.beast(g, b.kind, time, b.seed, b.x, b.y, b.step, b.gait, b.face, up * (b.kind.equals("cow") ? 1.1f : .95f), duck);
    }
    private static final int[] CONFETTI = {0xe2483d, 0xffc83a, 0x3f7fd6, 0x4fae4d, 0xffffff};
    private void particle(Gfx g, int i) {
        float u = ql[i] / qm[i]; int a = (int) (255 * Math.min(1, u * 1.6f));
        if (qk[i] == 1) g.sprite(s("puff"), qx[i], qy[i], qs[i] * (1.5f - u * .8f) / 24, a / 255f * .8f, i % 2 == 0);
        else if (qk[i] == 2) { g.push(); g.move(qx[i], qy[i]); g.turn(i * 40 + time * 300); g.scale(1, Puppet.sin(time * 9 + i)); g.rect(-qs[i], -qs[i] * .7f, qs[i], qs[i] * .7f, a << 24 | CONFETTI[i % 5]); g.pop(); }
        else g.circle(qx[i], qy[i], qs[i], a << 24 | qc[i]);
    }
    private void water(Gfx g, float l, float t, float r, float b) {
        int n = river.length / 2, N = 16 + quality * 16; if (n < 2) return;
        for (int i = 0; i < N; i++) {
            float u = (time * .021f * (1 + i % 3 * .25f) + i * .618f) % 1, f = u * (n - 1.01f); int j = (int) f; f -= j; float x = river[j * 2] + (river[j * 2 + 2] - river[j * 2]) * f, y = river[j * 2 + 1] + (river[j * 2 + 3] - river[j * 2 + 1]) * f;
            x += Math.sin(i * 12.9) * 52; if (x < l - 40 || x > r + 40 || y < t - 40 || y > b + 40) continue; float life = (float) Math.abs(Math.sin(time * 1.1 + i * 2.3)), dx = river[j * 2 + 2] - river[j * 2], dy = river[j * 2 + 3] - river[j * 2 + 1], d = (float) Math.hypot(dx, dy) + .01f, L = 11 + i % 4 * 6;
            g.line(x - dx / d * L, y - dy / d * L, x + dx / d * L, y + dy / d * L, 3.4f, (int) (life * 105) << 24 | 0xeafcff);
        }
        if (fallX + 140 < l || fallX - 140 > r || fallEnd + 90 < t || fallTop > b) return;
        for (int i = 0; i < 14 + quality * 6; i++) { float u = (time * (.85f + i % 4 * .1f) + i * .618f) % 1, x = fallX + (float) Math.sin(i * 7.7) * 68, y = fallTop + (fallEnd - fallTop) * u * u; g.line(x, y, x, y + 26 + u * 26, 4.5f, (int) (150 * Math.min(1, u * 5)) << 24 | 0xf4feff); }
        for (int i = 0; i < 5 + quality * 2; i++) { float u = (time * .5f + i * .37f) % 1; g.circle(fallX + (float) Math.sin(i * 5.1) * 84, fallEnd + 14 - u * 40, 16 + u * 28, (int) (80 * (1 - u)) << 24 | 0xf4fbff); }
    }
    private void sky(Gfx g, float l, float t, float r, float b) {
        for (int i = 0; i < fog.size(); i++) if (i >= k.territory - 1) { float[] f = fog.get(i); for (int j = 0; j < 3; j++) g.sprite(s("cloud" + (i + j) % 3), f[0] + (j - 1) * 190 + (float) Math.sin(time * .16 + i * 2 + j) * 26, f[1] + (j % 2) * 60 - 24, 1.75f, 1, false); }
        if (quality == 0) return;
        for (int i = 0; i < 6; i++) if (pets[i] != null && Puppet.winged(pets[i].kind)) { float q = time * .16f + i * 2.1f, x = 1650 + 900 * Puppet.sin(q), y = 1500 + 560 * Puppet.sin(q * 1.31f + i), ahead = (float) Math.cos(q); g.push(); g.move(x + 20, y + 230); g.scale(1, .3f); g.circle(0, 0, 60 * k.h.petSize(i), 0x26102010); g.pop(); if (x > l - 200 && x < r + 200 && y > t - 200 && y < b + 200) dolls.myth(g, pets[i].kind, Puppet.FLY, 0, time, i, x, y, 0, 0, clamp(ahead * 5, -1, 1), k.h.petSize(i) * 1.4f, 1); }
        if (night < .5f) { for (int i = 0; i < 5 + quality * 3; i++) { float q = time * .35f + i * 9.7f, x = 380 + i * 587 % 2600 + 90 * Puppet.sin(q) + 30 * Puppet.sin(q * 2.7f), y = 1150 + i * 449 % 1500 + 60 * Puppet.sin(q * 1.4f + i); if (x < l - 30 || x > r + 30 || y < t - 30 || y > b + 30) continue; g.push(); g.move(x, y); g.turn(16 * Puppet.sin(q * 1.7f)); g.scale(.35f + .65f * Math.abs(Puppet.sin(time * 9 + i)), 1); g.sprite(s("fly" + i % 3), 0, 0, .8f, 1, false); g.pop(); }
            for (int i = 0; i < 2; i++) { float x = (time * (11 + i * 5) + i * 1900 + 600) % (SIZE + 900) - 450, y = 900 + i * 900 + 26 * Puppet.sin(time * .5f + i); g.circle(x + 30, y + 330, 38, 0x18102010); g.push(); g.move(x, y); g.turn(2.4f * Puppet.sin(time * .7f + i)); g.sprite(s("balloon"), 0, 0, 1.25f, 1, false); g.pop(); } }
        for (int i = 0; i < 3; i++) { float u = (time * .11f + i * .37f) % 1; if (u > .16f) continue; int n = river.length / 2; int j = (int) (((long) (time * .11f + i * .37f) * 7 + i * 5) % n); float v = u / .16f, x = river[j * 2] - 34 + 68 * v, y = river[j * 2 + 1] - 62 * 4 * v * (1 - v); g.push(); g.move(x, y); g.turn(-52 + 104 * v); g.sprite(s("fish"), 0, 0, .9f, 1, false); g.pop(); }
        for (int i = 0; i < 2 + quality; i++) { float x = (time * (15 + i * 3) + i * 1270) % (SIZE + 1400) - 700, y = 330 + i * 640 % 2700; g.shade(s("cloud" + i % 3), x, y + 260, 1.9f, .10f + .05f * rain); }
        for (int i = 0; i < 2; i++) { float x = (time * 74 + i * 2300) % (SIZE * 1.6f) - 500, y = 700 + i * 1150 + (float) Math.sin(time * .22 + i) * 260; if (night > .7f) break;
            for (int j = 0; j < 5; j++) { float bx = x - Math.abs(j - 2) * 46 + j * 3, by = y + (j - 2) * 38 + (float) Math.sin(time * 1.7 + j) * 7; g.sprite(s((int) (time * 6 + j * .7f) % 2 == 0 ? "bird0" : "bird1"), bx, by, 1, 1, false); g.circle(bx + 40, by + 190, 7, 0x22102010); } }
    }
    static int mix(int a, int b, float t) { int o = 0; for (int s = 0; s <= 24; s += 8) { int x = a >>> s & 255, y = b >>> s & 255; o |= (int) (x + (y - x) * t) << s; } return o; }
    private void light(Gfx g, float l, float t, float r, float b) {
        float d = Math.abs(day - .5f), dusk = smooth(1 - Math.abs(d - .27f) / .09f); int c = mix(0xffffffff, day > .5f ? 0xffffc793 : 0xffffd9c8, dusk); c = mix(c, 0xff5a6fb4, night); c = mix(c, 0xff9fb0c4, rain * .55f * (1 - night));
        if (c != 0xffffffff) g.multiply(0, 0, vw, vh, c);
        if (night > .05f) for (int i = 0; i < count; i++) {
            Thing o = order[i]; if (o instanceof Walker || o instanceof Beast || o.s == null || o.s.kind.length == 0 || !os.ready(o.s.page) || o.x < l - 260 || o.x > r + 260 || o.y < t - 60 || o.y > b + 420) continue;
            for (int n = 0; n < o.s.kind.length; n++) { char q = o.s.kind[n]; if (q != 'w' && q != 't') continue; float x = sx(o.x + o.s.ax[n] * o.scale), y = sy(o.y + o.s.ay[n] * o.scale), f = q == 't' ? 1 + .08f * (float) Math.sin(time * 13 + n) : 1; g.glow(x, y, (q == 't' ? 150 : 46) * zoom * f, 0xffb14e, night * (q == 't' ? .62f : .78f)); }
        }
        if (night > .3f && quality > 1) for (int i = 0; i < 16; i++) { float x = sx(300 + i * 727 % 2600 + (float) Math.sin(time * .5 + i) * 60), y = sy(900 + i * 431 % 1900 + (float) Math.cos(time * .4 + i * 2) * 40); g.glow(x, y, 13 * zoom, 0xd8ff7a, night * (float) Math.abs(Math.sin(time * 1.2 + i * 1.9))); }
    }
    private void weather(Gfx g) {
        if (rain <= .02f) return; int n = (int) ((26 + quality * 26) * rain); float q = density;
        for (int i = 0; i < n; i++) { float u = (time * (1.5f + i % 5 * .12f) + i * .618f) % 1, x = (i * 97.3f % 1 + i * .377f) % 1 * (vw + 160 * q) - u * 60 * q, y = u * (vh + 60 * q) - 40 * q; g.line(x, y, x - 4 * q, y + 17 * q, 1.1f * q, 0x66dcecff); }
    }

    /** Building under a map point, front-most first, or -1. */
    int pick(float x, float y) {
        int best = -1; float by = -1;
        for (int i = 0; i < 6; i++) { float[] c = site.get(Progress.KEY[i]); Sprite s = s(Progress.KEY[i] + Progress.tier(k.levels[i])); float hw = i == 5 ? 215 : 150; if (Math.abs(x - c[0]) < hw && y > c[1] - Math.min(s.up() * .85f, 330) && y < c[1] + 60 && c[1] > by) { by = c[1]; best = i; } }
        return best;
    }
}
