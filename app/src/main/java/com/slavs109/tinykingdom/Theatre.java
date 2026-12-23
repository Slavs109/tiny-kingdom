package com.slavs109.tinykingdom;

import java.util.ArrayList;
import java.util.List;

/** Plays a tale on the paper stage: puppets walk on, speak in bubbles, and wait for the reader. */
final class Theatre {
    private static final class Actor { String look; float x, tx, face = 1, step, gait, moodT; String mood = ""; boolean leaving; }
    private static final class Prop { Sprite s; float x, up; }
    final Story.Tale tale; final Story story; final boolean replay; private final World world; private final Platform os; private final Ui ui; private final Kingdom k;
    boolean done; int pick; private int at = -1; private float t, typed, hold = .9f, curtain = 1, shake, flash, dark; private boolean night, closing; private Story.Line line; private final List<Story.Line> choices = new ArrayList<>(); private String chosen = "";
    private final List<Actor> cast = new ArrayList<>(); private final List<Prop> props = new ArrayList<>(); private final float[][] bits = new float[70][];
    private float vw = 400, vh = 800, ground, unit = 1; private final java.util.Random rnd = new java.util.Random(5);

    Theatre(Story.Tale tale, Story story, boolean replay, Kingdom k, World world, Platform os, Ui ui) { this.tale = tale; this.story = story; this.replay = replay; this.k = k; this.world = world; this.os = os; this.ui = ui; }
    private Actor actor(String look) { for (Actor a : cast) if (a.look.equals(look) && !a.leaving) return a; return null; }
    boolean choosing() { return !choices.isEmpty(); }
    /** Longest wait between lines is short, so tapping always feels heard. */
    void tap() { if (closing || line == null || choosing()) return; if (typed < line.text.length()) typed = line.text.length(); else { line = null; hold = 0; } }
    /** Jumps to the next decision, or to the end. */
    void skip() { if (choosing() || closing) return; line = null; for (int guard = 0; guard < 500 && !choosing() && !closing; guard++) step(true); }
    void choose(int i) { if (i >= choices.size() || !replay && !Story.affordable(choices.get(i).who, k)) return; pick = i + 1; chosen = choices.get(i).text; choices.clear(); hold = .25f; os.sound("coin", .5f * world.sfx); }

    void update(float dt) {
        t += dt; hold -= dt; typed += dt * 46; shake = Math.max(0, shake - dt * 1.4f); flash = Math.max(0, flash - dt * 2); curtain += ((closing ? 1 : 0) - curtain) * Math.min(1, dt * 4.5f); dark += ((night ? 1 : 0) - dark) * Math.min(1, dt * 2.5f); if (closing && curtain > .97f) done = true;
        for (int i = cast.size() - 1; i >= 0; i--) { Actor a = cast.get(i); float d = a.tx - a.x, m = 46 * dt; boolean go = Math.abs(d) > .4f; a.gait += ((go ? 1 : 0) - a.gait) * Math.min(1, dt * 9); if (go) { a.x += Math.signum(d) * Math.min(Math.abs(d), m); a.step += dt * 11; a.face += World.clamp(Math.signum(d) - a.face, -dt * 9, dt * 9); } else { if (a.leaving) { cast.remove(i); continue; } float want = facing(a); a.face += World.clamp(want - a.face, -dt * 7, dt * 7); } a.moodT -= dt; }
        for (Prop p : props) p.up = Math.min(1, p.up + dt * 1.8f); for (int i = 0; i < bits.length; i++) if (bits[i] != null) { float[] b = bits[i]; b[4] -= dt; if (b[4] <= 0) { bits[i] = null; continue; } b[0] += b[2] * dt; b[1] += b[3] * dt; b[3] += 150 * dt; b[5] += dt * 400; }
        for (int guard = 0; guard < 40 && line == null && hold <= 0 && !choosing() && !closing; guard++) step(false);
    }
    /** Everyone looks at whoever is speaking; the speaker looks at the others. */
    private float facing(Actor a) { Actor s = line != null && line.op == 's' ? actor(line.who) : null; float to = s != null && s != a ? s.x : others(a); return to >= a.x ? 1 : -1; }
    private float others(Actor a) { float n = 0, v = 0; for (Actor b : cast) if (b != a && !b.leaving) { n++; v += b.tx; } return n == 0 ? 50 : v / n; }
    private void step(boolean quick) {
        if (++at >= tale.lines.size()) { closing = true; line = null; return; } Story.Line l = tale.lines.get(at); if (!story.shows(l, pick)) return;
        switch (l.op) {
            case '+': { Actor a = new Actor(); a.look = l.who; a.tx = l.x; a.x = quick ? l.x : l.x < 50 ? -16 : 116; a.face = l.x < 50 ? 1 : -1; cast.add(a); hold = quick ? 0 : .42f; break; }
            case '-': { Actor a = actor(l.who); if (a != null) { a.leaving = true; a.tx = a.x < 50 ? -20 : 120; if (quick) cast.remove(a); } hold = quick ? 0 : .5f; break; }
            case '*': { Actor a = actor(l.who); if (a != null) { a.mood = l.text; a.moodT = l.text.equals("sad") ? 5 : 1.7f; } break; }
            case '%': { Prop p = new Prop(); p.s = world.s(l.who); p.x = l.x; props.add(p); if (!quick) os.sound("open", .4f * world.sfx); break; }
            case '!': effect(l.who, quick); break;
            case '?': choices.add(l); while (at + 1 < tale.lines.size() && tale.lines.get(at + 1).op == '?') choices.add(tale.lines.get(++at)); break;
            default: if (!quick) { line = l; typed = 0; }
        }
    }
    private void effect(String e, boolean quick) {
        if (e.equals("night")) night = true; else if (e.equals("day")) night = false; else if (quick) return; else if (e.equals("shake")) { shake = 1; os.sound("crash", .5f * world.sfx); os.haptic(2); } else if (e.equals("confetti")) { os.sound("achievement", .5f * world.sfx); for (int i = 0; i < bits.length; i++) bits[i] = new float[] {rnd.nextFloat() * vw, vh * .12f + rnd.nextFloat() * 40, rnd.nextFloat() * 80 - 40, rnd.nextFloat() * 40, 1.6f + rnd.nextFloat(), rnd.nextFloat() * 360, i % 5}; } else if (e.startsWith("sound:")) os.sound(e.substring(6), .6f * world.sfx);
    }

    // ------------------------------------------------------------------ drawing, in dp
    private static final int[] PAPER = {0xffe2483d, 0xffffc83a, 0xff3f7fd6, 0xff4fae4d, 0xffffffff};
    void draw(Gfx g, float w, float h, float top, float bottom) {
        vw = w; vh = h; boolean wide = w > h; ground = wide ? h * .74f : h * .655f; unit = wide ? Math.min(1.15f, h / 380) : World.clamp(w / 390, .85f, 1.6f) * 1.24f; float s = shake > 0 ? Puppet.sin(t * 58) * shake * 5 : 0;
        g.push(); g.move(s, 0); Stage.scene(g, w, h, ground, t, world, tale.bg, dark); float y = ground + (wide ? 34 : 62);
        for (Prop p : props) if (p.s != null && os.ready(p.s.page)) { boolean hung = p.s.name.equals("bunting"), low = p.s.name.equals("inkpool") || p.s.name.equals("bigbook"); g.push(); g.move(px(p.x), hung ? ground - 190 * unit : y - (low ? 2 : 14)); g.scale(1, Math.max(.02f, Puppet.spring(p.up))); g.sprite(p.s, 0, 0, unit * (hung ? 1.5f : p.s.name.equals("tale") ? 1.2f : 1.12f), 1, false); g.pop(); }
        for (Actor a : cast) { float X = px(a.x), z = unit * 1.16f, seed = a.look.hashCode() % 17; Puppet.Pose p; if (a.gait > .05f) p = world.dolls.walk(t, seed, a.step, a.gait); else if (a.moodT > 0 && a.mood.equals("cheer")) p = seed % 3 < 1 ? world.dolls.dance(t, seed) : world.dolls.cheer(t, seed); else p = world.dolls.rest(t, seed); if (a.moodT > 0 && a.gait <= .05f) { if (a.mood.equals("sad")) { p.lean = .10f; p.tilt = -.30f; p.arm = .1f; p.stretch *= .97f; } else if (a.mood.equals("shake")) { X += Puppet.sin(t * 46) * 2.6f; p.lift = 9 * Math.max(0, 1 - (1.7f - a.moodT) * 3); p.arm2 = 1.2f; } } boolean talks = line != null && line.op == 's' && line.who.equals(a.look) && typed < line.text.length(); if (talks && a.moodT <= 0 && a.gait <= .05f) { String q = line.text; if (typed < 26 && q.contains("!")) p = world.dolls.hop(t, seed); else if (q.endsWith("?")) p = world.dolls.think(t, seed); else if (q.startsWith("...")) { p.tilt = -.24f; p.lean = .06f; } else if (q.length() > 60 && (int) (t * .8f + seed) % 3 == 0) p = world.dolls.wave(t, seed); } else if (!talks && a.moodT <= 0 && a.gait <= .05f && (int) (t * .45f + seed * 3) % 6 == 0) p = world.dolls.look(t, seed); if (talks) { p.tilt += .07f * Puppet.sin(t * 13); p.stretch *= 1 + .016f * Puppet.sin(t * 17); p.arm2 += .35f * Puppet.sin(t * 5.3f); } g.push(); g.move(X, y + 3); g.scale(1, .28f); g.circle(0, 0, (a.look.equals("knight") ? 44 : 24) * unit, 0x40402838); g.pop(); world.dolls.draw(g, a.look, p, X, y, a.look.equals("knight") ? z * .86f : z, a.face, 1); }
        for (float[] b : bits) if (b != null) { g.push(); g.move(b[0], b[1]); g.turn(b[5] * .6f); g.scale(1, Puppet.sin(b[5] * .05f)); g.rect(-4.5f, -3.2f, 4.5f, 3.2f, PAPER[(int) b[6]]); g.pop(); }
        g.pop(); Stage.curtains(g, world, w, h, curtain, t); if (!wide) { Sprite v = world.s("valance"); float q = 74 + top; g.part(v, 0, 0, v.w, v.h, -8, -q * .30f, w + 8, q * .82f, 1); } hud(g, w, h, top, bottom, wide);
    }
    private float px(float x) { float m = Math.min(34, vw * .06f) + 34; return m + (vw - 2 * m) * x / 100; }
    private void hud(Gfx g, float w, float h, float top, float bottom, boolean wide) {
        if (t < 1.6f && !closing) { float z = Puppet.spring(Math.min(1, t * 1.6f)) * World.clamp((1.6f - t) * 6, 0, 1); if (z > .02f) { g.push(); g.move(w / 2, h * .40f); g.scale(z, z); ui.ribbon(g, tale.title, 0, 0); g.pop(); } } ui.read(tale.title, 0, 0, 1, 1); if (closing) return;
        float B = h - bottom - 12; if (!choosing()) ui.button(g, "story_skip", "Skip", "gray", w - ui.inR - 84, (wide ? top + 8 : top + 70), w - ui.inR - 12, (wide ? top + 48 : top + 110), "Skip story", this::skip);
        if (choosing()) { choice(g, w, B, wide); return; } if (line == null) return; String s = line.text.substring(0, (int) Math.min(line.text.length(), typed)); boolean full = typed >= line.text.length(); float size = wide ? 16 : 17.5f, bw = Math.min(w - 44, wide ? 470 : 400);
        String[] rows = wrap(g, line.text, size, bw - 36); float bh = rows.length * size * 1.24f + (line.op == ':' ? 26 : 38), l, tp;
        if (line.op == ':') { l = w / 2 - bw / 2; tp = B - bh - (wide ? 0 : 26); g.round(l - 2.5f, tp - 2.5f, l + bw + 2.5f, tp + bh + 2.5f, 15, 0xffffffff); g.round(l, tp, l + bw, tp + bh, 13, 0xf046303c); text(g, rows, s.length(), l + bw / 2, tp + 13 + size * .9f, size, 0xfffff3d2, true); }
        else {
            Actor a = actor(line.who); float X = a == null ? w / 2 : px(a.x), head = ground + (wide ? 34 : 62) - 122 * unit * 1.16f * Puppet.size(line.who) - (line.who.equals("knight") ? 26 : 0); tp = Math.max(top + (wide ? 8 : 118), head - bh - 20); l = World.clamp(X - bw / 2, 16 + ui.inL, w - 16 - ui.inR - bw); if (wide && l + bw > w - ui.inR - 96) l = w - ui.inR - 96 - bw; float tail = World.clamp(X, l + 26, l + bw - 26), low = tp + bh;
            g.round(l - 2, tp + 2, l + bw + 3, low + 5, 17, 0x33402838); g.line(tail, low - 6, tail + (X - tail) * .5f, low + 15, 15, Ui.EDGE); g.round(l - 2.4f, tp - 2.4f, l + bw + 2.4f, low + 2.4f, 17, Ui.EDGE); g.round(l, tp, l + bw, low, 15, 0xfffffdf6); g.line(tail, low - 8, tail + (X - tail) * .5f, low + 13, 10, 0xfffffdf6);
            String n = story.name(line.who); float nw = g.width(n, 14.5f, Gfx.TITLE) + 24; g.round(l + 12, tp - 13, l + 16 + nw, tp + 13, 11, 0xffffffff); g.round(l + 14, tp - 11, l + 14 + nw, tp + 11, 9, tint(line.who)); g.text(n, l + 14 + nw / 2, tp + 5, 14.5f, Ui.CREAM, Gfx.CENTER, Gfx.TITLE, 0); text(g, rows, s.length(), l + 18, tp + 20 + size * .9f, size, Ui.INK, false);
        }
        if (full) { float q = 3 * Math.abs(Puppet.sin(t * 4)), x = l + bw - 18, y = tp + bh - 12 + q; g.line(x - 6, y - 4, x, y + 3, 4, 0xfff28a2e); g.line(x + 6, y - 4, x, y + 3, 4, 0xfff28a2e); } ui.read((line.op == 's' ? story.name(line.who) + ": " : "") + line.text, l, tp, l + bw, tp + bh); ui.hit("story_next", "Continue story", 0, h * .5f, w, h, this::tap); if (tp + bh > h * .5f) ui.drawing.add(0, ui.drawing.remove(ui.drawing.size() - 1));
    }
    private static final int[] TINT = {0xffe2483d, 0xff3f7fd6, 0xff4fae4d, 0xff8a55c4, 0xfff28a2e, 0xff2fa7a0};
    private static int tint(String who) { return who.equals("king") ? TINT[0] : who.equals("witch") || who.equals("blot") || who.equals("vesper") ? TINT[3] : who.equals("baron") || who.equals("snip") || who.equals("smudge") || who.equals("moth") ? 0xffb04a5f : TINT[1 + Math.abs(who.hashCode()) % 5]; }
    private void choice(Gfx g, float w, float B, boolean wide) {
        int n0 = choices.size(); float bw = wide ? Math.min(330, (w - 70) / n0) : Math.min(w - 48, 380), l = wide ? w / 2 - (bw * n0 + 12 * (n0 - 1)) / 2 : w / 2 - bw / 2, bh = wide ? 48 : 54, y = wide ? B - bh + 4 : B - n0 * (bh + 10) - 18;
        for (int i = 0; i < choices.size(); i++) { final int n = i; Story.Line c = choices.get(i); boolean ok = replay || Story.affordable(c.who, k); long[] v = Story.goods(c.who, k); int parts = 0; for (long q : v) if (q != 0) parts++; if (replay) parts = 0; ui.button(g, "choice_" + (i + 1), parts == 0 ? c.text : c.text + spaces(parts), ok ? i == 0 ? "green" : "blue" : "gray", l, y, l + bw, y + bh, c.text + (ok ? "" : ", not enough goods"), () -> { if (ok) choose(n); else os.sound("error", .5f * world.sfx); }); float x = l + bw - 14; for (int j = 4; j >= 0; j--) if (v[j] != 0 && !replay) { String s = (v[j] > 0 ? "+" : "") + Progress.num(v[j]); if (v[j] < 0) s = "-" + Progress.num(-v[j]); float tw = g.width(s, 14, Gfx.TITLE); g.text(s, x, y + bh / 2 + 4, 14, v[j] < 0 ? 0xffffe0b0 : 0xffffffff, Gfx.RIGHT, Gfx.TITLE, 0xd046303c); ui.icon(g, Trade.ICON[j], x - tw - 13, y + bh / 2 - 1, 21); x -= tw + 32; } if (wide) l += bw + 12; else y += bh + 10; }
    }
    private static String spaces(int n) { StringBuilder b = new StringBuilder(); for (int i = 0; i < n * 15; i++) b.append(' '); return b.toString(); }
    static String[] wrap(Gfx g, String s, float size, float width) { List<String> out = new ArrayList<>(); String line = ""; for (String q : s.split(" ")) { String n = line.isEmpty() ? q : line + " " + q; if (g.width(n, size, Gfx.BOLD) > width && !line.isEmpty()) { out.add(line); line = q; } else line = n; } out.add(line); return out.toArray(new String[0]); }
    private static void text(Gfx g, String[] rows, int shown, float x, float y, float size, int color, boolean center) { for (String r : rows) { if (shown <= 0) return; String part = shown >= r.length() ? r : r.substring(0, shown); g.text(part, center ? x - g.width(r, size, Gfx.BOLD) / 2 : x, y, size, color, Gfx.LEFT, Gfx.BOLD, 0); shown -= r.length() + 1; y += size * 1.24f; } }
}
