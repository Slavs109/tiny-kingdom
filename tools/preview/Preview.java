package com.slavs109.tinykingdom;

import java.awt.*;
import java.awt.geom.*;
import java.awt.image.BufferedImage;
import java.io.File;
import java.nio.file.*;
import java.util.*;

/** Runs the real game on the desktop and saves screenshots. Dev tool only, not part of the APK.
 *  args: assets-dir out-dir WxH density scene... */
public final class Preview {
    static final class Os implements Platform {
        final Path dir; final Map<String, Object> store = new HashMap<>(); final Map<String, BufferedImage> img = new HashMap<>(); long clock = 1_800_000_000_000L; Set<String> played = new TreeSet<>();
        Os(String d) { dir = Paths.get(d); }
        public String asset(String n) { try { return new String(Files.readAllBytes(dir.resolve(n)), "UTF-8"); } catch (Exception e) { throw new RuntimeException(e); } }
        BufferedImage get(String p) { return img.computeIfAbsent(p, q -> { try { return javax.imageio.ImageIO.read(new File("/tmp/pages/" + q + ".png")); } catch (Exception e) { throw new RuntimeException(q, e); } }); }
        public boolean ready(String p) { return get(p) != null; } public void quality(int q) { } public long now() { return clock; }
        public long getLong(String k, long f) { return store.containsKey(k) ? (Long) store.get(k) : f; } public int getInt(String k, int f) { return store.containsKey(k) ? (Integer) store.get(k) : f; } public boolean has(String k) { return store.containsKey(k); }
        public void put(Object... kv) { for (int i = 0; i < kv.length; i += 2) if (kv[i + 1] == null) store.remove(kv[i]); else store.put((String) kv[i], kv[i + 1]); }
        public void sound(String n, float v) { played.add(n); } public void loop(int c, String n, float v) { } public void haptic(int s) { } public void exit() { }
    }
    static final class G implements Gfx {
        final Os os; BufferedImage im; Graphics2D g; final Deque<Object[]> st = new ArrayDeque<>(); final Font[] f = new Font[3];
        G(Os os, int w, int h) throws Exception { this.os = os; im = new BufferedImage(w, h, BufferedImage.TYPE_INT_RGB); g = im.createGraphics(); g.setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_ON); g.setRenderingHint(RenderingHints.KEY_INTERPOLATION, RenderingHints.VALUE_INTERPOLATION_BILINEAR); g.setRenderingHint(RenderingHints.KEY_FRACTIONALMETRICS, RenderingHints.VALUE_FRACTIONALMETRICS_ON); String[] n = {"title", "body", "bold"}; for (int i = 0; i < 3; i++) f[i] = Font.createFont(0, os.dir.resolve("fonts/" + n[i] + ".ttf").toFile()); }
        Color c(int v) { return new Color(v, true); }
        public void push() { st.push(new Object[] {g.getTransform(), g.getClip()}); } public void pop() { Object[] o = st.pop(); g.setTransform((AffineTransform) o[0]); g.setClip((Shape) o[1]); }
        public void move(float x, float y) { g.translate(x, y); } public void scale(float x, float y) { g.scale(x, y); } public void turn(float a) { g.rotate(Math.toRadians(a)); } public void skew(float k) { g.shear(k, 0); } public void clip(float l, float t, float r, float b) { g.clip(new Rectangle2D.Float(l, t, r - l, b - t)); }
        void img(Sprite s, float sx, float sy, float sw, float sh, double l, double t, double r, double b, float a, boolean dark) {
            if (s == null) return; BufferedImage p = os.get(s.page); int x = Math.round(s.x + sx), y = Math.round(s.y + sy), w = Math.min(p.getWidth() - x, Math.round(sw)), h = Math.min(p.getHeight() - y, Math.round(sh)); if (w <= 0 || h <= 0) return; Rectangle2D dev = g.getTransform().createTransformedShape(new Rectangle2D.Double(Math.min(l, r), t, Math.abs(r - l), b - t)).getBounds2D(); if (!dev.intersects(0, 0, im.getWidth(), im.getHeight())) return; BufferedImage q = p.getSubimage(x, y, w, h);
            if (dark) { BufferedImage z = new BufferedImage(w, h, BufferedImage.TYPE_INT_ARGB); Graphics2D k = z.createGraphics(); k.drawImage(q, 0, 0, null); k.setComposite(AlphaComposite.SrcIn); k.setColor(new Color(0x10182a)); k.fillRect(0, 0, w, h); q = z; }
            Composite o = g.getComposite(); if (a < 1) g.setComposite(AlphaComposite.SrcOver.derive(Math.max(0, a))); g.drawImage(q, new AffineTransform((r - l) / w, 0, 0, (b - t) / h, l, t), null); g.setComposite(o);
        }
        public void sprite(Sprite s, float x, float y, float k, float a, boolean flip) { if (s == null) return; k *= s.unit; if (flip) img(s, 0, 0, s.w, s.h, x + s.px * k, y - s.py * k, x + (s.px - s.w) * k, y + (s.h - s.py) * k, a, false); else img(s, 0, 0, s.w, s.h, x - s.px * k, y - s.py * k, x + (s.w - s.px) * k, y + (s.h - s.py) * k, a, false); }
        public void shade(Sprite s, float x, float y, float k, float a) { k *= s.unit; img(s, 0, 0, s.w, s.h, x - s.px * k, y - s.py * k, x + (s.w - s.px) * k, y + (s.h - s.py) * k, a, true); }
        public void part(Sprite s, float x, float y, float w, float h, float l, float t, float r, float b, float a) { img(s, x, y, w, h, l, t, r, b, a, false); }
        public void rect(float l, float t, float r, float b, int c) { g.setColor(c(c)); g.fill(new Rectangle2D.Float(l, t, r - l, b - t)); } public void round(float l, float t, float r, float b, float q, int c) { g.setColor(c(c)); g.fill(new RoundRectangle2D.Float(l, t, r - l, b - t, q * 2, q * 2)); } public void circle(float x, float y, float r, int c) { g.setColor(c(c)); g.fill(new Ellipse2D.Float(x - r, y - r, r * 2, r * 2)); }
        public void line(float a, float b, float x, float y, float w, int c) { g.setColor(c(c)); g.setStroke(new BasicStroke(w, 1, 1)); g.draw(new Line2D.Float(a, b, x, y)); } public void gradient(float l, float t, float r, float b, int p, int q) { g.setPaint(new GradientPaint(0, t, c(p), 0, b, c(q))); g.fill(new Rectangle2D.Float(l, t, r - l, b - t)); }
        public void multiply(float l, float t, float r, float b, int c) { int[] a = ((java.awt.image.DataBufferInt) im.getRaster().getDataBuffer()).getData(); int R = c >> 16 & 255, G = c >> 8 & 255, B = c & 255; for (int i = 0; i < a.length; i++) { int v = a[i]; a[i] = (v >> 16 & 255) * R / 255 << 16 | (v >> 8 & 255) * G / 255 << 8 | (v & 255) * B / 255; } }
        public void glow(float x, float y, float r, int rgb, float al) { AffineTransform T = g.getTransform(); Point2D p = T.transform(new Point2D.Float(x, y), null); double q = r * T.getScaleX(); int[] a = ((java.awt.image.DataBufferInt) im.getRaster().getDataBuffer()).getData(); int W = im.getWidth(), H = im.getHeight(); for (int j = (int) Math.max(0, p.getY() - q); j < Math.min(H, p.getY() + q); j++) for (int i = (int) Math.max(0, p.getX() - q); i < Math.min(W, p.getX() + q); i++) { double d = Math.hypot(i - p.getX(), j - p.getY()) / q; if (d >= 1) continue; double k = (d < .25 ? 1 - d * 2.2 : d < .6 ? .45 - (d - .25) * .905 : .133 * (1 - d) / .4) * Math.min(1, Math.max(0, al)); int v = a[j * W + i]; a[j * W + i] = (int) Math.min(255, (v >> 16 & 255) + (rgb >> 16 & 255) * k) << 16 | (int) Math.min(255, (v >> 8 & 255) + (rgb >> 8 & 255) * k) << 8 | (int) Math.min(255, (v & 255) + (rgb & 255) * k); } }
        public void text(String s, float x, float y, float size, int c, int al, int font, int o) { if (s.isEmpty()) return; float w = al == 0 ? 0 : width(s, size, font); x -= al == 1 ? w / 2 : al == 2 ? w : 0; Shape h = f[font].deriveFont(size).createGlyphVector(g.getFontRenderContext(), s).getOutline(x, y); if (o != 0) { g.setColor(c(o)); g.setStroke(new BasicStroke(size * .19f, 1, 1)); g.draw(h); } g.setColor(c(c)); g.fill(h); }
        public float width(String s, float size, int font) { return (float) f[font].deriveFont(size).getStringBounds(s, new java.awt.font.FontRenderContext(null, true, true)).getWidth(); }
    }
    static void step(Game q, Os os, float sec) { for (float t = 0; t < sec; t += .033f) { os.clock += 33; q.update(.033f); } }
    static void levels(Os os, int lands, int men, long res, int... lv) { os.put("gold", res, "wood", res, "stone", res, "food", res, "territory", lands, "soldiers", men, "last", os.clock, "achievements", 0xffff); for (int i = 0; i < 6; i++) os.put("level" + i, lv[i]); }
    static void tap(Game q, G g, String id) { for (Game.Hit h : new ArrayList<>(q.hits)) if (id.equals(h.id)) { float x = (h.l + h.r) / 2 * q.d, y = (h.t + h.b) / 2 * q.d; q.touch(0, 1, x, y, 0, 0); q.touch(2, 1, x, y, 0, 0); return; } throw new RuntimeException("no control " + id); }
    public static void main(String[] a) throws Exception {
        System.setProperty("java.awt.headless", "true"); String[] wh = a[2].split("x"); int W = Integer.parseInt(wh[0]), H = Integer.parseInt(wh[1]); float d = Float.parseFloat(a[3]); Map<String, BufferedImage> cache = new HashMap<>();
        for (int n = 4; n < a.length; n++) {
            String[] sc = a[n].split(","); Os os = new Os(a[0]); os.img.putAll(cache); String s = sc[0]; int inT = H > W ? (int) (30 * d) : 0, inL = H > W ? 0 : (int) (30 * d);
            if (s.equals("mid")) { levels(os, 5, 12, 2600, 4, 3, 6, 4, 6, 6); os.put("archers", 8, "knights", 4, "iron", 340L, "quest_list", 2, "quest", 13, "decor", 1); } else if (s.equals("late")) { levels(os, 12, 60, 480000, 17, 16, 16, 17, 16, 18); os.put("decor", 31, "quest", 14, "archers", 30, "knights", 20, "iron", 9000L, "quest_list", 2, "forge", 6, "tech0", 3, "tech2", 2, "tech5", 2); } else if (s.equals("war")) { levels(os, 4, 10, 9000, 3, 3, 3, 3, 3, 3); os.put("archers", 8, "knights", 3, "iron", 60L); } else if (s.equals("boss")) { levels(os, 5, 14, 9000, 5, 5, 5, 5, 5, 5); os.put("archers", 12, "knights", 6, "iron", 60L); } else if (s.equals("away")) { levels(os, 3, 4, 900, 3, 3, 3, 3, 3, 3); os.put("last", os.clock - 4000000L); }
            Game q = new Game(os); G g = new G(os, W, H); q.draw(g, W, H, d, inL, inT, 0, 0); step(q, os, .7f); String out = a[1] + "/" + a[n].replace(",", "_") + ".png";
            for (int i = 1; i < sc.length; i++) { String c = sc[i]; q.draw(g, W, H, d, inL, inT, 0, 0); if (c.startsWith("t=")) step(q, os, Float.parseFloat(c.substring(2))); else if (c.startsWith("day=")) q.world.day = Float.parseFloat(c.substring(4)); else if (c.startsWith("zoom=")) { q.world.focus(q.world.cx, q.world.cy, Float.parseFloat(c.substring(5)) * d / 2.625f); step(q, os, 1.5f); } else if (c.startsWith("at=")) { float[] p = q.world.site.get(c.substring(3)); q.world.focus(p[0], p[1] - 60, q.world.zoom); step(q, os, 1.5f); } else if (c.equals("hit")) { q.touch(0, 1, 5, 5, 0, 0); q.touch(2, 1, 5, 5, 0, 0); } else if (c.equals("rain")) { q.world.rain = q.world.rainTarget = 1; q.world.nextRain = 60; } else { tap(q, g, c); step(q, os, q.stage != null ? .02f : .9f); } }
            q.draw(g, W, H, d, inL, inT, 0, 0); javax.imageio.ImageIO.write(g.im, "png", new File(out)); cache = os.img; System.out.println(out);
        }
    }
}
