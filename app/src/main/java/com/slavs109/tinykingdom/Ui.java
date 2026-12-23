package com.slavs109.tinykingdom;

import java.util.ArrayList;
import java.util.List;

/** Paper interface toolkit. Everything is drawn in dp and every control registers itself for touch and accessibility. */
abstract class Ui {
    static final int INK = 0xff46303c, INK2 = 0xff7d6257, CREAM = 0xfffffaf0, GOLD = 0xffffdc6b, GOOD = 0xff2f8a3a, BAD = 0xffc23428, EDGE = 0xff46303c;

    /** A touchable or readable region. The Android layer exposes these to accessibility services. */
    static final class Hit { String id, label; float l, t, r, b; Runnable action; boolean scrolls; }
    interface Pick { void to(int v); }

    World world; final List<Hit> hits = new ArrayList<>(); List<Hit> drawing = new ArrayList<>();
    float w, h, d = 1, inL, inT, inR, inB, t; String pressed; float scroll, scrollMax;
    float X0, X1, Y0, Y1;

    void hit(String id, String label, float l, float t, float r, float b, Runnable a) { Hit q = new Hit(); q.id = id; q.label = label; q.l = l; q.t = t; q.r = r; q.b = b; q.action = a; drawing.add(q); }
    void read(String label, float l, float t, float r, float b) { hit(null, label, l, t, r, b, null); }
    /** Frames are drawn at 2 px per dp with a 6 dp margin for the white edge and shadow. */
    void nine(Gfx g, String name, float l, float t, float r, float b, float corner, float a) {
        Sprite s = world.s(name); float m = 6, c = Math.min(corner, Math.min((r - l) / 2, (b - t) / 2)) + m, q = (corner + m) * 2; l -= m; t -= m; r += m; b += m; float[] X = {l, l + c, r - c, r}, Y = {t, t + c, b - c, b}, U = {0, q, s.w - q, s.w}, V = {0, q, s.h - q, s.h};
        for (int i = 0; i < 3; i++) for (int j = 0; j < 3; j++) if (X[j + 1] - X[j] > .01f && Y[i + 1] - Y[i] > .01f) g.part(s, U[j], V[i], U[j + 1] - U[j], V[i + 1] - V[i], X[j], Y[i], X[j + 1], Y[i + 1], a);
    }
    void icon(Gfx g, String name, float x, float y, float size) { Sprite s = world.s("i_" + name); if (s == null) return; float q = size * 1.12f / Math.max(s.w, s.h); g.part(s, 0, 0, s.w, s.h, x - s.w * q / 2, y - s.h * q / 2, x + s.w * q / 2, y + s.h * q / 2, 1); }
    void face(Gfx g, String who, float x, float y, float size) { nine(g, "slot", x - size / 2, y - size / 2, x + size / 2, y + size / 2, 12, 1); Sprite s = world.s("face_" + (who.equals("king") ? world.dolls.you : who)); if (s == null) return; float q = size - 5; g.part(s, 0, 0, s.w, s.h, x - q / 2, y - q / 2, x + q / 2, y + q / 2, 1); }
    boolean button(Gfx g, String id, String label, String color, float l, float t, float r, float b, String aria, Runnable a) {
        boolean down = id.equals(pressed); float s = down ? .94f : 1, x = (l + r) / 2, y = (t + b) / 2; g.push(); g.move(x, y); g.scale(s, s); if (down) g.turn(-1.2f); g.move(-x, -y); nine(g, "btn_" + color, l, t, r, b, 14, 1);
        float sz = Math.min(19, (b - t) * .44f); while (sz > 10 && g.width(label, sz, Gfx.TITLE) > r - l - 15) sz -= .5f; g.text(label, x, y + sz * .33f - 1.5f, sz, CREAM, Gfx.CENTER, Gfx.TITLE, 0xd046303c); g.pop(); hit(id, aria == null ? label : aria, l, t, r, b, a); return down;
    }
    void disc(Gfx g, String id, String ic, String bg, float x, float y, float r, String aria, boolean badge, Runnable a) {
        float s = id.equals(pressed) ? .88f : 1, R = r * s * 70 / 58; Sprite q = world.s(bg); g.part(q, 0, 0, q.w, q.h, x - R, y - R, x + R, y + R, 1); icon(g, ic, x, y - 1, r * 1.32f * s);
        if (badge) { float z = 1 + .12f * Puppet.sin(t * 6), X = x + r * .74f, Y = y - r * .74f; g.circle(X, Y, 9.5f * z, 0xffffffff); g.circle(X, Y, 7.6f * z, 0xffe2483d); g.text("!", X, Y + 4.6f, 13, 0xffffffff, Gfx.CENTER, Gfx.TITLE, 0); } hit(id, aria, x - r, y - r, x + r, y + r, a);
    }
    void bar(Gfx g, float l, float t, float r, float b, float v) { bar(g, l, t, r, b, v, 0xffffc83a); }
    void bar(Gfx g, float l, float t, float r, float b, float v, int color) {
        float q = (b - t) / 2; g.round(l - 2, t - 2, r + 2, b + 2, q + 2, 0xffffffff); g.round(l, t, r, b, q, EDGE); v = World.clamp(v, 0, 1); float x = l + 2 + (r - l - 4) * v; if (x - l > 2 * q - 1) { g.round(l + 2, t + 2, x, b - 2, q - 2, color); g.round(l + 5, t + 3.2f, x - 3, t + 5.4f, 1, 0x70ffffff); } else if (v > .01f) g.circle(l + q, (t + b) / 2, q - 2, color);
    }
    /** Draws wrapped text and returns the next baseline. */
    float para(Gfx g, String s, float x, float y, float width, float size, int color, int align, int font) { String line = ""; for (String q : s.split(" ")) { String n = line.isEmpty() ? q : line + " " + q; if (g.width(n, size, font) > width && !line.isEmpty()) { g.text(line, x, y, size, color, align, font, 0); y += size * 1.2f; line = q; } else line = n; } g.text(line, x, y, size, color, align, font, 0); return y + size * 1.2f; }
    /** Largest size up to max at which the text fits. */
    float fit(Gfx g, String s, float max, float width, int font) { while (max > 9 && g.width(s, max, font) > width) max -= .5f; return max; }
    float cost(Gfx g, String ic, long need, long have, float x, float y) { if (need <= 0) return x; icon(g, ic, x + 9, y - 5, 19); String s = Progress.num(need); g.text(s, x + 21, y, 15, have >= need ? INK : BAD, Gfx.LEFT, Gfx.BOLD, 0); return x + 31 + g.width(s, 15, Gfx.BOLD); }
    void ribbon(Gfx g, String s, float x, float y) { float sz = 22, bw = Math.min(w - 16, Math.max(200, g.width(s, sz, Gfx.TITLE) + 104)); sz = fit(g, s, sz, bw - 92, Gfx.TITLE); Sprite q = world.s("ribbon"); float c = 72, l = x - bw / 2 - 6, r = x + bw / 2 + 6, t0 = y - 27, b0 = y + 31; g.part(q, 0, 0, c * 2, q.h, l, t0, l + c, b0, 1); g.part(q, c * 2, 0, q.w - c * 4, q.h, l + c, t0, r - c, b0, 1); g.part(q, q.w - c * 2, 0, c * 2, q.h, r - c, t0, r, b0, 1); g.text(s, x, y + sz * .24f, sz, CREAM, Gfx.CENTER, Gfx.TITLE, 0xb0601820); }
    void row(Gfx g, float y, float hh, int tint) { g.round(X0 + 13, y, X1 - 13, y + hh, 9, 0x30805030); g.round(X0 + 13, y, X1 - 13, y + hh - 2, 9, tint); }
    void list(Gfx g, float top, float bottom, float content) { scrollMax = Math.max(0, content - (bottom - top)); scroll = World.clamp(scroll, 0, scrollMax); g.push(); g.clip(X0 + 6, top, X1 - 6, bottom); }
    void endList(Gfx g, float top, float bottom) {
        g.pop(); if (scrollMax > 0) { float H = bottom - top, s = H * H / (H + scrollMax), y = top + (H - s) * scroll / scrollMax; g.round(X1 - 9.5f, top, X1 - 6.5f, bottom, 1.5f, 0x33805030); g.round(X1 - 9.5f, y, X1 - 6.5f, y + s, 1.5f, 0xffc98d4d); }
        List<Hit> keep = new ArrayList<>(); for (Hit q : drawing) { if (q.id != null && q.id.startsWith("row_") || q.label != null && q.label.startsWith("\u200b")) { if (q.b < top + 8 || q.t > bottom - 8) continue; q.t = Math.max(q.t, top); q.b = Math.min(q.b, bottom); q.scrolls = true; } keep.add(q); } drawing = keep;
    }
    /** Index tabs along the top of a panel. */
    void tabs(Gfx g, String[] names, int now, float y, Pick pick) {
        float cw = (X1 - X0 - 24) / names.length; for (int i = 0; i < names.length; i++) { final int n = i; float l = X0 + 12 + cw * i + 2, r = l + cw - 4; boolean on = i == now; g.round(l - 1.5f, y - 1.5f, r + 1.5f, y + 31.5f, 9, on ? 0xffffffff : 0x50ffffff); g.round(l, y, r, y + 30, 8, on ? 0xff3f7fd6 : 0xffe9cf9b); float sz = fit(g, names[i], 15, cw - 12, Gfx.TITLE); g.text(names[i], (l + r) / 2, y + 20, sz, on ? CREAM : INK2, Gfx.CENTER, Gfx.TITLE, 0); hit("tab_" + names[i].toLowerCase(java.util.Locale.ROOT), names[i] + (on ? ", open" : ""), l, y - 5, r, y + 35, () -> pick.to(n)); }
    }
    void step(Gfx g, String id, float x, float y, float r, boolean plus, String aria, Runnable a) { disc(g, id, "none", "roundb", x, y, r, aria, false, a); g.line(x - r * .36f, y - 1, x + r * .36f, y - 1, 3.2f, CREAM); if (plus) g.line(x, y - 1 - r * .36f, x, y - 1 + r * .36f, 3.2f, CREAM); Hit q = drawing.get(drawing.size() - 1); float m = Math.max(0, 20 - r); q.l -= m; q.r += m; q.t -= m; q.b += m; }
}
