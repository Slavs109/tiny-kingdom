package com.slavs109.tinykingdom;

import java.util.List;
import java.util.Random;

/** The paper theatre: plays a Battle turn by turn. Tap as the ring closes to strike harder or block. */
final class Stage {
    static final int OPEN = 0, CHOOSE = 1, AIM = 2, ACT = 3, FOE = 4, BOW = 5, DONE = 6;
    static final float LEN = 1.45f, HIT = .78f, LATE = .11f;

    final Battle b; private final World world; private final Platform os; private final Ui ui; private final Puppet dolls; private final Random rnd = new Random(3);
    int phase = OPEN, who, cmd, target; float t, time; boolean auto; private float speed = 1, tap = -1, curtain = 1, shake, noteT; private double timing = 1; private boolean struck; private int foeAim = -1; private String note = ""; private int noteColor;
    private List<Battle.Blow> blows;
    private final float[][] fx = new float[60][]; private final String[] fxText = new String[60], fxKind = new String[60];
    private final float[] flash = new float[8], shownHp = new float[8];
    float vw, vh; private float ground, unit;

    Stage(Battle b, World world, Platform os, Ui ui) { this.b = b; this.world = world; this.os = os; this.ui = ui; dolls = world.dolls; prepare(os, world, country(b.land)); java.util.Arrays.fill(shownHp, 1); }
    private void sound(String s, float v) { os.sound(s, v * world.sfx); }

    // ------------------------------------------------------------------ flow
    void update(float dt) {
        dt *= speed * (auto ? 1.7f : 1); time += dt; t += dt; shake = Math.max(0, shake - dt * 3); noteT -= dt;
        for (int i = 0; i < 8; i++) { flash[i] = Math.max(0, flash[i] - dt * 3); Battle.Squad s = squad(i); if (s != null) { float v = (float) (s.hp / s.full()); shownHp[i] += (v - shownHp[i]) * Math.min(1, dt * 7); } }
        for (int i = 0; i < fx.length; i++) if (fx[i] != null) { float[] f = fx[i]; f[4] -= dt; if (f[4] <= 0) { fx[i] = null; continue; } f[0] += f[2] * dt; f[1] += f[3] * dt; f[3] += f[6] * dt; f[7] += f[8] * dt; }
        curtain += ((phase == DONE || phase == BOW && t > 1.7f ? 1 : 0) - curtain) * Math.min(1, dt * 4.5f);
        switch (phase) {
            case OPEN: if (t > 1.15f) turn(0); break;
            case CHOOSE: if (auto && t > .16f) { int[] o = b.suggest(who); command(o[0], o[1]); } break;
            case ACT: case FOE:
                if (!struck && t >= HIT + LATE) land(); if (t >= LEN) next(); break;
            case BOW: if (b.won() && (int) ((t - dt) * 7) != (int) (t * 7) && t < 1.9f) confetti(rnd.nextFloat() * vw, vh * .15f, 6); if (t > 2.4f) { phase = DONE; t = 0; } break;
            default:
        }
    }
    private void go(int p) { phase = p; t = 0; tap = -1; timing = 1; struck = false; blows = null; }
    private void turn(int i) { while (i < b.us.length && !b.us[i].alive()) i++; if (b.over()) { finish(); return; } if (i >= b.us.length) { foe(0); return; } who = i; go(CHOOSE); }
    private void foe(int i) { while (i < b.them.length && !b.them[i].alive()) i++; if (b.over()) { finish(); return; } if (i >= b.them.length) { b.nextRound(); if (b.over()) { finish(); return; } say("Round " + b.round, 0xffffffff); turn(0); return; } who = i; foeAim = b.foeTarget(i); go(FOE); if (b.sweeps(i)) say(b.them[i].name + " strikes everyone!", 0xffffb3a6); }
    private void next() { if (phase == ACT) turn(who + 1); else foe(who + 1); }
    private void finish() { go(BOW); say(b.won() ? "Victory!" : b.fled ? "Retreat!" : "Defeated...", b.won() ? 0xffffdc6b : 0xffd8d8ff); if (b.won()) sound("achievement", .7f); else sound("defeat", .8f); }
    void command(int c, int aim) {
        if (phase != CHOOSE || !b.can(who, c)) return; cmd = c; int alive = 0; for (Battle.Squad s : b.them) if (s.alive()) alive++;
        if (b.needsTarget(who, c) && aim < 0 && alive > 1) { phase = AIM; t = 0; return; } aim(aim < 0 ? b.firstFoe() : aim);
    }
    void aim(int i) { target = i; int c = cmd; go(ACT); cmd = c; if (c == Battle.GUARD || c == Battle.RALLY || c == Battle.SPECIAL && b.us[who].kind == Battle.SPEAR) sound(c == Battle.RALLY ? "recruit" : "open", .6f); else sound(b.us[who].kind == Battle.BOW ? "open" : "march", .5f); }
    boolean timed() { return phase == FOE || phase == ACT && (cmd == Battle.ATTACK || cmd == Battle.SPECIAL && b.us[who].kind != Battle.SPEAR); }
    /** A tap anywhere while a blow is on its way. */
    void tap() { if (timed() && tap < 0 && !struck && t > .22f) { tap = t; float e = Math.abs(t - HIT); boolean foe = phase == FOE; if (e < .085f) { timing = foe ? .65 : 1.3; say(foe ? "Perfect block!" : "Perfect!", 0xffffdc6b); sound("coin", .8f); } else if (e < .19f) { timing = foe ? .82 : 1.15; say(foe ? "Blocked!" : "Good!", 0xffb9f0a0); sound("tap", .8f); } else { say("Too soon", 0xffd8d8ff); } os.haptic(1); } }
    void flee() { if (phase == CHOOSE || phase == AIM) { b.fled = true; finish(); } }
    /** Ends the show at once; the rules play out the rest. */
    void skip() { b.finish(); phase = DONE; }
    private void land() {
        struck = true; blows = phase == ACT ? b.order(who, cmd, target, timing) : b.foeActs(who, foeAim, timing); int side = phase == ACT ? 4 : 0; Battle.Squad[] line = phase == ACT ? b.them : b.us;
        if (blows.isEmpty()) { if (phase == ACT) { boolean heal = cmd == Battle.RALLY; for (int i = 0; i < b.us.length; i++) if (b.us[i].alive() && (heal || cmd == Battle.SPECIAL || i == who)) pop(heal ? "i_heart" : "i_shield", heal ? "" : "", x(i), y(i) - 96 * unit, 0, -30, .9f, 34); say(heal ? "Rally!" : cmd == Battle.GUARD ? "On guard" : "Shield wall!", 0xffffffff); } return; }
        for (Battle.Blow q : blows) for (int i = 0; i < line.length; i++) if (line[i] == q.on) { int n = side + i; float X = x(n), Y = y(n) - 52 * unit * size(n); flash[n] = 1; pop("boom", "" + q.damage, X, Y, 0, -18, .75f, 1.0f + (q.edge > 1 ? .3f : 0)); if (q.edge > 1) pop(null, "Strong!", X, Y - 44, 0, -26, .9f, 15); if (q.edge < 1) pop(null, "Weak", X, Y - 40, 0, -20, .9f, 13); confetti(X, Y, 7); for (int m = 0; m < Math.min(3, q.fell); m++) fall(line[i].look, X + (m - 1) * 16, y(n), side == 4 ? 1 : -1, size(n)); }
        shake = 1; sound(who < line.length && phase == ACT && b.us[who].kind == Battle.BOW ? "wood" : "sword" + (1 + rnd.nextInt(3)), .8f); os.haptic(timing > 1.2 || timing < .7 ? 2 : 1);
    }
    private void say(String s, int color) { note = s; noteColor = color; noteT = 1.1f; }
    private int free() { for (int i = 0; i < fx.length; i++) if (fx[i] == null) return i; return 0; }
    /** x, y, vx, vy, life, full life, gravity, angle, spin, size */
    private void pop(String sprite, String text, float x, float y, float vx, float vy, float life, float size) { int i = free(); fx[i] = new float[] {x, y, vx, vy, life, life, 0, 0, 0, size}; fxText[i] = text; fxKind[i] = sprite; }
    private void confetti(float x, float y, int n) { for (int k = 0; k < n; k++) { int i = free(); float a = rnd.nextFloat() * 6.28f, v = 60 + rnd.nextFloat() * 130; fx[i] = new float[] {x, y, (float) Math.cos(a) * v, (float) Math.sin(a) * v - 70, 1.2f, 1.2f, 260, rnd.nextFloat() * 360, 300 + rnd.nextFloat() * 500, rnd.nextInt(5)}; fxText[i] = ""; fxKind[i] = "#"; } }
    private void fall(String look, float x, float y, float dir, float size) { int i = free(); fx[i] = new float[] {x, y, dir * 46, -120, .95f, .95f, 330, 0, dir * 190, size}; fxText[i] = look; fxKind[i] = "@"; }

    // ------------------------------------------------------------------ places: 0-3 ours, 4-7 theirs
    private Battle.Squad squad(int n) { Battle.Squad[] l = n < 4 ? b.us : b.them; int i = n % 4; return i < l.length ? l[i] : null; }
    private float size(int n) { Battle.Squad s = squad(n); return s != null && s.boss ? 1.65f : 1; }
    private float x(int n) { int i = n % 4, c = (n < 4 ? b.us : b.them).length; boolean wide = vw > vh; float in = wide ? vw * .14f : vw * .10f, off = wide ? (c == 1 ? .10f : .20f - i * .30f / (c + 1)) * vw : (c == 1 ? .5f : i % 2 == 0 ? .30f : .80f) * vw * .30f; return n < 4 ? in + off : vw - in - off; }
    private float y(int n) { int c = (n < 4 ? b.us : b.them).length; float first = ground + (vw > vh ? 24 : 22), last = vh - ui.inB - (vw > vh ? 164 : 262); return c == 1 ? (first + last) / 2 : first + (last - first) * (n % 4) / (c - 1); }

    // ------------------------------------------------------------------ drawing, in dp
    void draw(Gfx g, float w, float h, float top, float bottom) {
        vw = w; vh = h; boolean wide = w > h; ground = wide ? h * .40f : Math.min(h * .48f, h - ui.inB - 420); unit = wide ? .66f : World.clamp(w / 411, .8f, 1.5f) * .66f; float k = shake > 0 ? Puppet.sin(time * 60) * shake * 3 : 0;
        g.push(); g.move(k, 0); scene(g, w, h, ground, time, world, country(b.land), 0); int[] ord = {0, 4, 1, 5, 2, 6, 3, 7}; for (int n : ord) if (n % 4 != actor() || n / 4 != (phase == FOE ? 1 : 0) || phase != ACT && phase != FOE) group(g, n); if (phase == ACT || phase == FOE) group(g, phase == FOE ? 4 + who : who);
        for (int n : ord) meter(g, n); effects(g); g.pop(); curtains(g, w, h, curtain); hud(g, top, bottom);
    }
    private int actor() { return who; }
    /** Which country a battle is fought in: five lands to each, following the story. */
    static String country(int land) { return new String[] {"hills", "marsh", "snow", "forest", "coast", "ink"}[(land - 1) / 5 % 6]; }
    /** Asks for the painted scenery early, so it is there when the curtain opens. */
    static void prepare(Platform os, World world, String place) { if (!place.equals("hills")) os.ready("bio_" + place); os.ready("stage"); os.ready("cast"); }
    static void scene(Gfx g, float w, float h, float ground, float time, World world, String place, float dark) {
        Platform os = world.os; float z = Math.max(Math.max(.42f, w / 1440 * 1.1f), w > h ? 0 : ground / 900); boolean hills = place.equals("hills"), ink = place.equals("ink"), room = place.equals("hall") || place.equals("library_in") || place.equals("inn"); if (!os.ready("stage")) return;
        if (room) { g.rect(0, 0, w, h, 0xffc9a7d8); Sprite s = world.s(place); if (os.ready(s.page)) { float q = Math.max(ground / s.h, w / s.w); g.part(s, 0, 0, s.w, s.h, w / 2 - s.w * q / 2, ground - s.h * q, w / 2 + s.w * q / 2, ground, 1); } }
        else {
            int a = 0xff7fd3f2, b = 0xffe4f7ff; switch (place) { case "forest": a = 0xff8fd8d2; b = 0xfff0fbe0; break; case "marsh": a = 0xffa9b9d6; b = 0xfff3e9d2; break; case "snow": a = 0xff9cc4ee; b = 0xfff4f8ff; break; case "coast": a = 0xff5cc2f2; b = 0xfffff3d6; break; case "ink": a = 0xff4c3f78; b = 0xffb493c9; break; default: }
            g.gradient(0, 0, w, h, World.mix(a, 0xff27325f, dark), World.mix(b, 0xff6c78b8, dark)); if (dark > .4f || ink) for (int i = 0; i < 26; i++) g.circle((i * 97.3f + 31) % w, (i * 53.7f) % (ground * .7f), 1.4f + .8f * Math.abs(Puppet.sin(time * 1.4f + i)), (int) (200 * Math.max(dark, ink ? .6f : 0)) << 24 | 0xfff6d8);
            boolean moon = dark > .5f || ink; g.sprite(world.s(moon ? "moon" : "sun"), w * (hills ? .5f : .72f), ground - 250 * z * (hills ? 1.5f : 1.75f), moon ? .62f : (.42f * z / .42f) * (1 + .012f * Puppet.sin(time * 2)), 1, false);
            if (!ink) for (int i = 0; i < 4; i++) { float x = (time * (5 + i * 2) + i * 190) % (w + 260) - 130; g.sprite(world.s("cloud" + i % 3), x, ground - (210 + i * 34) * z * 1.6f, .8f, 1, false); }
            if (hills) { tile(g, world.s("hills1"), w, ground - 6, z, time * 2); tile(g, world.s("hills2"), w, ground + 2, z, 200 + time * 3.2f); tile(g, world.s("hills3"), w, ground + 14, z, 90 + time * 5); }
            else if (os.ready("bio_" + place)) { float sway = Puppet.sin(time * .25f); tile(g, world.s(place + "1"), w, ground - 30, z * 1.1f, 60 + 6 * sway); tile(g, world.s(place + "2"), w, ground - 10, z * 1.1f, 240 + 11 * sway); tile(g, world.s(place + "3"), w, ground + 10, z * 1.1f, 120 + 17 * sway); }
            if (place.equals("snow")) for (int i = 0; i < 34; i++) { float u = (time * (.10f + i % 4 * .02f) + i * .618f) % 1; g.circle((i * 61.7f + 22 * Puppet.sin(time + i)) % w, u * ground, 1.8f + i % 3, 0xf0ffffff); } if (place.equals("forest")) for (int i = 0; i < 9; i++) { float u = (time * .07f + i * .618f) % 1; g.push(); g.move((i * 83.1f + 40 * Puppet.sin(time * .8f + i)) % w, u * ground); g.turn(time * 60 + i * 40); g.rect(-4, -2.2f, 4, 2.2f, i % 2 == 0 ? 0xffb5e07a : 0xffffd24a); g.pop(); }
        }
        if (dark > .02f) g.rect(0, 0, w, h, (int) (dark * 96) << 24 | 0x1c2560);
        Sprite f = world.s("boards"); float bw = Math.max(w * 1.25f, 520), bh = h - ground + 40; g.part(f, 0, 0, f.w, f.h, w / 2 - bw / 2, ground - 8, w / 2 + bw / 2, ground - 8 + bh, 1); g.rect(0, ground - 11, w, ground - 7, 0xffffffff); g.rect(0, ground - 8, w, ground - 5, Ui.EDGE); if (dark > .02f) g.rect(0, ground - 8, w, h, (int) (dark * 60) << 24 | 0x1c2560);
    }
    static void tile(Gfx g, Sprite s, float w, float y, float z, float shift) { float W = s.w * z, x = -(shift % W); while (x < w) { g.part(s, 0, 0, s.w, s.h, x, y - s.h * z, x + W + .6f, y, 1); x += W; } }
    static void curtains(Gfx g, World world, float w, float h, float c, float time) {
        Sprite s = world.s("curtain"); float cw = w * .5f + 14, edge = Math.min(34, w * .06f), x = -cw + edge + (cw - edge + 6) * Puppet.ease(c), sway = Puppet.sin(time * 1.3f) * 2; g.part(s, 0, 0, s.w, s.h, x, -12, x + cw + sway, h + 14, 1); g.push(); g.move(w, 0); g.scale(-1, 1); g.part(s, 0, 0, s.w, s.h, x, -12, x + cw + sway, h + 14, 1); g.pop();
    }
    private void curtains(Gfx g, float w, float h, float c) { curtains(g, world, w, h, c, time); }

    private void group(Gfx g, int n) {
        Battle.Squad s = squad(n); if (s == null || !s.alive() && !(struck && t < HIT + LATE + .05f)) return; boolean ours = n < 4, acting = (phase == ACT && ours || phase == FOE && !ours) && n % 4 == who; float X = x(n), Y = y(n), dir = ours ? 1 : -1, u = t / LEN, z = unit * size(n); int show = s.boss ? 1 : s.start <= 4 ? s.men : Math.max(1, (int) Math.ceil(4.0 * s.men / s.start)); show = Math.min(show, s.kind == Battle.HORSE ? 2 : 4);
        boolean melee = acting && (phase == FOE ? s.kind != Battle.BOW : cmd == Battle.ATTACK && s.kind != Battle.BOW || cmd == Battle.SPECIAL && s.kind == Battle.HORSE), shoot = acting && !melee && s.kind == Battle.BOW && (phase == FOE || cmd == Battle.ATTACK || cmd == Battle.SPECIAL); float run = 0; int aimed = ours ? 4 + target : Math.max(0, foeAim);
        if (melee) { float a = Puppet.ease(t / (HIT * .66f)), z2 = Puppet.ease((t - HIT - .22f) / (LEN - HIT - .24f)); run = a * (1 - z2); X += (x(aimed) - dir * (s.kind == Battle.HORSE ? 74 : 46) * unit * (.5f + size(aimed) * .5f) - X) * run; Y += (y(aimed) + 3 - Y) * run; }
        boolean pick = phase == CHOOSE && ours && n == who; if (pick) { float q = 1 + .06f * Puppet.sin(time * 5); oval(g, X, Y + 3, 46 * z * q, 14 * z * q, 0x90ffdc6b); } oval(g, X, Y + 2, 38 * z, 10 * z, 0x2a402838);
        for (int i = show - 1; i >= 0; i--) {
            float gx = X + (show == 1 ? 0 : (i % 2 == 0 ? -1 : 1) * (s.kind == Battle.HORSE ? 26 : 17) * unit - dir * (i / 2) * 9), gy = Y + (i < 2 ? 4 : -13) * unit, seed = i * 1.7f + n; Puppet.Pose p; float face = dir;
            if (phase == BOW && (b.won() && ours)) p = dolls.cheer(time, seed); else if (melee) { if (t < HIT * .66f) p = dolls.walk(time, seed, t * 17, 1); else if (t > HIT + .24f) { p = dolls.walk(time, seed, t * 17, World.clamp((LEN - t) * 9, 0, 1)); face = -dir * World.clamp(t < LEN - .13f ? (t - HIT - .24f) * 12 - 1 : (LEN - t) * 15 - 1, -1, 1); } else p = dolls.strike(time, seed, World.clamp((t - HIT * .66f) / (HIT * .34f + .24f), 0, 1)); }
            else if (shoot) { p = dolls.rest(time, seed); float q = World.clamp(t / HIT, 0, 1.4f); p.thrust = q < .62f ? .01f + q : .4f; p.arm2 = q < .62f ? 1.2f - q * 1.1f : 1.3f; p.lean = q < .62f ? -.1f * q : .06f; }
            else if (acting && !struck && t > .1f) { p = dolls.cheer(time, seed); p.lift *= .5f; } else p = dolls.rest(time, seed);
            if (flash[n] > 0) { p.lean = -.32f * flash[n] * 1; gx -= dir * 9 * flash[n]; } if (s.guard && !acting) { p.arm2 = 1.1f; p.stretch *= .96f; }
            dolls.draw(g, s.look, p, gx, gy, z, face, 1);
        }
        if (shoot && t > HIT * .62f && t < HIT + .03f) { float q = (t - HIT * .62f) / (HIT * .38f); boolean many = ours && cmd == Battle.SPECIAL || !ours && b.sweeps(who); Battle.Squad[] line = ours ? b.them : b.us; for (int i = 0; i < line.length; i++) { int at = (ours ? 4 : 0) + i; if (!line[i].alive() || !many && at != aimed) continue; for (int a = 0; a < 3; a++) { float qq = World.clamp(q * 1.12f - a * .06f, 0, 1), sx = X + dir * 24 * z, sy = Y - 46 * z, ex = x(at), ey = y(at) - 46 * unit * size(at), H = many ? 130 : 46; float px = sx + (ex - sx) * qq, py = sy + (ey - sy) * qq - H * 4 * qq * (1 - qq) * .8f - a * 7, slope = (ey - sy) - H * 3.2f * (1 - 2 * qq); g.push(); g.move(px, py); g.turn((float) Math.toDegrees(Math.atan2(slope, ex - sx))); g.sprite(world.s("arrow"), 0, 0, .62f, 1, false); g.pop(); } } }
    }
    private static void oval(Gfx g, float x, float y, float a, float b, int c) { g.push(); g.move(x, y); g.scale(1, b / a); g.circle(0, 0, a, c); g.pop(); }
    private void meter(Gfx g, int n) {
        Battle.Squad s = squad(n); if (s == null || !s.alive() || phase == OPEN || phase >= BOW) return; float X = x(n), Y = y(n) + 13, bw = s.boss ? 62 : 46; ui.bar(g, X - bw / 2, Y, X + bw / 2, Y + 9, shownHp[n], n < 4 ? 0xff5ccb5a : 0xffef5d6c); String c = s.boss ? s.name : "" + s.men; float cw = g.width(c, 13, Gfx.TITLE) + (s.boss ? 10 : 24); g.round(X - cw / 2 - 1.5f, Y - 17.5f, X + cw / 2 + 1.5f, Y - 1, 8, 0xffffffff); g.round(X - cw / 2, Y - 16, X + cw / 2, Y - 2, 7, n < 4 ? 0xff3f7fd6 : 0xffb04a5f); if (!s.boss) ui.icon(g, new String[] {"spear", "bow", "horse"}[s.kind], X - cw / 2 + 9, Y - 9.5f, 15); g.text(c, s.boss ? X : X + 7, Y - 4.6f, 12.5f, Ui.CREAM, Gfx.CENTER, Gfx.TITLE, 0); if (s.guard) ui.icon(g, "shield", X + bw / 2 + 11, Y + 3, 20);
        ui.read((s.boss ? s.name : s.men + " " + s.name) + (s.guard ? ", on guard" : ""), X - 30, Y - 18, X + 30, Y + 12);
    }
    private static final int[] PAPER = {0xffe2483d, 0xffffc83a, 0xff3f7fd6, 0xff4fae4d, 0xffffffff};
    private void effects(Gfx g) {
        for (int i = 0; i < fx.length; i++) { float[] f = fx[i]; if (f == null) continue; float a = Math.min(1, f[4] / f[5] * 3), in = Puppet.spring(Math.min(1, (f[5] - f[4]) * 5));
            if ("#".equals(fxKind[i])) { g.push(); g.move(f[0], f[1]); g.turn(f[7] * .6f); g.scale(1, Puppet.sin(f[7] * .06f)); g.rect(-4, -3, 4, 3, World.fade(PAPER[(int) f[9]], a)); g.pop(); }
            else if ("@".equals(fxKind[i])) { g.push(); g.move(f[0], f[1] - 30 * unit); g.turn(f[7]); Puppet.Pose p = dolls.rest(0, 0); p.arm = 2.2f; p.arm2 = 2; p.legs = .4f; dolls.draw(g, fxText[i], p, 0, 30 * unit, unit * f[9], f[2] > 0 ? -1 : 1, a); g.pop(); }
            else if (fxKind[i] == null) g.text(fxText[i], f[0], f[1], f[9], World.fade(0xffffffff, a), Gfx.CENTER, Gfx.TITLE, World.fade(Ui.EDGE, a));
            else if (fxKind[i].startsWith("i_")) ui.icon(g, fxKind[i].substring(2), f[0], f[1], f[9] * in);
            else { g.push(); g.move(f[0], f[1]); g.scale(in, in); g.turn(8 * (1 - in)); g.sprite(world.s("boom"), 0, 0, .74f * f[9], a, false); g.text(fxText[i], 0, 8, 23 * Math.min(1.25f, f[9]), World.fade(0xffffffff, a), Gfx.CENTER, Gfx.TITLE, World.fade(Ui.EDGE, a)); g.pop(); } }
        if (timed() && !struck && t > .2f && tap < 0 && !auto) { int n = phase == FOE ? Math.max(0, foeAim) : 4 + target; float X = x(n), Y = y(n) - 48 * unit * size(n), q = World.clamp((HIT - t) / (HIT - .2f), 0, 1), r = 25 + 62 * q; ring(g, X, Y, 25, 5, 0xffffffff); ring(g, X, Y, 25, 2.4f, 0xffe2483d); ring(g, X, Y, r, 6, 0xffffffff); ring(g, X, Y, r, 3.2f, q < .16f ? 0xff4fae4d : 0xff3f7fd6); }
    }
    static void ring(Gfx g, float x, float y, float r, float w, int c) { float px = x + r, py = y; for (int i = 1; i <= 30; i++) { float a = 6.2832f * i / 30, nx = x + r * (float) Math.cos(a), ny = y + r * Puppet.sin(a); g.line(px, py, nx, ny, w, c); px = nx; py = ny; } }

    private void hud(Gfx g, float top, float bottom) {
        float w = vw, h = vh; boolean wide = w > h; Sprite v = world.s("valance"); if (!wide) { float vh_ = 74 + top; g.part(v, 0, 0, v.w, v.h, -8, -vh_ * .30f, w + 8, vh_ * .82f, 1); }
        if (phase == OPEN || phase == BOW || phase == DONE) { if (phase != DONE && t > .15f) { float z = Puppet.spring(Math.min(1, (t - .15f) * 2)); g.push(); g.move(w / 2, h * .34f); g.scale(z, z); ui.ribbon(g, phase == OPEN ? "Battle for land " + (b.land + 1) : note, 0, 0); g.pop(); ui.read(phase == OPEN ? "Battle for land " + (b.land + 1) : note, w / 2 - 100, h * .34f - 20, w / 2 + 100, h * .34f + 20); } return; }
        float ty = top + (wide ? 18 : 74); g.round(w / 2 - 42, ty - 14, w / 2 + 42, ty + 9, 11, 0xffffffff); g.round(w / 2 - 40, ty - 12, w / 2 + 40, ty + 7, 9, Ui.EDGE); g.text("Round " + b.round, w / 2, ty + 2.6f, 14, Ui.CREAM, Gfx.CENTER, Gfx.TITLE, 0);
        if (noteT > 0) { float z = Puppet.spring(Math.min(1, (1.1f - noteT) * 4)); g.push(); g.move(w / 2, ground - (wide ? 118 : 172)); g.scale(z, z); g.text(note, 0, 0, ui.fit(g, note, 28, w - 40, Gfx.TITLE), World.fade(noteColor, Math.min(1, noteT * 4)), Gfx.CENTER, Gfx.TITLE, World.fade(Ui.EDGE, Math.min(1, noteT * 4))); g.pop(); }
        float ph = wide ? 92 : 176, L = Math.max(ui.inL + 10, w / 2 - (wide ? 330 : 195)), R = w - Math.max(ui.inR + 10, w / 2 - (wide ? 330 : 195)), B = h - bottom - 10, T = B - ph; ui.nine(g, "panel", L, T, R, B, 26, 1);
        // courage stars, spent on specials
        float sx = L + 26, sy = T - 11; g.round(L + 8, sy - 15, L + 8 + 122, sy + 13, 13, 0xffffffff); g.round(L + 10, sy - 13, L + 128, sy + 11, 11, Ui.EDGE); for (int i = 0; i < Battle.MAX_SPIRIT; i++) { if (i < b.spirit) ui.icon(g, "star", sx + i * 21, sy - 1, 19); else g.circle(sx + i * 21, sy - 1, 5, 0x50ffffff); } ui.read("Courage " + b.spirit + " of " + Battle.MAX_SPIRIT, L + 8, sy - 15, L + 130, sy + 13);
        ui.button(g, "auto_battle", auto ? "Auto: on" : "Auto", auto ? "green" : "blue", R - 86, sy - 24, R - 6, sy + 15, auto ? "Auto battle, on" : "Auto battle", () -> auto = !auto); ui.button(g, "flee", "Flee", "gray", R - 160, sy - 24, R - 92, sy + 15, "Retreat from battle", this::flee);
        boolean mine = phase == CHOOSE || phase == AIM; if (!mine) { String s = phase == FOE ? (auto ? b.them[who].name + " attack!" : "Tap when the ring closes to block!") : timed() && !auto ? "Tap when the ring closes to hit harder!" : b.us[who].name + "!"; g.text(s, w / 2, (T + B) / 2 + 6, ui.fit(g, s, 19, R - L - 40, Gfx.TITLE), Ui.INK, Gfx.CENTER, Gfx.TITLE, 0); ui.read(s, L, T, R, B); return; }
        Battle.Squad s = b.us[who]; if (phase == AIM) {
            g.text("Choose a target", w / 2, T + (wide ? 32 : 58), 22, Ui.INK, Gfx.CENTER, Gfx.TITLE, 0); ui.button(g, "aim_back", "Back", "gray", w / 2 - 60, B - (wide ? 52 : 74), w / 2 + 60, B - (wide ? 10 : 28), null, () -> { phase = CHOOSE; t = 0; });
            for (int i = 0; i < b.them.length; i++) if (b.them[i].alive()) { final int n = i; float X = x(4 + i), Y = y(4 + i), e = (float) Battle.edge(s.kind, b.them[i].kind), bob = 5 * Math.abs(Puppet.sin(time * 5)), ay = Y - 108 * unit * size(4 + i) - bob; int c = e > 1 ? 0xff4fae4d : e < 1 ? 0xffe2483d : 0xffffc83a; g.circle(X, ay, 15, 0xffffffff); g.circle(X, ay, 12.5f, c); g.line(X - 5, ay - 2, X, ay + 4, 3.4f, 0xffffffff); g.line(X + 5, ay - 2, X, ay + 4, 3.4f, 0xffffffff); if (e != 1) g.text(e > 1 ? "Strong" : "Weak", X, ay - 19, 13, 0xffffffff, Gfx.CENTER, Gfx.TITLE, Ui.EDGE); ui.hit("target_" + i, "Target " + b.them[i].name, X - 42, Y - 92, X + 42, Y + 24, () -> aim(n)); ui.drawing.get(ui.drawing.size() - 1).b = Math.min(Y + 24, i + 1 < b.them.length && Math.abs(x(5 + i) - X) < 60 ? y(5 + i) - 40 : Y + 24); } return; }
        String who_ = s.men + " " + s.name + ", your orders?"; if (wide) { g.text(who_, L + 22, T + 26, 16, Ui.INK, Gfx.LEFT, Gfx.TITLE, 0); } else { ui.face(g, s.look, L + 38, T + 37, 44); g.text(who_, L + 70, T + 34, ui.fit(g, who_, 18, R - L - 90, Gfx.TITLE), Ui.INK, Gfx.LEFT, Gfx.TITLE, 0); g.text(new String[] {"Strong against horses", "Strong against spears", "Strong against bows"}[s.kind], L + 70, T + 52, 13.5f, Ui.INK2, Gfx.LEFT, Gfx.BOLD, 0); }
        String[] nm = {"Attack", Battle.SPECIAL_NAME[s.kind], "Guard", "Rally"}, col = {"red", "purple", "blue", "green"}; int[] cost = {0, Battle.SPECIAL_COST[s.kind], 0, Battle.RALLY_COST}; for (int i = 0; i < 4; i++) { final int c = i; float cw = (R - L - 32) / (wide ? 4 : 2), l = L + 16 + (wide ? i : i % 2) * cw, tp = wide ? T + 36 : T + 66 + i / 2 * 51; boolean ok = b.can(who, i); ui.button(g, "cmd_" + i, nm[i] + (cost[i] > 0 ? "    " : ""), ok ? col[i] : "gray", l + 3, tp, l + cw - 3, tp + 45, nm[i] + (cost[i] > 0 ? ", costs " + cost[i] + " courage" : ""), () -> { if (b.can(who, c)) command(c, -1); else { say("Not enough courage", 0xffffb3a6); sound("error", .6f); } }); if (cost[i] > 0) { ui.icon(g, "star", l + cw - 30, tp + 20, 19); g.text("" + cost[i], l + cw - 17, tp + 26, 15, Ui.CREAM, Gfx.CENTER, Gfx.TITLE, 0xd046303c); } }
    }
}
