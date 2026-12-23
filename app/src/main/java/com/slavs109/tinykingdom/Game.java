package com.slavs109.tinykingdom;

import java.util.ArrayList;
import java.util.List;

/** Screens, interface and rules glue. All interface coordinates are in dp. */
final class Game {
    static final int LOADING = 0, MENU = 1, PLAY = 2;
    static final int NONE = 0, BUILDING = 1, WORKS = 2, ARMY = 3, WAR = 4, QUESTS = 5, HONORS = 6, MARKET = 7, SETTINGS = 8, CREDITS = 9, SAVES = 10, CONFIRM = 11, AWAY = 12, REWARD = 13, SUMMARY = 14;
    private static final int INK = 0xff4a2c17, INK2 = 0xff7a5532, CREAM = 0xfffbeecb, GOLD = 0xffffd873, DARK = 0xff2a170c;

    /** A touchable or readable region. The Android layer exposes these to accessibility services. */
    static final class Hit { String id, label; float l, t, r, b; Runnable action; boolean scrolls; }

    final Platform os; final World world; Kingdom k = new Kingdom(); final Progress p = new Progress();
    int screen = LOADING, panel = NONE; private int behind = NONE;
    final List<Hit> hits = new ArrayList<>(); private List<Hit> drawing = new ArrayList<>();
    private long last; private float t, fade = 1, panelT, load, menuT; private boolean started, hasSave;
    float w, h, d = 1, inL, inT, inR, inB;
    int music = 7, ambience = 7, effects = 8, haptics = 1, gfx = 2;
    private String toast = ""; private float toastT; private int honor = -1; private float honorT;
    private final float[] shown = new float[5]; private final float[] bump = new float[5]; private boolean snap = true;
    private long[] away; private int rewardGold; private String rewardTitle = ""; private long[] war; private boolean warPending; private float idle, produce;
    private String pressed; private float scroll, scrollMax, dragY; private boolean dragging, moved, pinching; private float lx, ly, lx1, ly1, velX, velY; private long lt;
    private final float[][] coins = new float[40][]; private final float[][] floats = new float[14][]; private final String[] floatText = new String[14];
    private String track, bed;

    Game(Platform os) {
        this.os = os; world = new World(os);
        music = os.getInt("vol_music", 7); ambience = os.getInt("vol_ambience", 7); effects = os.getInt("vol_effects", 8); haptics = os.getInt("haptics", 1); gfx = os.getInt("graphics", 2);
        world.sfx = effects / 10f; world.quality = gfx; os.quality(gfx); read(); hasSave = os.has("last"); last = os.getLong("last", os.now()); long[] was = stock(); advance(); long[] is = stock();
        if (hasSave && is[0] - was[0] >= 60) { away = new long[4]; for (int i = 0; i < 4; i++) away[i] = is[i] - was[i]; }
        link();
    }
    private void link() { world.k = k; world.p = p; world.folk.clear(); world.populate(); snap = true; }
    private long[] stock() { return new long[] {k.gold, k.wood, k.stone, k.food}; }

    // ------------------------------------------------------------------ saves: original keys kept, new ones added beside them
    private static final String[] LONGS = {"gold", "wood", "stone", "food"}, INTS = {"soldiers", "territory", "level0", "level1", "level2", "level3", "level4", "level5", "quest", "upgrades", "recruited", "decor", "achievements"};
    private int intOf(int i) { switch (i) { case 0: return k.soldiers; case 1: return k.territory; case 8: return p.quest; case 9: return p.upgrades; case 10: return p.recruited; case 11: return p.decor; case 12: return p.ach; default: return k.levels[i - 2]; } }
    private void setInt(int i, int v) { switch (i) { case 0: k.soldiers = v; break; case 1: k.territory = v; break; case 8: p.quest = v; break; case 9: p.upgrades = v; break; case 10: p.recruited = v; break; case 11: p.decor = v; break; case 12: p.ach = v; break; default: k.levels[i - 2] = v; } }
    private void read() {
        k.gold = os.getLong("gold", 100); k.wood = os.getLong("wood", 100); k.stone = os.getLong("stone", 80); k.food = os.getLong("food", 100);
        for (int i = 0; i < INTS.length; i++) setInt(i, os.getInt(INTS[i], i == 0 || i > 7 ? 0 : 1));
        if (!os.has("upgrades")) { p.upgrades = 0; for (int l : k.levels) p.upgrades += l - 1; }
        p.quest = Math.max(0, p.quest);
    }
    void save() { long[] s = stock(); Object[] o = new Object[(4 + INTS.length + 1) * 2]; int n = 0; for (int i = 0; i < 4; i++) { o[n++] = LONGS[i]; o[n++] = s[i]; } for (int i = 0; i < INTS.length; i++) { o[n++] = INTS[i]; o[n++] = intOf(i); } o[n++] = "last"; o[n] = last; os.put(o); }
    /** Copies the live kingdom to or from the single backup slot. */
    private void backup(boolean restore) {
        String a = restore ? "backup_" : "", b = restore ? "" : "backup_"; List<Object> o = new ArrayList<>();
        for (String s : LONGS) { o.add(b + s); o.add(os.getLong(a + s, 100)); } for (int i = 0; i < INTS.length; i++) { o.add(b + INTS[i]); o.add(os.getInt(a + INTS[i], i == 0 || i > 7 ? 0 : 1)); } o.add(b + "last"); o.add(restore ? os.now() : last); os.put(o.toArray());
    }
    void newKingdom() { if (hasSave) { save(); backup(false); } k = new Kingdom(); p.quest = p.upgrades = p.recruited = p.decor = p.ach = 0; last = os.now(); away = null; hasSave = true; save(); link(); enter(); }
    private void restore() { long g = last; Kingdom old = k; save(); List<Object> o = new ArrayList<>(); for (String s : LONGS) { o.add("swap_" + s); o.add(os.getLong(s, 0)); } for (String s : INTS) { o.add("swap_" + s); o.add(os.getInt(s, 1)); } os.put(o.toArray()); backup(true);
        o.clear(); for (String s : LONGS) { o.add("backup_" + s); o.add(os.getLong("swap_" + s, 0)); o.add("swap_" + s); o.add(null); } for (String s : INTS) { o.add("backup_" + s); o.add(os.getInt("swap_" + s, 1)); o.add("swap_" + s); o.add(null); } os.put(o.toArray()); read(); last = os.now(); save(); link(); say("Kingdom restored"); }
    void advance() { long now = os.now(), s = Math.max(0, (now - last) / 1000); if (now < last) last = now; if (s > 0) { k.tick(s); last += s * 1000; save(); } }

    // ------------------------------------------------------------------ lifecycle
    void resume() { advance(); track = bed = null; }
    void pause() { advance(); save(); }
    /** True when the back press was used inside the game. */
    boolean back() {
        if (world.battle != null) { world.endBattle(); return true; }
        if (panel != NONE) { close(); return true; }
        if (screen == PLAY) { save(); screen = MENU; menuT = 0; fade = 1; return true; } return false;
    }
    boolean busy() { return screen != PLAY || idle < 20 || world.battle != null || panel != NONE; }
    private void enter() { screen = PLAY; panel = NONE; fade = 1; float[] c = world.site.get("townhall"); float z = world.maxZoom() * .385f; world.cx = c[0]; world.cy = c[1] + 60; world.zoom = world.minZoom; world.focus(c[0], c[1] + 40, z); if (away != null) open(AWAY); snap = true; save(); }

    void update(float dt) {
        t += dt; idle += dt; toastT -= dt; honorT -= dt; fade = Math.max(0, fade - dt * 2.2f); panelT = Math.min(1, panelT + dt * 5.5f);
        if (screen == LOADING) { loading(dt); return; }
        advance(); world.calm = false; if (screen == MENU) menuT += dt; world.update(dt);
        float[] now = {k.gold, k.wood, k.stone, k.food, k.soldiers}; for (int i = 0; i < 5; i++) { float e = now[i] - shown[i]; shown[i] = snap || Math.abs(e) < .6f ? now[i] : shown[i] + e * Math.min(1, dt * 7); bump[i] = Math.max(0, bump[i] - dt * 4); } snap = false;
        for (int i = 0; i < coins.length; i++) if (coins[i] != null) { float[] c = coins[i]; c[4] += dt * c[6]; if (c[4] >= 1) { int res = (int) c[5]; bump[res] = 1; coins[i] = null; if (i % 3 == 0) os.sound(new String[] {"coin", "wood", "stone", "food"}[res], effects * .035f); } }
        for (int i = 0; i < floats.length; i++) if (floats[i] != null && (floats[i][2] -= dt) <= 0) floats[i] = null;
        if (screen == PLAY && panel == NONE && world.battle == null) { produce += dt; if (produce > 2.6f) { produce = 0; harvest((int) (t / 2.6f) % 4); } }
        if (warPending && world.battle == null) { warPending = false; panel = SUMMARY; panelT = 0; os.sound("victory", music * .09f); track = "hold"; changed(); shower(0, 14, w / 2, h / 2); }
        if (honorT <= 0 && screen == PLAY && world.battle == null) { int a = p.earn(k); if (a >= 0) { honor = a; honorT = 4.2f; os.sound("achievement", effects * .07f); buzz(2); save(); } }
        String m = screen == MENU ? "music_menu" : world.battle != null ? "music_battle" : "music_kingdom", b = world.night > .5f && screen == PLAY ? "amb_night" : "amb_day";
        if (panel == SUMMARY) m = "hold"; if (!m.equals(track)) { track = m; os.loop(0, m.equals("hold") ? null : m, music * .045f); } if (!b.equals(bed)) { bed = b; os.loop(1, b, ambience * .05f); }
    }
    private void loading(float dt) {
        List<String> need = world.pages(); need.add("ui"); need.add("folk"); need.add("props"); need.add("vista"); int ok = 0; for (String s : need) if (os.ready(s)) ok++;
        load = ok / (float) need.size(); if (ok == need.size() && t > .5f) { screen = MENU; fade = 1; menuT = 0; }
    }
    private void changed() { world.populate(); save(); }
    private void buzz(int s) { if (haptics > 0) os.haptic(s); }
    private void say(String s) { toast = s; toastT = 2.6f; }
    private void no(String s) { say(s); os.sound("error", effects * .07f); buzz(3); }
    void open(int which) { panel = which; panelT = 0; scroll = 0; os.sound("open", effects * .05f); if (which != BUILDING) world.selected = -1; }
    private void close() { if (panel == SUMMARY) track = null; if (panel == AWAY) collectAway(); if ((panel == CREDITS || panel == SAVES || panel == CONFIRM) && behind != NONE) { int b = behind; behind = NONE; open(b); return; } panel = NONE; world.selected = -1; os.sound("close", effects * .05f); }
    private void collectAway() { if (away == null) return; for (int i = 0; i < 4; i++) shower(i, 6, w / 2 - 90 + i * 60, h / 2); away = null; }

    // ------------------------------------------------------------------ actions
    void select(int i) { panel = BUILDING; panelT = world.selected >= 0 ? 1 : 0; world.selected = i; float[] c = world.site.get(Progress.KEY[i]); world.focus(c[0], c[1] - (i == 5 ? 90 : 40) + 110 * d / world.zoom * .9f, Math.max(world.zoom, world.maxZoom() * .42f)); os.sound("open", effects * .05f); buzz(1); }
    void upgrade(int i) {
        long cost = k.cost(i); int tier = Progress.tier(k.levels[i]);
        if (k.upgrade(i)) { p.upgrades++; world.build(i); buzz(2); say("Building upgraded"); float[] c = world.site.get(Progress.KEY[i]); rise("-" + Progress.num(cost), world.sx(c[0]) / d, world.sy(c[1] - 150) / d); if (Progress.tier(k.levels[i]) != tier) { say("Building upgraded: new design!"); } changed(); }
        else no(k.levels[i] >= 100 ? "Maximum level reached" : "Not enough resources");
    }
    void recruit() { if (k.recruit()) { p.recruited++; say("Soldier recruited"); os.sound("recruit", effects * .06f); buzz(2); changed(); } else no(k.soldiers >= k.capacity() ? "No housing left. Upgrade the houses" : "Need more food and gold"); }
    void conquer() {
        int need = k.territory * 3, men = k.soldiers, lands = k.territory; long food = k.food, gold = k.gold;
        if (!k.conquer()) { no("Need more soldiers and food"); return; }
        war = new long[] {men, men - k.soldiers, food - k.food, k.gold - gold, k.territory}; save(); panel = NONE; world.selected = -1; say("To battle!"); buzz(2); world.startBattle(men, lands); warPending = true;
    }
    private void claim() { int q = p.quest; int g = p.claim(k); if (g > 0) { rewardGold = g; rewardTitle = (String) Progress.QUEST[q][3]; open(REWARD); os.sound("achievement", effects * .07f); shower(0, 16, w / 2, h / 2); buzz(2); changed(); } }
    private void buy(int i) { if (p.buy(i, k)) { say(Progress.DECOR_NAME[i] + " placed"); os.sound("upgrade", effects * .07f); buzz(2); changed(); panel = NONE; float[] c = world.site.get(Progress.DECOR[i]); world.focus(c[0], c[1], world.maxZoom() * .52f); world.burst(c[0], c[1] - 50, 30, 0xffc94a); world.dust(c[0], c[1], 10); } else no("Not enough gold"); }
    private void harvest(int res) { int i = new int[] {3, 1, 2, 0}[res]; float[] c = world.site.get(Progress.KEY[i]); float x = world.sx(c[0]) / d, y = world.sy(c[1] - 130) / d; if (x < 0 || x > w || y < inT + 60 || y > h) return; rise("+" + Progress.num(k.levels[i] * 10L), x, y); shower(res, 3, x, y); }
    private void rise(String s, float x, float y) { for (int i = 0; i < floats.length; i++) if (floats[i] == null) { floats[i] = new float[] {x, y, 1.5f}; floatText[i] = s; return; } }
    private void shower(int res, int n, float x, float y) { for (int i = 0; i < coins.length && n > 0; i++) if (coins[i] == null) { n--; coins[i] = new float[] {x, y, (float) (Math.sin(i * 7.1 + t) * 46), (float) (Math.cos(i * 4.3 + t) * 34), -n * .07f, res, 1.35f}; } }

    // ------------------------------------------------------------------ touch
    void touch(int action, int n, float x, float y, float x1, float y1) {
        idle = 0; if (screen == LOADING) return; float ux = x / d, uy = y / d;
        if (action == 0) {
            if (world.battle != null && world.battle.t > .25f && world.battle.phase < 2) { world.battle.phase = 1; world.battle.t = 99; }
            Hit q = at(ux, uy); pressed = q == null ? null : q.id; dragging = q == null || q.scrolls; moved = pinching = false; lx = x; ly = y; velX = velY = 0; lt = System.nanoTime(); world.vx = world.vy = 0; dragY = scroll; if (pressed != null && q.action != null) { os.sound("tap", effects * .05f); buzz(1); }
        } else if (action == 1) {
            if (n >= 2) { float a = (float) Math.hypot(x - x1, y - y1), mx = (x + x1) / 2, my = (y + y1) / 2; if (pinching && screen == PLAY && !modal()) { float b = (float) Math.hypot(lx - lx1, ly - ly1); if (b > 1) world.zoomBy(a / b, mx, my); world.pan(mx - (lx + lx1) / 2, my - (ly + ly1) / 2); } pinching = true; moved = true; pressed = null; lx = x; ly = y; lx1 = x1; ly1 = y1; return; }
            if (pinching) { lx = x; ly = y; pinching = false; return; }
            float dx = x - lx, dy = y - ly; if (!moved && Math.hypot(dx, dy) < 9 * d) return;
            if (!moved) { moved = true; if (dragging || modal()) pressed = null; }
            if (modal()) scroll = World.clamp(scroll - dy / d, 0, scrollMax); else if (screen == PLAY && dragging) { world.pan(dx, dy); long now = System.nanoTime(); float s = Math.max(.004f, (now - lt) / 1e9f); velX = velX * .6f + dx / s * .4f; velY = velY * .6f + dy / s * .4f; lt = now; } lx = x; ly = y;
        } else if (action == 2) {
            if (!moved) { Hit q = at(ux, uy); if (q != null && q.id.equals(pressed) && q.action != null) q.action.run(); else if (q == null && screen == PLAY && pressed == null) { if (modal()) close(); else tapWorld(x, y); } }
            else if (screen == PLAY && !modal() && dragging && !pinching && (System.nanoTime() - lt) < 90000000L) { world.vx = World.clamp(velX, -4200, 4200); world.vy = World.clamp(velY, -4200, 4200); }
            pressed = null; pinching = false;
        } else { pressed = null; pinching = false; }
    }
    private void tapWorld(float x, float y) { int i = world.pick(world.mx(x), world.my(y)); if (i >= 0) select(i); else { if (panel != NONE) close(); float[] c = world.site.get("barracks"), g = world.site.get("gatehouse"), m = world.site.get("market"); float mx = world.mx(x), my = world.my(y); if (Math.abs(mx - c[0]) < 170 && Math.abs(my - c[1] + 60) < 170) open(ARMY); else if (k.territory >= 4 && Math.abs(mx - m[0]) < 170 && Math.abs(my - m[1] + 40) < 130) open(MARKET); else if (Math.abs(mx - g[0]) < 260 && my > g[1] + 120 && my < g[1] + 560) open(WAR); } }
    private Hit at(float x, float y) { for (int i = hits.size() - 1; i >= 0; i--) { Hit q = hits.get(i); if (q.id != null && x >= q.l && x <= q.r && y >= q.t && y <= q.b) return q; } return null; }
    private boolean modal() { return panel > BUILDING; }

    // ------------------------------------------------------------------ toolkit
    private void hit(String id, String label, float l, float t, float r, float b, Runnable a) { Hit q = new Hit(); q.id = id; q.label = label; q.l = l; q.t = t; q.r = r; q.b = b; q.action = a; drawing.add(q); }
    private void read(String label, float l, float t, float r, float b) { hit(null, label, l, t, r, b, null); }
    /** Interface art is rendered at 2 px per dp with a 6 dp margin for its shadow. */
    private void nine(Gfx g, String name, float l, float t, float r, float b, float corner, float a) {
        Sprite s = world.s(name); float m = 6, c = Math.min(corner, Math.min((r - l) / 2, (b - t) / 2)) + m, q = (corner + m) * 2; l -= m; t -= m; r += m; b += m; float[] X = {l, l + c, r - c, r}, Y = {t, t + c, b - c, b}, U = {0, q, s.w - q, s.w}, V = {0, q, s.h - q, s.h};
        for (int i = 0; i < 3; i++) for (int j = 0; j < 3; j++) if (X[j + 1] - X[j] > .01f && Y[i + 1] - Y[i] > .01f) g.part(s, U[j], V[i], U[j + 1] - U[j], V[i + 1] - V[i], X[j], Y[i], X[j + 1], Y[i + 1], a);
    }
    private void icon(Gfx g, String name, float x, float y, float size) { Sprite s = world.s("i_" + name); if (s == null) return; float q = size / Math.max(s.w, s.h); g.part(s, 0, 0, s.w, s.h, x - s.w * q / 2, y - s.h * q / 2, x + s.w * q / 2, y + s.h * q / 2, 1); }
    private void face(Gfx g, String who, float x, float y, float size) { nine(g, "slot", x - size / 2, y - size / 2, x + size / 2, y + size / 2, 12, 1); Sprite s = world.s("face_" + who); float q = size - 9; g.part(s, 0, 0, s.w, s.h, x - q / 2, y - q / 2, x + q / 2, y + q / 2, 1); }
    private boolean button(Gfx g, String id, String label, String color, float l, float t, float r, float b, String aria, Runnable a) {
        boolean down = id.equals(pressed); float s = down ? .95f : 1, x = (l + r) / 2, y = (t + b) / 2; g.push(); g.move(x, y); g.scale(s, s); g.move(-x, -y); nine(g, "btn_" + color, l, t, r, b, 14, 1); if (down) g.round(l + 3, t + 3, r - 3, b - 3, 5, 0x33000000);
        float sz = Math.min(18, (b - t) * .42f); while (sz > 11 && g.width(label, sz, Gfx.BOLD) > r - l - 16) sz -= .5f; g.text(label, x, y + sz * .33f - 1.5f, sz, CREAM, Gfx.CENTER, Gfx.BOLD, 0xb0301a0c); g.pop(); hit(id, aria == null ? label : aria, l, t, r, b, a); return down;
    }
    private void disc(Gfx g, String id, String ic, String bg, float x, float y, float r, String aria, boolean badge, Runnable a) {
        float s = id.equals(pressed) ? .9f : 1, R = r * s * 70 / 58; Sprite q = world.s(bg); g.part(q, 0, 0, q.w, q.h, x - R, y - R, x + R, y + R, 1); icon(g, ic, x, y - 1, r * 1.28f * s);
        if (badge) { float z = 1 + .12f * (float) Math.sin(t * 6); g.circle(x + r * .72f, y - r * .72f, 8.5f * z, 0xff5a1408); g.circle(x + r * .72f, y - r * .72f, 7 * z, 0xffe04a30); g.text("!", x + r * .72f, y - r * .72f + 4.4f, 13, 0xffffffff, Gfx.CENTER, Gfx.BOLD, 0); } hit(id, aria, x - r, y - r, x + r, y + r, a);
    }
    private void bar(Gfx g, float l, float t, float r, float b, float v) { nine(g, "chip", l, t, r, b, 10, 1); v = World.clamp(v, 0, 1); if (v > .02f) nine2(g, l + 3.5f, t + 3.5f, l + 3.5f + (r - l - 7) * v, b - 3.5f); }
    private void nine2(Gfx g, float l, float t, float r, float b) { g.round(l, t, r, b, 3, 0xffc9861f); g.round(l, t, r, (t + b) / 2, 3, 0xfff3c14b); g.round(l + 1, t + 1, Math.max(l + 1, r - 1), t + 2.6f, 1, 0x88fff4c0); }
    /** Draws wrapped text and returns the next baseline. */
    private float para(Gfx g, String s, float x, float y, float width, float size, int color, int align, int font) { String line = ""; for (String q : s.split(" ")) { String n = line.isEmpty() ? q : line + " " + q; if (g.width(n, size, font) > width && !line.isEmpty()) { g.text(line, x, y, size, color, align, font, 0); y += size * 1.24f; line = q; } else line = n; } g.text(line, x, y, size, color, align, font, 0); return y + size * 1.24f; }
    private void cost(Gfx g, String ic, long need, long have, float x, float y) { icon(g, ic, x, y - 5, 21); g.text(Progress.num(need), x + 14, y, 16, have >= need ? INK : 0xffb3261a, Gfx.LEFT, Gfx.BOLD, 0); }

    // ------------------------------------------------------------------ frame
    void draw(Gfx g, float pw, float ph, float density, float il, float it, float ir, float ib) {
        d = density; w = pw / d; h = ph / d; inL = il / d; inT = it / d; inR = ir / d; inB = ib / d; world.density = density; world.view(pw, ph); drawing = new ArrayList<>();
        if (screen == LOADING) { g.push(); g.scale(d, d); drawLoading(g); g.pop(); hits.clear(); hits.addAll(drawing); return; }
        if (screen == PLAY) world.draw(g);
        g.push(); g.scale(d, d); if (screen == MENU) drawMenu(g); else drawPlay(g);
        if (panel != NONE) drawPanel(g); effects(g); if (fade > 0) g.rect(0, 0, w, h, (int) (fade * 255) << 24 | 0x1a0f08); g.pop(); hits.clear(); hits.addAll(drawing);
    }
    private static final String[] TIPS = {"Tap any building to see what its next level brings.", "Soldiers need homes. Each house level shelters ten more.", "Your kingdom keeps working for up to eight hours while you are away.", "Buildings take on a new design at levels 3, 6, 10 and 16.", "New lands bring new landmarks. The market opens at four lands.", "Pinch to look closer. The smith really is hitting that anvil."};
    private void backdrop(Gfx g) {
        g.gradient(0, 0, w, h, 0xff5b86b8, 0xfff7cf9a); if (!os.ready("vista")) return; Sprite s = world.s("vista"); float q = Math.max(w / s.w, h / s.h) * (1.03f + .012f * (float) Math.sin(t * .18f)), X = (w - s.w * q) / 2 + (float) Math.sin(t * .13f) * 3, Y = h - s.h * q + 4; if (w > h) Y = h * .5f - s.h * q * .60f;
        g.glow(w * .22f, Y + s.h * q * .20f, Math.max(w, h) * .55f, 0xffd890, .75f);
        if (os.ready("ui")) for (int i = 0; i < 7; i++) { Sprite c = world.s("cloud" + i % 3); float z = (.5f + i % 3 * .22f) * Math.max(w, 420) / 420 * .6f, x = (t * (3 + i % 3 * 2) + i * 137) % (w + 520) - 260; g.sprite(c, x, Y + s.h * q * (.03f + (i * 5 % 7) * .032f), z, .8f, i % 2 == 0); }
        for (int j = 0; j < 7; j++) { float x = (t * 13 + 60) % (w + 260) - 120 - Math.abs(j - 3) * 11, y = Y + s.h * q * .17f + (j - 3) * 7 + (float) Math.sin(t * 1.4 + j) * 3, f = (float) Math.sin(t * 8 + j * 1.3) * 3.4f; g.line(x, y, x - 5, y - 2 - f, 1.5f, 0xcc4a3a4a); g.line(x, y, x + 5, y - 2 - f, 1.5f, 0xcc4a3a4a); }
        g.part(s, 0, 0, s.w, s.h, X, Y, X + s.w * q, Y + s.h * q, 1);
        for (int n = 0; n < s.kind.length; n++) { float x = X + s.ax[n] * q, y = Y + s.ay[n] * q; if (s.kind[n] == 's') for (int j = 0; j < 4; j++) { float u = (t * .13f + j / 4f + n * .31f) % 1; g.circle(x + u * 16 + (float) Math.sin(u * 5) * 3, y - u * 40, 2.5f + u * 9, (int) (105 * (1 - u) * Math.min(1, u * 6)) << 24 | 0xf5e6d8); } else if (s.kind[n] == 'f' && os.ready("props")) g.sprite(world.s("flag" + (n % 2 == 0 ? "p" : "r") + (int) (t * 9 + n * 2) % 6), x, y + 6, q * .85f, 1, false); else if (s.kind[n] == 't') g.glow(x, y, 16 + 3 * (float) Math.sin(t * 14 + n), 0xffa040, .7f); }
        for (int i = 0; i < 18; i++) { float u = (t * .05f + i * .618f) % 1; g.glow((i * 71.3f + (float) Math.sin(t * .6 + i) * 18) % w, h * (1 - u * .75f), 4 + i % 3, 0xffe6a0, .6f * (float) Math.sin(u * Math.PI)); }
    }
    private void drawLoading(Gfx g) {
        backdrop(g); g.gradient(0, h * .55f, w, h, 0x001a0f08, 0xd01a0f08); if (os.ready("ui")) { logo(g, w / 2, inT + (h - inT) * .2f, Math.min(320, w * .82f)); float B = h - inB - 46, L = Math.max(inL + 30, w / 2 - 170), R = w - L; bar(g, L, B - 18, R, B, load); String tip = TIPS[(int) (os.now() / 1000 % 997 / 5) % TIPS.length]; para(g, tip, w / 2, B - 54, R - L, 15.5f, CREAM, Gfx.CENTER, Gfx.BODY); }
        g.text("Loading " + (int) (load * 100) + "%", w / 2, h - inB - 24, 14, GOLD, Gfx.CENTER, Gfx.BOLD, 0xcc1a0f08); read("Loading", 0, h - 80, w, h);
    }
    private void logo(Gfx g, float x, float y, float width) { Sprite s = world.s("logo"); float q = width / s.w; g.part(s, 0, 0, s.w, s.h, x - width / 2, y - s.h * q / 2, x + width / 2, y + s.h * q / 2, 1); }
    private void drawMenu(Gfx g) {
        backdrop(g); boolean wide = w > h; float in = World.smooth(menuT * 1.4f); g.gradient(0, h * .5f, w, h, 0x001a0f08, 0x901a0f08);
        float lw = Math.min(wide ? h * .8f : 340, w * (wide ? .44f : .86f)), X = wide ? w * .72f : w / 2, bw = Math.min(250, w - 60); logo(g, wide ? w * .28f : w / 2, wide ? h * .36f : inT + lw * .36f + 12 - (1 - in) * 40, lw); read("TINY KINGDOM", (wide ? w * .28f : w / 2) - lw / 2, inT, (wide ? w * .28f : w / 2) + lw / 2, inT + lw * .6f);
        if (panel != NONE) return; float bh = 50, gap = 10, y = h - inB - 24 - 50 - 14 - (hasSave ? 2 : 1) * (bh + gap) + (1 - in) * 60; if (wide) y = h / 2 - 70;
        if (hasSave) { button(g, "continue_kingdom", "Continue Kingdom", "green", X - bw / 2, y, X + bw / 2, y + bh, null, this::enter); g.text(Progress.rank(k.territory) + " of " + k.territory + (k.territory == 1 ? " land" : " lands"), X, y - 9, 15, CREAM, Gfx.CENTER, Gfx.BOLD, 0xcc1a0f08); y += bh + gap; }
        button(g, "new_kingdom", "New Kingdom", hasSave ? "amber" : "green", X - bw / 2, y, X + bw / 2, y + bh, null, () -> { if (hasSave) { behind = NONE; open(CONFIRM); } else newKingdom(); }); y += bh + gap + 28; String[] id = {"settings", "achievements", "saves", "credits"}, ic = {"gear", "trophy", "scroll", "star"}, nm = {"Settings", "Achievements", "Saves", "Credits"}; int[] to = {SETTINGS, HONORS, SAVES, CREDITS};
        for (int i = 0; i < 4; i++) { int q = to[i]; float x = X + (i - 1.5f) * 70; disc(g, id[i], ic[i], "round", x, y, 25, nm[i], false, () -> { behind = NONE; open(q); }); g.text(nm[i], x, y + 40, 12, CREAM, Gfx.CENTER, Gfx.BOLD, 0xcc1a0f08); }
    }
    private void drawPlay(Gfx g) {
        if (panel == NONE || panel == BUILDING) for (int i = 0; i < 6; i++) plaque(g, i);
        // resources
        float L = inL + 6, R = w - inR - 6; if (R - L > 470) { float m = (L + R) / 2; L = m - 235; R = m + 235; } float T = inT + 5, B = T + 34, cw = (R - L) / 4; String[] ic = {"gold", "wood", "stone", "food"}; nine(g, "wood", L, T, R, B, 16, 1);
        for (int i = 0; i < 4; i++) { float x = L + cw * i + 19, z = 1 + bump[i] * .28f; icon(g, ic[i], x, (T + B) / 2, 25 * z); g.text(Progress.num((long) shown[i]), x + 15, (T + B) / 2 + 5.5f, 16, bump[i] > .2f ? 0xffffffff : CREAM, Gfx.LEFT, Gfx.BOLD, 0xcc1a0f08); if (i > 0) g.line(L + cw * i, T + 7, L + cw * i, B - 7, 1, 0x553a200f); }
        read("Gold " + k.gold + ", Wood " + k.wood + ", Stone " + k.stone + ", Food " + k.food, L, T, R, B);
        if (world.battle != null) { g.rect(0, 0, w, 0, 0); ribbon(g, "Battle for the south road", w / 2, B + 44); g.text("Tap to finish", w / 2, h - inB - 30, 16, CREAM, Gfx.CENTER, Gfx.BOLD, 0xcc1a0f08); toast(g, B); return; }
        // ruler
        float fx = inL + 34, fy = B + 36; face(g, "king", fx, fy, 50); String men = (int) shown[4] + "/" + k.capacity(); float cr = fx + 94 + g.width(men, 13, Gfx.BOLD); nine(g, "chip", fx + 27, fy - 17, cr, fy + 17, 12, 1); g.text(Progress.rank(k.territory), fx + 36, fy - 2, 13.5f, GOLD, Gfx.LEFT, Gfx.BOLD, 0); icon(g, "land", fx + 41, fy + 8.5f, 15); g.text("" + k.territory, fx + 51, fy + 13, 13, CREAM, Gfx.LEFT, Gfx.BOLD, 0); icon(g, "army", fx + 75, fy + 8.5f, 15); g.text(men, fx + 85, fy + 13, 13, CREAM, Gfx.LEFT, Gfx.BOLD, 0); read("Lands " + k.territory + ", Soldiers " + k.soldiers + " of " + k.capacity(), fx - 25, fy - 25, cr, fy + 25);
        disc(g, "settings", "gear", "round", w - inR - 28, B + 32, 21, "Settings", false, () -> { behind = NONE; open(SETTINGS); });
        toast(g, B);
        if (panel == NONE || panel == BUILDING) { if (panel == NONE) dock(g); }
        if (honorT > 0 && honor >= 0) { float a = World.smooth(Math.min(honorT, 4.2f - honorT) * 3.5f), y = B + 72 - (1 - a) * 150, bw = Math.min(330, w - 24); nine(g, "panel", w / 2 - bw / 2, y, w / 2 + bw / 2, y + 66, 24, 1); icon(g, "trophy", w / 2 - bw / 2 + 36, y + 32, 40); g.text("Achievement earned", w / 2 - bw / 2 + 64, y + 27, 13.5f, INK2, Gfx.LEFT, Gfx.BOLD, 0); g.text((String) Progress.ACH[honor][2], w / 2 - bw / 2 + 64, y + 49, 21, INK, Gfx.LEFT, Gfx.TITLE, 0); read("Achievement earned: " + Progress.ACH[honor][2], w / 2 - bw / 2, y, w / 2 + bw / 2, y + 66); }
    }
    private void dock(Gfx g) {
        String[] id = {"build", "army", "conquer", "quests", "market"}, ic = {"build", "army", "sword", "scroll", "chest"}, nm = {"Build", "Army", "Conquer", "Quests", "Market"}; int[] to = {WORKS, ARMY, WAR, QUESTS, MARKET}; float step = Math.min(72, (w - inL - inR - 8) / 5), y = h - inB - 46; g.gradient(0, y - 40, w, h, 0, 0x8c140b05);
        boolean can = false; for (int i = 0; i < 6; i++) { long c = k.cost(i); can |= k.gold >= c && k.wood >= c && k.stone >= c; }
        boolean fight = k.soldiers >= k.territory * 3 && k.food >= k.territory * 30L && k.territory < 100;
        for (int i = 0; i < 5; i++) { int q = to[i]; float x = w / 2 + (inL - inR) / 2 + (i - 2) * step; boolean lock = i == 4 && k.territory < 4; disc(g, id[i], lock ? "lock" : ic[i], i == 2 ? "roundr" : "round", x, y, i == 2 ? 29 : 25, nm[i], i == 2 ? fight : i == 3 && p.questDone(k), lock ? () -> no("The market opens at 4 lands") : () -> open(q)); g.text(nm[i], x, y + 41, 12.5f, CREAM, Gfx.CENTER, Gfx.BOLD, 0xcc1a0f08); }
        // current quest, kept to one line
        if (p.quest < Progress.QUEST.length) { Object[] q = Progress.QUEST[p.quest]; long v = Math.min(p.value((String) q[0], k), (Integer) q[1]); boolean ok = p.questDone(k); float bw = Math.min(236, w - 40), l = w / 2 - bw / 2, top = y - 76; nine(g, ok ? "btn_green" : "chip", l, top, l + bw, top + 30, ok ? 14 : 12, 1); icon(g, "scroll", l + 18, top + 14, 21); g.text(ok ? "Claim: " + q[3] : (String) q[3], l + 33, top + 19.5f, 14.5f, CREAM, Gfx.LEFT, Gfx.BOLD, ok ? 0xb0301a0c : 0); if (!ok) g.text(v + "/" + q[1], l + bw - 11, top + 19.5f, 14, GOLD, Gfx.RIGHT, Gfx.BOLD, 0); hit("quest_banner", "Quest: " + q[3], l, top - 9, l + bw, top + 39, ok ? this::claim : () -> open(QUESTS)); }
    }
    private void plaque(Gfx g, int i) {
        float[] c = world.site.get(Progress.KEY[i]); float x = world.sx(c[0]) / d, y = world.sy(c[1] + (i == 5 ? 128 : 92)) / d; if (x < -40 || x > w + 40 || y < inT + 40 || y > h - 20) return; int n = k.levels[i]; long q = k.cost(i); boolean can = k.gold >= q && k.wood >= q && k.stone >= q && n < 100; float s = World.clamp(world.zoom / (d / 2.6f), .7f, 1.15f), r = 12 * s; int[] rim = {0xffb0753a, 0xffc9d0d6, 0xffffcf4d, 0xffb58cff};
        g.circle(x, y + 1.5f, r + 2.5f, 0x66000000); g.circle(x, y, r + 2, 0xff3a200f); g.circle(x, y, r + .8f, rim[Progress.plaque(n)]); g.circle(x, y, r - 1.6f, 0xff5a3219); g.text("" + n, x, y + 5 * s, 14.5f * s, CREAM, Gfx.CENTER, Gfx.BOLD, 0);
        if (can && world.building[i] <= 0) { float b = (float) Math.abs(Math.sin(t * 2.6 + i)) * 3, X = x + r + 7 * s, Y = y - 7 * s - b; g.circle(X, Y, 7.4f * s, 0xff24460f); g.circle(X, Y, 6.2f * s, 0xff7fc243); g.line(X, Y + 3.2f * s, X, Y - 2.6f * s, 2 * s, 0xffffffff); g.line(X - 3 * s, Y, X, Y - 3.2f * s, 2 * s, 0xffffffff); g.line(X + 3 * s, Y, X, Y - 3.2f * s, 2 * s, 0xffffffff); }
        final int me = i; if (panel == NONE) { Hit a = new Hit(); a.id = Progress.ID[i] + "_site"; a.label = Kingdom.NAMES[i] + ", level " + n; a.l = x - 24; a.t = y - 24; a.r = x + 24; a.b = y + 24; a.scrolls = true; a.action = () -> select(me); drawing.add(a); }
    }
    private void toast(Gfx g, float top) { if (toastT <= 0) return; float a = World.smooth(Math.min(toastT * 3, (2.6f - toastT) * 6)); if (a <= .02f) return; float bw = g.width(toast, 16, Gfx.BOLD) + 36, y = top + 78 - (1 - a) * 16; nine(g, "chip", w / 2 - bw / 2, y, w / 2 + bw / 2, y + 32, 12, a); g.text(toast, w / 2, y + 21, 16, (int) (a * 255) << 24 | 0xfbeecb, Gfx.CENTER, Gfx.BOLD, 0); }
    private void ribbon(Gfx g, String s, float x, float y) { float sz = 23, bw = Math.min(w - 20, Math.max(190, g.width(s, sz, Gfx.TITLE) + 92)); while (g.width(s, sz, Gfx.TITLE) > bw - 78) sz -= .5f; Sprite q = world.s("ribbon"); float c = 72, l = x - bw / 2 - 6, r = x + bw / 2 + 6, t0 = y - 29, b0 = y + 29; g.part(q, 0, 0, c * 2, q.h, l, t0, l + c, b0, 1); g.part(q, c * 2, 0, q.w - c * 4, q.h, l + c, t0, r - c, b0, 1); g.part(q, q.w - c * 2, 0, c * 2, q.h, r - c, t0, r, b0, 1); g.text(s, x, y + sz * .27f, sz, CREAM, Gfx.CENTER, Gfx.TITLE, 0x90380d06); }
    private void effects(Gfx g) {
        float L = inL + 6, R = w - inR - 6; if (R - L > 470) { float m = (L + R) / 2; L = m - 235; R = m + 235; } float cw = (R - L) / 4; String[] ic = {"gold", "wood", "stone", "food"};
        if (screen == PLAY) for (float[] c : coins) if (c != null && c[4] > 0) { float u = c[4], e = u * u * (3 - 2 * u), s = (float) Math.sin(Math.min(1, u * 1.6) * Math.PI), tx = L + cw * c[5] + 19, ty = inT + 22; icon(g, ic[(int) c[5]], c[0] + (tx - c[0]) * e + c[2] * s, c[1] + (ty - c[1]) * e + c[3] * s, 21 - 5 * u); }
        for (int i = 0; i < floats.length; i++) if (floats[i] != null) { float[] f = floats[i]; int a = (int) (255 * Math.min(1, f[2] * 1.6f)); g.text(floatText[i], f[0], f[1] - (1.5f - f[2]) * 34, 18, a << 24 | (floatText[i].startsWith("-") ? 0xffc9a8 : 0xfff1b8), Gfx.CENTER, Gfx.BOLD, a << 24 | 0x2a170c); }
    }

    // ------------------------------------------------------------------ panels
    private float X0, X1, Y0, Y1;
    private void sheet(Gfx g, String title, float height, boolean shade) {
        float e = 1 - (1 - panelT) * (1 - panelT) * (1 - panelT), pw = Math.min(w - inL - inR - 20, 390); if (shade) { g.rect(0, 0, w, h, (int) (e * 130) << 24 | 0x140b05); drawing.clear(); }
        height = Math.min(height, h - inT - inB - 64); X0 = (w + inL - inR - pw) / 2; X1 = X0 + pw; Y0 = shade ? (h + inT - inB - height) / 2 + 14 + (1 - e) * 50 : h - inB - height - 10 + (1 - e) * (height + 40); Y1 = Y0 + height;
        nine(g, "panel", X0, Y0, X1, Y1, 26, 1); Hit body = new Hit(); body.id = "panel"; body.l = X0; body.t = Y0 - 24; body.r = X1; body.b = Y1; drawing.add(body); ribbon(g, title, (X0 + X1) / 2, Y0 - 1); read(title, X0 + 50, Y0 - 20, X1 - 50, Y0 + 20);
        if (panel != AWAY && panel != REWARD && panel != SUMMARY && panel != CONFIRM) { float x = X1 - 13, y = Y0 + 13; disc(g, "close", "close", "roundr", x, y, 16, "Close", false, this::close); g.line(x - 5, y - 6, x + 5, y + 4, 3, CREAM); g.line(x + 5, y - 6, x - 5, y + 4, 3, CREAM); Hit q = drawing.get(drawing.size() - 1); q.l -= 9; q.t -= 9; q.r = Math.min(w, q.r + 9); q.b += 9; }
    }
    private void list(Gfx g, float top, float bottom, float content) { scrollMax = Math.max(0, content - (bottom - top)); scroll = World.clamp(scroll, 0, scrollMax); g.push(); g.clip(X0 + 8, top, X1 - 8, bottom); }
    private void endList(Gfx g, float top, float bottom) { g.pop(); if (scrollMax > 0) { float H = bottom - top, s = H * H / (H + scrollMax), y = top + (H - s) * scroll / scrollMax; g.round(X1 - 11, top, X1 - 8, bottom, 1.5f, 0x33502a10); g.round(X1 - 11, y, X1 - 8, y + s, 1.5f, 0xaa7a4a20); } List<Hit> keep = new ArrayList<>(); for (Hit q : drawing) { if (q.id != null && q.id.startsWith("row_") || q.label != null && q.label.startsWith("\u200b")) { if (q.b < top + 8 || q.t > bottom - 8) continue; q.t = Math.max(q.t, top); q.b = Math.min(q.b, bottom); q.scrolls = true; } keep.add(q); } drawing = keep; }
    private void row(Gfx g, float y, float hh, int tint) { g.round(X0 + 14, y, X1 - 14, y + hh, 7, 0x40704018); g.round(X0 + 14, y, X1 - 14, y + hh - 1.5f, 7, tint); }

    private void drawPanel(Gfx g) {
        float m = (X0 + X1) / 2; switch (panel) {
            case BUILDING: building(g); break;
            case WORKS: {
                sheet(g, "Royal Works", 58 + 6 * 64, true); float top = Y0 + 30, bot = Y1 - 14; list(g, top, bot, 6 * 64); for (int i = 0; i < 6; i++) { final int n = i; float y = top + i * 64 - scroll; row(g, y, 58, 0x66fff6d8); face(g, Progress.FACE[i], X0 + 44, y + 29, 46); g.text(Kingdom.NAMES[i], X0 + 74, y + 24, 19, INK, Gfx.LEFT, Gfx.TITLE, 0); g.text("Level " + k.levels[i], X0 + 74, y + 43, 14, INK2, Gfx.LEFT, Gfx.BOLD, 0); long c = k.cost(i); boolean can = k.gold >= c && k.wood >= c && k.stone >= c && k.levels[i] < 100; hit("row_go_" + i, "\u200b" + Kingdom.NAMES[i] + " Lv " + k.levels[i], X0 + 14, y, X1 - 122, y + 58, () -> select(n));
                    button(g, "row_up_" + i, k.levels[i] >= 100 ? "Max" : "Upgrade " + Progress.num(c), can ? "green" : "gray", X1 - 120, y + 8, X1 - 22, y + 50, "Upgrade " + Kingdom.NAMES[i], () -> { upgrade(n); }); }
                endList(g, top, bot); break; }
            case ARMY: army(g); break;
            case WAR: war(g); break;
            case QUESTS: quests(g); break;
            case HONORS: honors(g); break;
            case MARKET: market(g); break;
            case SETTINGS: settings(g); break;
            case CREDITS: credits(g); break;
            case SAVES: {
                sheet(g, "Your Kingdoms", 268, true); m = (X0 + X1) / 2; boolean b = os.has("backup_last"); float y = Y0 + 34; card(g, y, "Current kingdom", hasSave ? k.territory : 0, k.levels[5]); y += 78; card(g, y, "Previous kingdom", b ? os.getInt("backup_territory", 1) : 0, os.getInt("backup_level5", 1)); y += 82;
                button(g, "restore", "Swap kingdoms", b ? "amber" : "gray", m - 95, y, m + 95, y + 46, "Restore previous kingdom", b ? this::restore : () -> no("No previous kingdom yet")); break; }
            case CONFIRM: sheet(g, "A New Beginning", 236, true); m = (X0 + X1) / 2; face(g, "king", X0 + 52, Y0 + 74, 66); para(g, "Found a new kingdom? Your current one is kept under Saves, and it replaces any older one there.", X0 + 98, Y0 + 52, X1 - X0 - 122, 16, INK, Gfx.LEFT, Gfx.BODY);
                button(g, "cancel", "Go back", "gray", X0 + 20, Y1 - 66, m - 6, Y1 - 20, null, this::close); button(g, "confirm_new", "Begin", "green", m + 6, Y1 - 66, X1 - 20, Y1 - 20, "Begin new kingdom", this::newKingdom); break;
            case AWAY: { sheet(g, "Welcome Back", 262, true); m = (X0 + X1) / 2; face(g, "trader", X0 + 52, Y0 + 72, 66); para(g, "While you were away, sire, your people kept busy. Here is what they gathered.", X0 + 98, Y0 + 54, X1 - X0 - 122, 16, INK, Gfx.LEFT, Gfx.BODY); if (away != null) gains(g, away, Y0 + 142); button(g, "collect", "Collect", "green", m - 80, Y1 - 66, m + 80, Y1 - 20, null, this::close); break; }
            case REWARD: { sheet(g, "Quest Complete", 250, true); m = (X0 + X1) / 2; rays(g, m, Y0 + 92); icon(g, "chest", m, Y0 + 90, 92); g.text(rewardTitle, m, Y0 + 152, 21, INK, Gfx.CENTER, Gfx.TITLE, 0); icon(g, "gold", m - 26, Y0 + 170, 24); g.text("+" + rewardGold, m - 10, Y0 + 176, 19, INK, Gfx.LEFT, Gfx.BOLD, 0); button(g, "collect", "Splendid", "green", m - 80, Y1 - 62, m + 80, Y1 - 18, null, this::close); break; }
            case SUMMARY: summary(g); break;
            default: }
    }
    private void rays(Gfx g, float x, float y) { for (int i = 0; i < 12; i++) { float a = t * .35f + i * .5236f, c = (float) Math.cos(a), s = (float) Math.sin(a); g.line(x + c * 30, y + s * 26, x + c * 74, y + s * 60, 7, 0x44ffcf4d); } }
    private void gains(Gfx g, long[] v, float y) { String[] ic = {"gold", "wood", "stone", "food"}; float cw = (X1 - X0 - 28) / 4; for (int i = 0; i < 4; i++) { float x = X0 + 14 + cw * (i + .5f); icon(g, ic[i], x, y - 14, 34); g.text("+" + Progress.num(v[i]), x, y + 18, 16, INK, Gfx.CENTER, Gfx.BOLD, 0); } }
    private void card(Gfx g, float y, String title, int lands, int castle) { row(g, y, 70, 0x66fff6d8); Sprite s = world.s("castle" + Progress.tier(Math.max(1, castle))); if (lands > 0 && os.ready(s.page)) { float q = 60f / Math.max(s.w, s.h); g.part(s, 0, 0, s.w, s.h, X0 + 24, y + 5, X0 + 24 + s.w * q, y + 5 + s.h * q, 1); } else icon(g, lands > 0 ? "home" : "lock", X0 + 54, y + 34, 38); g.text(title, X0 + 96, y + 30, 19, INK, Gfx.LEFT, Gfx.TITLE, 0); g.text(lands > 0 ? Progress.rank(lands) + ", " + lands + (lands == 1 ? " land" : " lands") + ", castle level " + castle : "Empty", X0 + 96, y + 52, 14.5f, INK2, Gfx.LEFT, Gfx.BOLD, 0); read(title + (lands > 0 ? ", " + lands + " lands" : ", empty"), X0 + 14, y, X1 - 14, y + 70); }

    private static final String[] MAKES = {"food", "wood", "stone", "gold", "army", "star"};
    private void building(Gfx g) {
        int i = Math.max(0, world.selected), n = k.levels[i]; sheet(g, Kingdom.NAMES[i], 214, false); face(g, Progress.FACE[i], X0 + 47, Y0 + 62, 62); g.text("Level " + n, X0 + 90, Y0 + 45, 20, INK, Gfx.LEFT, Gfx.TITLE, 0); para(g, Progress.FLAVOR[i], X0 + 90, Y0 + 64, X1 - X0 - 112, 14, INK2, Gfx.LEFT, Gfx.BODY); read(Kingdom.NAMES[i] + " Lv " + n, X0 + 80, Y0 + 28, X1 - 40, Y0 + 80);
        float y = Y0 + 112; int next = Progress.nextTier(n), from = new int[] {1, 3, 6, 10, 16}[Progress.tier(n)]; icon(g, MAKES[i], X0 + 30, y - 5, 22); String now = i < 4 ? n + "/s" : i == 4 ? k.capacity() + " beds" : Progress.tier(n) + 1 + " of 5", then = i < 4 ? n + 1 + "/s" : i == 4 ? (n + 1) * 10 + " beds" : next > 0 ? "level " + next : "complete"; g.text(now, X0 + 46, y, 16, INK, Gfx.LEFT, Gfx.BOLD, 0); float x = X0 + 52 + g.width(now, 16, Gfx.BOLD); g.line(x, y - 5, x + 14, y - 5, 2, 0xff5a9434); g.line(x + 9, y - 10, x + 14, y - 5, 2, 0xff5a9434); g.line(x + 9, y, x + 14, y - 5, 2, 0xff5a9434); g.text(then, x + 21, y, 16, 0xff3f7a22, Gfx.LEFT, Gfx.BOLD, 0);
        bar(g, X1 - 128, y - 13, X1 - 20, y + 3, next == 0 ? 1 : (n - from + .15f) / (next - from)); g.text(next == 0 ? "Grandest design" : "New design at " + next, X1 - 74, y + 18, 12.5f, INK2, Gfx.CENTER, Gfx.BOLD, 0);
        long c = k.cost(i); boolean can = k.gold >= c && k.wood >= c && k.stone >= c && n < 100; float by = Y1 - 64; if (n < 100) { cost(g, "gold", c, k.gold, X0 + 32, y + 32); cost(g, "wood", c, k.wood, X0 + 100, y + 32); cost(g, "stone", c, k.stone, X0 + 168, y + 32); }
        arrow(g, "previous", X0 + 40, by + 24, -1, () -> select((i + 5) % 6)); arrow(g, "next", X1 - 40, by + 24, 1, () -> select((i + 1) % 6)); button(g, "upgrade", n >= 100 ? "Maximum level" : "Upgrade", can ? "green" : "gray", X0 + 72, by, X1 - 72, by + 46, "Upgrade " + Kingdom.NAMES[i], () -> upgrade(i));
    }
    private void arrow(Gfx g, String id, float x, float y, int s, Runnable a) { disc(g, id, "close", "round", x, y, 22, s < 0 ? "Previous building" : "Next building", false, a); g.line(x - 4 * s, y - 8, x + 4 * s, y - 1, 3.4f, CREAM); g.line(x + 4 * s, y - 1, x - 4 * s, y + 6, 3.4f, CREAM); }
    private void army(Gfx g) {
        sheet(g, "Barracks", 326, true); float m = (X0 + X1) / 2; int tier = Progress.soldierTier(k.territory); face(g, "soldier" + tier, X0 + 52, Y0 + 74, 70); g.text(Progress.soldierName(k.territory), X0 + 100, Y0 + 52, 22, INK, Gfx.LEFT, Gfx.TITLE, 0); para(g, tier == 0 ? "Brave farmhands with borrowed spears. Better arms come at 4 lands." : tier == 1 ? "Drilled and mail-clad. Royal knights will answer at 10 lands." : "The finest knights in the vale, sworn to your crown.", X0 + 100, Y0 + 73, X1 - X0 - 120, 14.5f, INK2, Gfx.LEFT, Gfx.BODY);
        g.round(X0 + 16, Y0 + 124, X1 - 16, Y0 + 206, 7, 0xff7f9e4c); g.gradient(X0 + 16, Y0 + 124, X1 - 16, Y0 + 160, 0x66ffffff, 0x00ffffff); g.push(); g.clip(X0 + 16, Y0 + 124, X1 - 16, Y0 + 206); int n = Math.min(24, k.soldiers); for (int i = 0; i < n; i++) { int r = i / 8; g.sprite(world.s("soldier" + tier + (i == n - 1 && toast.equals("Soldier recruited") && toastT > 1.4f ? "_w" + (int) (t * 7) % 6 : "_f0")), X0 + 38 + (i % 8) * ((X1 - X0 - 64) / 8) + r * 8, Y0 + 169 + r * 15 + (float) Math.sin(t * 2.4 + i) * .7f, .5f, 1, false); } if (n == 0) g.text("No soldiers yet", m, Y0 + 170, 16, CREAM, Gfx.CENTER, Gfx.BOLD, 0x80203010); g.pop();
        bar(g, X0 + 16, Y0 + 216, X1 - 16, Y0 + 234, k.soldiers / (float) k.capacity()); g.text(k.soldiers + " of " + k.capacity() + " housed", m, Y0 + 229.5f, 13, CREAM, Gfx.CENTER, Gfx.BOLD, 0xcc2a170c); read("Soldiers " + k.soldiers + " of " + k.capacity(), X0 + 16, Y0 + 210, X1 - 16, Y0 + 238);
        boolean can = k.soldiers < k.capacity() && k.food >= 20 && k.gold >= 15; cost(g, "food", 20, k.food, X0 + 32, Y1 - 38); cost(g, "gold", 15, k.gold, X0 + 92, Y1 - 38); button(g, "recruit", "Recruit", can ? "green" : "gray", X1 - 178, Y1 - 66, X1 - 18, Y1 - 20, "Recruit soldier", this::recruit);
    }
    private void war(Gfx g) {
        boolean max = k.territory >= 100; sheet(g, "Conquest", 318, true); int need = k.territory * 3; long food = need * 10L; face(g, "raider", X0 + 52, Y0 + 74, 70); g.text(max ? "The whole vale" : "Land " + (k.territory + 1), X0 + 100, Y0 + 52, 22, INK, Gfx.LEFT, Gfx.TITLE, 0); para(g, max ? "Every land is yours. There is no one left to fight." : "Raiders hold the south road. Beat them and the land is yours.", X0 + 100, Y0 + 73, X1 - X0 - 120, 14.5f, INK2, Gfx.LEFT, Gfx.BODY); if (max) return;
        float y = Y0 + 128; need(g, "army", "Soldiers", k.soldiers, need, y); need(g, "food", "Food", k.food, food, y + 34); g.line(X0 + 20, y + 62, X1 - 20, y + 62, 1, 0x66805028); g.text("You will win", X0 + 20, y + 83, 14, INK2, Gfx.LEFT, Gfx.BOLD, 0); icon(g, "gold", X0 + 116, y + 78, 21); g.text("+" + Progress.num((k.territory + 1) * 100L), X0 + 130, y + 83, 16, INK, Gfx.LEFT, Gfx.BOLD, 0); String u = Progress.unlockAt(k.territory + 1); g.text(u == null ? "and a wider realm" : "and the " + u, X0 + 20, y + 103, 15, INK, Gfx.LEFT, Gfx.BOLD, 0); g.text(need / 2 + " will fall", X1 - 20, y + 83, 14, 0xffa0392a, Gfx.RIGHT, Gfx.BOLD, 0);
        boolean can = k.soldiers >= need && k.food >= food; button(g, "attack", "March to battle", can ? "red" : "gray", X0 + 50, Y1 - 66, X1 - 50, Y1 - 20, "Conquer territory", this::conquer);
    }
    private void need(Gfx g, String ic, String nm, long have, long need, float y) { icon(g, ic, X0 + 32, y + 10, 25); g.text(nm, X0 + 50, y + 16, 15, INK, Gfx.LEFT, Gfx.BOLD, 0); bar(g, X0 + 122, y + 1, X1 - 20, y + 20, have / (float) need); g.text(Progress.num(have) + " / " + Progress.num(need), (X0 + 122 + X1 - 20) / 2, y + 15, 13, CREAM, Gfx.CENTER, Gfx.BOLD, 0xcc2a170c); read(nm + " " + have + " of " + need, X0 + 20, y, X1 - 20, y + 24); }
    private void quests(Gfx g) {
        sheet(g, "Quests", 430, true); float m = (X0 + X1) / 2; int n = Progress.QUEST.length; if (p.quest >= n) { icon(g, "trophy", m, Y0 + 150, 110); g.text("Every quest fulfilled", m, Y0 + 240, 22, INK, Gfx.CENTER, Gfx.TITLE, 0); }
        else { Object[] q = Progress.QUEST[p.quest]; int need = (Integer) q[1]; long v = Math.min(need, p.value((String) q[0], k)); boolean ok = p.questDone(k); face(g, (String) q[5], X0 + 60, Y0 + 84, 86); g.text((String) q[3], X0 + 116, Y0 + 56, 21, INK, Gfx.LEFT, Gfx.TITLE, 0); para(g, (String) q[4], X0 + 116, Y0 + 77, X1 - X0 - 136, 14.5f, INK2, Gfx.LEFT, Gfx.BODY); bar(g, X0 + 16, Y0 + 142, X1 - 146, Y0 + 162, v / (float) need); g.text(v + " / " + need, (X0 + X1 - 130) / 2, Y0 + 157, 13, CREAM, Gfx.CENTER, Gfx.BOLD, 0xcc2a170c); button(g, "claim", "Claim " + q[2], ok ? "green" : "gray", X1 - 134, Y0 + 131, X1 - 18, Y0 + 173, "Claim reward", ok ? this::claim : () -> no("Not finished yet")); read("Quest: " + q[3] + ", " + v + " of " + need, X0 + 16, Y0 + 36, X1 - 16, Y0 + 128); }
        float top = Y0 + 186, bot = Y1 - 16; g.line(X0 + 20, top - 5, X1 - 20, top - 5, 1, 0x66805028); list(g, top, bot, n * 38); for (int i = 0; i < n; i++) { float y = top + i * 38 - scroll; row(g, y, 34, i < p.quest ? 0x55b8d08a : i == p.quest ? 0x88ffe9a0 : 0x33fff6d8); icon(g, i < p.quest ? "star" : i == p.quest ? "scroll" : "lock", X0 + 32, y + 16, 21); g.text((String) Progress.QUEST[i][3], X0 + 50, y + 22, 16, i > p.quest ? INK2 : INK, Gfx.LEFT, Gfx.BOLD, 0); icon(g, "gold", X1 - 72, y + 16, 18); g.text("" + Progress.QUEST[i][2], X1 - 60, y + 21.5f, 14, INK2, Gfx.LEFT, Gfx.BOLD, 0); } endList(g, top, bot);
    }
    private void honors(Gfx g) {
        sheet(g, "Achievements", 470, true); int n = Progress.ACH.length; float top = Y0 + 58, bot = Y1 - 16; g.text(Integer.bitCount(p.ach) + " of " + n + " earned", (X0 + X1) / 2, Y0 + 44, 15, INK2, Gfx.CENTER, Gfx.BOLD, 0); list(g, top, bot, n * 58); for (int i = 0; i < n; i++) { float y = top + i * 58 - scroll; boolean got = (p.ach >> i & 1) == 1; Object[] a = Progress.ACH[i]; row(g, y, 53, got ? 0x88ffe9a0 : 0x44fff6d8); icon(g, got ? "trophy" : "lock", X0 + 40, y + 25, 34); g.text((String) a[2], X0 + 66, y + 23, 18, got ? INK : INK2, Gfx.LEFT, Gfx.TITLE, 0); g.text((String) a[3], X0 + 66, y + 42, 14, INK2, Gfx.LEFT, Gfx.BODY, 0); if (!got) g.text(Progress.num(Math.min(p.value((String) a[0], k), (Integer) a[1])) + "/" + Progress.num((Integer) a[1]), X1 - 26, y + 24, 14, INK2, Gfx.RIGHT, Gfx.BOLD, 0); read("\u200b" + a[2] + (got ? ", earned" : ", locked"), X0 + 14, y, X1 - 14, y + 53); } endList(g, top, bot);
    }
    private void market(Gfx g) {
        sheet(g, "Marketplace", 46 + 78 + 5 * 74, true); face(g, "trader", X0 + 46, Y0 + 62, 58); para(g, "Ornaments, my liege! They earn nothing but admiration.", X0 + 86, Y0 + 54, X1 - X0 - 116, 15.5f, INK, Gfx.LEFT, Gfx.BODY); float top = Y0 + 102, bot = Y1 - 14; list(g, top, bot, 5 * 74);
        for (int i = 0; i < 5; i++) { final int n = i; float y = top + i * 74 - scroll; boolean own = (p.decor >> i & 1) == 1; row(g, y, 69, 0x55fff6d8); Sprite s = world.s(Progress.DECOR[i]); if (os.ready(s.page)) { g.push(); g.clip(X0 + 16, y + 2, X0 + 84, y + 67); g.sprite(s, X0 + 48, y + 54, 48f / Math.max(s.py, 110), 1, false); g.pop(); } g.text(Progress.DECOR_NAME[i], X0 + 88, y + 30, 18, INK, Gfx.LEFT, Gfx.TITLE, 0); if (own) { g.text("Placed in town", X0 + 88, y + 51, 14, 0xff3f7a22, Gfx.LEFT, Gfx.BOLD, 0); } else { cost(g, "gold", Progress.DECOR_COST[i], k.gold, X0 + 98, y + 52); button(g, "row_buy_" + i, "Buy", k.gold >= Progress.DECOR_COST[i] ? "green" : "gray", X1 - 92, y + 14, X1 - 22, y + 56, "Buy " + Progress.DECOR_NAME[i], () -> buy(n)); } } endList(g, top, bot);
    }
    private void settings(Gfx g) {
        boolean play = screen == PLAY; sheet(g, "Settings", play ? 412 : 356, true); float y = Y0 + 40, m = (X0 + X1) / 2; slider(g, "music", "Music", "music", music, y, v -> { music = v; os.put("vol_music", v); track = null; }); slider(g, "ambience", "Ambience", "leaf", ambience, y + 48, v -> { ambience = v; os.put("vol_ambience", v); bed = null; }); slider(g, "effects", "Effects", "sfx", effects, y + 96, v -> { effects = v; world.sfx = v / 10f; os.put("vol_effects", v); });
        icon(g, "haptic", X0 + 36, y + 162, 27); g.text("Haptics", X0 + 58, y + 167, 16, INK, Gfx.LEFT, Gfx.BOLD, 0); button(g, "haptics", haptics > 0 ? "On" : "Off", haptics > 0 ? "green" : "gray", X1 - 104, y + 143, X1 - 20, y + 183, "Haptics " + (haptics > 0 ? "on" : "off"), () -> { haptics = 1 - haptics; os.put("haptics", haptics); buzz(2); });
        g.text("Graphics", X0 + 22, y + 210, 16, INK, Gfx.LEFT, Gfx.BOLD, 0); String[] q = {"Low", "Medium", "High", "Ultra"}; float cw = (X1 - X0 - 32) / 4; for (int i = 0; i < 4; i++) { final int n = i; button(g, "gfx_" + i, q[i], gfx == i ? "green" : "gray", X0 + 16 + cw * i + 2, y + 218, X0 + 16 + cw * (i + 1) - 2, y + 260, "Graphics " + q[i] + (gfx == i ? ", selected" : ""), () -> { gfx = n; os.put("graphics", n); world.quality = n; os.quality(n); world.populate(); }); }
        if (play) button(g, "main_menu", "Main menu", "amber", m - 90, Y1 - 62, m + 90, Y1 - 18, null, () -> { panel = NONE; back(); });
    }
    private interface Set { void to(int v); }
    private void slider(Gfx g, String id, String nm, String ic, int v, float y, Set s) { icon(g, ic, X0 + 36, y + 19, 27); g.text(nm, X0 + 58, y + 24, 16, INK, Gfx.LEFT, Gfx.BOLD, 0); float l = X0 + 176, r = X1 - 66; bar(g, l, y + 10, r, y + 28, v / 10f); g.text(v * 10 + "%", (l + r) / 2, y + 23.5f, 12.5f, CREAM, Gfx.CENTER, Gfx.BOLD, 0xcc2a170c); step(g, id + "_down", l - 26, y + 19, false, nm + " quieter", () -> s.to(Math.max(0, v - 1))); step(g, id + "_up", r + 26, y + 19, true, nm + " louder", () -> s.to(Math.min(10, v + 1))); }
    private void step(Gfx g, String id, float x, float y, boolean plus, String aria, Runnable a) { disc(g, id, "close", "round", x, y, 18, aria, false, a); g.line(x - 6, y - 1, x + 6, y - 1, 3, CREAM); if (plus) g.line(x, y - 7, x, y + 5, 3, CREAM); Hit q = drawing.get(drawing.size() - 1); q.l -= 6; q.r += 6; q.t -= 6; q.b += 6; }
    private static final String[] CREDIT = {"#Tiny Kingdom", "Game, art, music and code made for this game.", "#Art", "Every building, tree and townsperson is an original 3D model, painted and rendered for Tiny Kingdom.", "#Music and sound", "Original score. Instruments: FluidR3 GM by Frank Wen, CC BY 3.0, via midi-js-soundfonts by Benjamin Gleitzman. Effects and ambience are synthesised.", "#Lettering", "Grenze Gotisch and Alegreya Sans, SIL Open Font License 1.1.", "#Promise", "No ads. No purchases. No internet needed."};
    private void credits(Gfx g) { sheet(g, "Credits", 420, true); float top = Y0 + 34, bot = Y1 - 16, y = top + 18 - scroll; list(g, top, bot, 470); for (String s : CREDIT) { if (s.startsWith("#")) { g.text(s.substring(1), (X0 + X1) / 2, y + 6, 20, INK, Gfx.CENTER, Gfx.TITLE, 0); y += 26; } else y = para(g, s, (X0 + X1) / 2, y, X1 - X0 - 60, 15, INK2, Gfx.CENTER, Gfx.BODY) + 12; } endList(g, top, bot); read("Credits and licences", X0 + 20, top, X1 - 20, bot); }
    private void summary(Gfx g) {
        String u = Progress.unlockAt((int) war[4]); sheet(g, "Victory", 330, true); float m = (X0 + X1) / 2; rays(g, m, Y0 + 80); icon(g, "land", m, Y0 + 78, 78); g.text("Territory conquered", m, Y0 + 138, 23, INK, Gfx.CENTER, Gfx.TITLE, 0); read("Territory conquered", X0 + 20, Y0 + 116, X1 - 20, Y0 + 144); g.text(u != null ? "New in town: " + u : Progress.rank((int) war[4]) + " of " + war[4] + " lands", m, Y0 + 160, 15.5f, 0xff3f7a22, Gfx.CENTER, Gfx.BOLD, 0);
        String[] nm = {"Marched", "Fallen", "Food eaten", "Spoils"}, ic = {"army", "sword", "food", "gold"}; float cw = (X1 - X0 - 28) / 4; for (int i = 0; i < 4; i++) { float x = X0 + 14 + cw * (i + .5f), in = World.smooth(panelT * 2 - i * .3f); icon(g, ic[i], x, Y0 + 196, 32 * in + .1f); g.text((i == 3 ? "+" : "") + Progress.num(war[i]), x, Y0 + 230, 18, i == 1 ? 0xffa0392a : INK, Gfx.CENTER, Gfx.BOLD, 0); g.text(nm[i], x, Y0 + 246, 12.5f, INK2, Gfx.CENTER, Gfx.BOLD, 0); }
        button(g, "collect", "Onward", "green", m - 85, Y1 - 64, m + 85, Y1 - 18, null, () -> { track = null; panel = NONE; for (Object[] l : Progress.LANDMARK) if ((Integer) l[2] == war[4]) { float[] c = world.site.get((String) l[1]); world.focus(c[0], c[1] - 40, world.maxZoom() * .46f); world.burst(c[0], c[1] - 80, 36, 0xffc94a); world.dust(c[0], c[1], 14); return; } world.focus(world.site.get("townhall")[0], world.site.get("townhall")[1], world.maxZoom() * .385f); });
    }
}
