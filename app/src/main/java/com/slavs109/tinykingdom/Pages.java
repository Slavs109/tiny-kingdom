package com.slavs109.tinykingdom;

import android.content.res.AssetManager;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.os.Build;
import java.io.IOException;
import java.io.InputStream;
import java.util.Collections;
import java.util.HashSet;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/** Decodes image pages off the main thread, only when the game first needs them. */
final class Pages {
    static final class Page { final Bitmap bitmap; final float scale; volatile long used; Page(Bitmap b, float s) { bitmap = b; scale = s; used = System.nanoTime(); } }
    private final Map<String, Page> ready = new ConcurrentHashMap<>();
    private final Set<String> asked = Collections.synchronizedSet(new HashSet<>());
    private final ExecutorService worker = Executors.newFixedThreadPool(2);
    private final AssetManager assets; private final Runnable changed; private volatile int quality = 2;

    Pages(AssetManager assets, Runnable changed) { this.assets = assets; this.changed = changed; }
    private static boolean ground(String name) { return name.length() == 3 && name.charAt(0) == 't'; }

    /** Ground tiles are the big memory cost, so their format follows the graphics setting. */
    void quality(int q) { if (tier(q) != tier(quality)) { quality = q; for (String n : ready.keySet()) if (ground(n)) load(n); } quality = q; }
    private static int tier(int q) { return q == 0 ? 0 : q < 3 ? 1 : 2; }

    Page get(String name) { Page p = ready.get(name); if (p != null) { p.used = System.nanoTime(); return p; } if (asked.add(name)) load(name); return null; }
    private void load(final String name) {
        worker.execute(() -> {
            BitmapFactory.Options o = new BitmapFactory.Options(); int q = tier(quality);
            if (ground(name)) { if (q == 0) o.inSampleSize = 2; if (q < 2) o.inPreferredConfig = Bitmap.Config.RGB_565; else if (Build.VERSION.SDK_INT >= 26) o.inPreferredConfig = Bitmap.Config.HARDWARE; }
            else if (Build.VERSION.SDK_INT >= 26) o.inPreferredConfig = Bitmap.Config.HARDWARE;
            try (InputStream in = assets.open("img/" + name + ".webp")) {
                Bitmap b = BitmapFactory.decodeStream(in, null, o); if (b == null) throw new IOException("undecodable " + name);
                // Puppets and props are drawn much smaller than they are stored, so give them mipmaps.
                if (name.equals("folk") || name.equals("cast") || name.equals("myth") || name.equals("magic") || name.equals("yard") || name.equals("props") || name.equals("ui")) b.setHasMipMap(true);
                ready.put(name, new Page(b, ground(name) && q == 0 ? .5f : 1f));
            } catch (IOException e) { throw new IllegalStateException("Missing image page " + name, e); }
            changed.run();
        });
    }
    /** Lets go of pages that have not been drawn for a while. */
    void trim() { long old = System.nanoTime() - 8_000_000_000L; for (Map.Entry<String, Page> e : ready.entrySet()) if (e.getValue().used < old) { ready.remove(e.getKey()); asked.remove(e.getKey()); } }
    void close() { worker.shutdownNow(); }
}
