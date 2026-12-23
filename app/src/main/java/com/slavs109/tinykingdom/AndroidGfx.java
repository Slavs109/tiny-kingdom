package com.slavs109.tinykingdom;

import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.LinearGradient;
import android.graphics.Paint;
import android.graphics.PorterDuff;
import android.graphics.PorterDuffColorFilter;
import android.graphics.PorterDuffXfermode;
import android.graphics.RadialGradient;
import android.graphics.Rect;
import android.graphics.RectF;
import android.graphics.Shader;
import android.graphics.Typeface;
import android.os.Build;
import android.util.SparseArray;

/** Draws with the hardware-accelerated Android canvas. Nothing is allocated per sprite. */
final class AndroidGfx implements Gfx {
    private final Pages pages;
    private final Typeface[] faces;
    private final Paint image = new Paint(Paint.FILTER_BITMAP_FLAG), fill = new Paint(Paint.ANTI_ALIAS_FLAG), stroke = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint type = new Paint(Paint.ANTI_ALIAS_FLAG | Paint.SUBPIXEL_TEXT_FLAG), multiply = new Paint(), light = new Paint(Paint.FILTER_BITMAP_FLAG), shade = new Paint(Paint.FILTER_BITMAP_FLAG), wash = new Paint();
    private final Rect from = new Rect(); private final RectF to = new RectF();
    private final SparseArray<PorterDuffColorFilter> tints = new SparseArray<>();
    private final float[][] washKey = new float[8][]; private final Shader[] washes = new Shader[8]; private final int[] washTop = new int[8], washBottom = new int[8]; private int washNext;
    private final Bitmap glow;
    private Canvas c;

    AndroidGfx(Pages pages, Typeface... faces) {
        this.pages = pages; this.faces = faces;
        stroke.setStyle(Paint.Style.STROKE); stroke.setStrokeCap(Paint.Cap.ROUND);
        multiply.setXfermode(new PorterDuffXfermode(PorterDuff.Mode.MULTIPLY)); light.setXfermode(new PorterDuffXfermode(PorterDuff.Mode.ADD));
        shade.setColorFilter(new PorterDuffColorFilter(0xff10182a, PorterDuff.Mode.SRC_IN));
        glow = Bitmap.createBitmap(128, 128, Bitmap.Config.ARGB_8888); Paint p = new Paint(Paint.ANTI_ALIAS_FLAG);
        p.setShader(new RadialGradient(64, 64, 64, new int[] {0xffffffff, 0x73ffffff, 0x22ffffff, 0x00ffffff}, new float[] {0, .25f, .6f, 1}, Shader.TileMode.CLAMP)); new Canvas(glow).drawCircle(64, 64, 64, p);
    }
    void on(Canvas canvas) { c = canvas; }

    @Override public void push() { c.save(); }
    @Override public void pop() { c.restore(); }
    @Override public void move(float x, float y) { c.translate(x, y); }
    @Override public void scale(float x, float y) { c.scale(x, y); }
    @Override public void turn(float a) { c.rotate(a); }
    @Override public void skew(float k) { c.skew(k, 0); }
    @Override public void clip(float l, float t, float r, float b) { c.clipRect(l, t, r, b); }

    private Bitmap source(Sprite s, float x, float y, float w, float h) {
        Pages.Page p = pages.get(s.page); if (p == null) return null; float k = p.scale;
        from.set(Math.round((s.x + x) * k), Math.round((s.y + y) * k), Math.round((s.x + x + w) * k), Math.round((s.y + y + h) * k)); return p.bitmap;
    }
    private void place(Sprite s, float x, float y, float k, boolean flip) { if (flip) to.set(-(x + s.px * k), y - s.py * k, -(x + s.px * k) + s.w * k, y + (s.h - s.py) * k); else to.set(x - s.px * k, y - s.py * k, x + (s.w - s.px) * k, y + (s.h - s.py) * k); }
    @Override public void sprite(Sprite s, float x, float y, float k, float alpha, boolean flip) {
        if (s == null) return; Bitmap b = source(s, 0, 0, s.w, s.h); if (b == null) return; k *= s.unit; image.setAlpha(Math.round(alpha * 255));
        if (flip) { c.save(); c.scale(-1, 1); to.set(-x - s.px * k, y - s.py * k, -x + (s.w - s.px) * k, y + (s.h - s.py) * k); c.drawBitmap(b, from, to, image); c.restore(); }
        else { place(s, x, y, k, false); c.drawBitmap(b, from, to, image); }
    }
    @Override public void shade(Sprite s, float x, float y, float k, float alpha) { if (s == null) return; Bitmap b = source(s, 0, 0, s.w, s.h); if (b == null) return; place(s, x, y, k * s.unit, false); shade.setAlpha(Math.round(alpha * 255)); c.drawBitmap(b, from, to, shade); }
    @Override public void part(Sprite s, float x, float y, float w, float h, float l, float t, float r, float b, float alpha) { if (s == null) return; Bitmap m = source(s, x, y, w, h); if (m == null) return; to.set(l, t, r, b); image.setAlpha(Math.round(alpha * 255)); c.drawBitmap(m, from, to, image); }

    @Override public void rect(float l, float t, float r, float b, int color) { fill.setColor(color); c.drawRect(l, t, r, b, fill); }
    @Override public void round(float l, float t, float r, float b, float q, int color) { fill.setColor(color); c.drawRoundRect(l, t, r, b, q, q, fill); }
    @Override public void circle(float x, float y, float r, int color) { fill.setColor(color); c.drawCircle(x, y, r, fill); }
    @Override public void line(float x0, float y0, float x1, float y1, float w, int color) { stroke.setColor(color); stroke.setStrokeWidth(w); c.drawLine(x0, y0, x1, y1, stroke); }
    @Override public void gradient(float l, float t, float r, float b, int top, int bottom) {
        Shader s = null; for (int i = 0; i < 8; i++) if (washKey[i] != null && washKey[i][0] == t && washKey[i][1] == b && washTop[i] == top && washBottom[i] == bottom) s = washes[i];
        if (s == null) { s = new LinearGradient(0, t, 0, b, top, bottom, Shader.TileMode.CLAMP); washes[washNext] = s; washKey[washNext] = new float[] {t, b}; washTop[washNext] = top; washBottom[washNext] = bottom; washNext = (washNext + 1) % 8; }
        wash.setShader(s); c.drawRect(l, t, r, b, wash);
    }
    @Override public void multiply(float l, float t, float r, float b, int color) { multiply.setColor(color); c.drawRect(l, t, r, b, multiply); }
    @Override public void glow(float x, float y, float r, int rgb, float alpha) {
        PorterDuffColorFilter f = tints.get(rgb); if (f == null) { f = new PorterDuffColorFilter(0xff000000 | rgb, PorterDuff.Mode.SRC_IN); tints.put(rgb, f); }
        light.setColorFilter(f); light.setAlpha(Math.round(Math.max(0, Math.min(1, alpha)) * 255)); to.set(x - r, y - r, x + r, y + r); c.drawBitmap(glow, null, to, light);
    }
    /** Outlined words close up on small text, so give the gaps a little room. */
    private void face(int font, float size) { type.setTypeface(faces[font]); type.setTextSize(size); type.setLetterSpacing(font == TITLE ? 0 : .008f); if (Build.VERSION.SDK_INT >= 29) type.setWordSpacing(font == TITLE ? 0 : size * .09f); }
    @Override public void text(String s, float x, float y, float size, int color, int align, int font, int outline) {
        face(font, size); type.setTextAlign(align == CENTER ? Paint.Align.CENTER : align == RIGHT ? Paint.Align.RIGHT : Paint.Align.LEFT);
        if (outline != 0) { type.setStyle(Paint.Style.STROKE); type.setStrokeJoin(Paint.Join.ROUND); type.setStrokeWidth(size * .19f); type.setColor(outline); c.drawText(s, x, y + size * .04f, type); type.setStyle(Paint.Style.FILL); }
        type.setColor(color); c.drawText(s, x, y, type);
    }
    @Override public float width(String s, float size, int font) { face(font, size); return type.measureText(s); }
}
