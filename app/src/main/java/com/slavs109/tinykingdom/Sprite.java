package com.slavs109.tinykingdom;

/** A region of an image page, with a pivot and the points the game animates. */
final class Sprite {
    final String name, page;
    final int x, y, w, h;
    final float px, py;
    /** Map pixels per image pixel: art is drawn larger than the map needs, to stay crisp up close. */
    final float unit;
    /** Anchor kinds: s smoke, f flag, t torch, w window. Positions are in map pixels from the pivot. */
    final char[] kind;
    final float[] ax, ay;

    Sprite(String name, String page, int x, int y, int w, int h, float px, float py, float unit, char[] kind, float[] ax, float[] ay) {
        this.name = name; this.page = page; this.x = x; this.y = y; this.w = w; this.h = h;
        this.px = px; this.py = py; this.unit = unit; this.kind = kind; this.ax = ax; this.ay = ay;
    }
    float wide() { return w * unit; }
    float tall() { return h * unit; }
    float up() { return py * unit; }
}
