package com.slavs109.tinykingdom;

/** A region of an image page, with a pivot and the points the game animates. */
final class Sprite {
    final String name, page;
    final int x, y, w, h;
    final float px, py;
    /** Anchor kinds: s smoke, f flag, t torch, w window. */
    final char[] kind;
    final float[] ax, ay;

    Sprite(String name, String page, int x, int y, int w, int h, float px, float py, char[] kind, float[] ax, float[] ay) {
        this.name = name; this.page = page; this.x = x; this.y = y; this.w = w; this.h = h;
        this.px = px; this.py = py; this.kind = kind; this.ax = ax; this.ay = ay;
    }
}
