package com.slavs109.tinykingdom;

/** Everything the game draws with. Android and the desktop preview each implement it. */
interface Gfx {
    int TITLE = 0, BODY = 1, BOLD = 2;
    int LEFT = 0, CENTER = 1, RIGHT = 2;

    void push();
    void pop();
    void move(float x, float y);
    void scale(float sx, float sy);
    void turn(float degrees);
    void skew(float kx);
    void clip(float l, float t, float r, float b);

    /** Draws a sprite with its pivot at x, y. */
    void sprite(Sprite s, float x, float y, float scale, float alpha, boolean flip);
    /** Same silhouette in flat black, for cloud shadows and locked entries. */
    void shade(Sprite s, float x, float y, float scale, float alpha);
    /** Stretches a region of a sprite, in sprite pixels, over a rectangle. */
    void part(Sprite s, float sx, float sy, float sw, float sh, float l, float t, float r, float b, float alpha);

    void rect(float l, float t, float r, float b, int color);
    void round(float l, float t, float r, float b, float radius, int color);
    void circle(float x, float y, float r, int color);
    void line(float x0, float y0, float x1, float y1, float width, int color);
    void gradient(float l, float t, float r, float b, int top, int bottom);
    /** Multiplies what is already drawn, for time of day. */
    void multiply(float l, float t, float r, float b, int color);
    /** Soft additive light. */
    void glow(float x, float y, float r, int rgb, float alpha);

    /** y is the baseline. An outline colour of 0 draws none. */
    void text(String s, float x, float y, float size, int color, int align, int font, int outline);
    float width(String s, float size, int font);
}
