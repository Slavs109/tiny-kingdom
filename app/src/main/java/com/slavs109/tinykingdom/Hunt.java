package com.slavs109.tinykingdom;

import java.util.ArrayList;
import java.util.List;
import java.util.Random;

/** Half a minute in the woods with eight arrows. The game thins out if it is hunted hard, and comes back in spring. */
final class Hunt {
    static final String[] KIND = {"rabbit", "pheasant", "duck", "deer", "boarling", "wolf"}, NAME = {"Rabbit", "Pheasant", "Duck", "Deer", "Boar", "Wolf"};
    /** Food each brings, its speed, and the arrows it takes. */
    static final int[] FOOD = {8, 10, 9, 30, 36, 14}, TOUGH = {1, 1, 1, 1, 2, 2}; private static final float[] SPEED = {.34f, .26f, .20f, .27f, .19f, .24f};
    private static final int[][] ODDS = {{26, 24, 20, 26, 4, 0}, {26, 22, 16, 26, 10, 0}, {16, 24, 14, 28, 18, 0}, {22, 6, 0, 26, 14, 32}};
    static final float LENGTH = 32; static final int ARROWS = 8; static final long REST = 240;
    static final class Prey { int kind, hits, lane; float x, speed, down = -1, seed; boolean fawn, left; }
    final List<Prey> prey = new ArrayList<>(); final int season, land; final int[] bag = new int[6]; final double herd; private final Random r; float t, next = .4f; int arrows = ARROWS, fawns, hides; boolean over, settled;
    Hunt(int season, int land, double herd, long seed) { this.season = season; this.land = land; this.herd = herd; r = new Random(seed); }

    static boolean ready(Kingdom k) { return k.clock - k.hunted >= REST || k.hunted > k.clock; }
    static double wait(Kingdom k) { return Math.max(0, REST - (k.clock - k.hunted)); }
    void update(float dt) {
        if (over) return; t += dt; next -= dt; if (next <= 0 && t < LENGTH - 4) { next = (float) ((.7 + r.nextDouble() * 1.1) / (.35 + .65 * herd / 100)); Prey p = new Prey(); int q = r.nextInt(100); for (int i = 0; i < 6; i++) if ((q -= ODDS[season][i]) < 0) { p.kind = i; break; } p.fawn = p.kind == 3 && season < 2 && r.nextInt(4) == 0; p.left = r.nextBoolean(); p.x = p.left ? 1.12f : -.12f; p.lane = r.nextInt(3); p.speed = SPEED[p.kind] * (.85f + .3f * r.nextFloat()) * (p.fawn ? .8f : 1); p.seed = r.nextFloat() * 6; prey.add(p); }
        for (int i = prey.size() - 1; i >= 0; i--) { Prey p = prey.get(i); if (p.down >= 0) { p.down += dt; if (p.down > 1.1f) prey.remove(i); continue; } p.x += (p.left ? -1 : 1) * p.speed * dt * (p.hits > 0 ? 1.5f : 1); if (p.x < -.2f || p.x > 1.2f) prey.remove(i); } if (t >= LENGTH || arrows <= 0 && t > 1) { boolean falling = false; for (Prey p : prey) falling |= p.down >= 0; if (!falling || t >= LENGTH) over = true; }
    }
    /** Looses an arrow at an animal, or at nothing with null. True when it went home. */
    boolean shoot(Prey p) { if (over || arrows <= 0) return false; arrows--; if (p == null || p.down >= 0) return false; if (++p.hits < TOUGH[p.kind]) return true; p.down = 0; if (p.fawn) fawns++; else { bag[p.kind]++; if (p.kind > 2) hides++; } return true; }
    int count() { int n = 0; for (int b : bag) n += b; return n; }
    long food() { long f = 0; for (int i = 0; i < 6; i++) f += (long) bag[i] * FOOD[i]; return Math.round(f * (1 + land * .35)); }
    long gold() { return Math.round(hides * 14.0 * (1 + land * .3)); }
    /** Brings it all home, once. */
    void settle(Kingdom k) { if (settled) return; settled = true; over = true; k.hunted = k.clock; k.food += food(); k.gold += gold(); k.herd = Math.max(5, k.herd - 3.5 * count() - 8 * fawns); if (fawns > 0) k.mood = Math.max(0, k.mood - 4 * fawns); k.h.walked(6 + count()); }
}
