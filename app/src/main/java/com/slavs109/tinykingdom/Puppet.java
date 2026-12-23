package com.slavs109.tinykingdom;

import java.util.HashMap;
import java.util.Map;

/** Draws a jointed paper figure. Joints turn continuously, so motion is as smooth as the display. */
final class Puppet {
    private static final int LEG = 0, BODY = 1, ARM = 2, ARM2 = 3, HEAD = 4, BLINK = 5, TOOL = 6, SHIELD = 7, MBODY = 8, MLEG = 9;
    private static final String[] PART = {"leg", "body", "arm", "arm2", "head", "blink", "tool", "shield"};
    private static final int SWING = 0, POLE = 1, BOW = 2, CARRY = 3;
    private static final class Rig { final Sprite[] front = new Sprite[10], back = new Sprite[10]; boolean mounted; int grip; }

    /** Angles in radians; positive swings forward, the way the figure faces. */
    static final class Pose { float legs, arm = .35f, arm2 = -.2f, wrist, tilt, lean, lift, stretch = 1, thrust, roll, shift, big = 1; boolean blink; String wear; }

    private final World world; private final Map<String, Rig> rigs = new HashMap<>(); final Pose pose = new Pose();
    Puppet(World w) { world = w; }

    private Rig rig(String kind) {
        Rig r = rigs.get(kind); if (r != null) return r; r = new Rig(); for (int i = 0; i < 8; i++) { r.front[i] = world.s(kind + "." + PART[i]); r.back[i] = world.s(kind + "." + PART[i] + ".b"); }
        String m = kind.equals("knight") || kind.equals("liegehorse") ? "horse" : kind.equals("rowan") ? "steed" : kind.equals("rider") ? "boar" : null; if (m != null) { r.mounted = true; r.front[MBODY] = world.s(m + ".mbody"); r.back[MBODY] = world.s(m + ".mbody.b"); r.front[MLEG] = world.s(m + ".mleg"); r.back[MLEG] = world.s(m + ".mleg.b"); }
        r.grip = kind.startsWith("spear") || kind.equals("liege") || " king bram0 witch moth baker fisher iris ".contains(" " + kind + " ") ? POLE : " archer slinger wren captain1 liegebow ".contains(" " + kind + " ") ? BOW : " woman trader pip lark quill vesper granny bard ".contains(" " + kind + " ") || kind.startsWith("old") ? CARRY : SWING; rigs.put(kind, r); return r;
    }
    Pose rest(float time, float seed) {
        Pose p = pose; p.legs = 0; p.arm = .35f + .05f * sin(time * 1.9f + seed); p.arm2 = -.18f - .05f * sin(time * 1.7f + seed); p.wrist = 0; p.tilt = .035f * sin(time * 1.3f + seed * 2); p.lean = 0; p.lift = 0; p.thrust = 0; p.roll = 0; p.shift = 0; p.wear = null; p.big = 1;
        p.stretch = 1 + .014f * sin(time * 2.4f + seed); p.blink = (time * .37f + seed * .618f) % 1 < .035f; return p;
    }
    /** gait 0 to 1 blends from standing into the stride, so nobody starts or stops with a jolt. */
    Pose walk(float time, float seed, float step, float gait) {
        Pose p = rest(time, seed); float s = sin(step); p.legs = .62f * s * gait; p.arm += -.42f * s * gait; p.arm2 += .42f * s * gait; p.lift = 3.2f * Math.abs((float) Math.cos(step)) * gait; p.lean = .05f * gait; p.tilt += .04f * sin(step * 2) * gait; return p;
    }
    /** One full strike as u runs 0 to 1; contact is at .55. */
    Pose strike(float time, float seed, float u) {
        Pose p = rest(time, seed); if (u < .42f) { float e = ease(u / .42f); p.arm = lerp(.35f, 2.85f, e); p.lean = -.13f * e; p.wrist = -.3f * e; } else if (u < .55f) { float e = (u - .42f) / .13f; e *= e; p.arm = lerp(2.85f, .95f, e); p.lean = lerp(-.13f, .24f, e); p.wrist = lerp(-.3f, 1.15f, e); } else { float e = ease((u - .55f) / .45f); p.arm = lerp(.95f, .35f, e); p.lean = lerp(.24f, 0, e); p.wrist = lerp(1.15f, 0, e); }
        p.thrust = u < .42f ? -.5f * ease(u / .42f) : u < .55f ? lerp(-.5f, 1, (u - .42f) / .13f) : 1 - ease((u - .55f) / .45f); p.legs = .28f * Math.max(0, p.lean * 4); p.arm2 = -.3f - p.lean; return p;
    }
    Pose cheer(float time, float seed) { Pose p = rest(time, seed); float j = Math.abs(sin(time * 6 + seed)); p.lift = 15 * j; p.arm = 2.5f + .3f * sin(time * 11 + seed); p.arm2 = 2.4f; p.legs = .35f * j; p.stretch = .96f + .07f * j; return p; }

    // ---- acting: each takes a clock and gives a pose, so any figure can do any of them
    Pose wave(float time, float seed) { Pose p = rest(time, seed); p.arm2 = 2.7f + .45f * sin(time * 9 + seed); p.tilt += .08f * sin(time * 4.5f); p.lean = -.04f; return p; }
    Pose dance(float time, float seed) { Pose p = rest(time, seed); float b = time * 5.2f + seed; p.lift = 7 * Math.abs(sin(b)); p.lean = .16f * sin(b * .5f); p.arm = 1.6f + .9f * sin(b); p.arm2 = 1.6f - .9f * sin(b); p.legs = .3f * sin(b); p.tilt = .16f * sin(b * .5f + 1); p.stretch = .95f + .08f * Math.abs(sin(b)); return p; }
    Pose laugh(float time, float seed) { Pose p = rest(time, seed); p.lean = -.10f + .03f * sin(time * 16); p.tilt = .22f + .05f * sin(time * 16); p.stretch = 1 + .03f * sin(time * 16); p.arm = .9f; p.arm2 = .8f; p.blink = true; return p; }
    Pose bow(float time, float seed, float u) { Pose p = rest(time, seed); float e = ease(Math.min(1, u * 2.4f)) * (1 - ease((u - .62f) / .3f)); p.lean = .55f * e; p.tilt -= .25f * e; p.arm = .35f + 1.1f * e; p.arm2 = -.2f - .7f * e; return p; }
    Pose look(float time, float seed) { Pose p = rest(time, seed); p.arm2 = 2.35f; p.tilt = .10f * sin(time * 1.6f + seed); p.lean = .06f + .04f * sin(time * .9f); return p; }
    Pose yawn(float time, float seed, float u) { Pose p = rest(time, seed); float e = sin(Math.min(1, Math.max(0, u)) * 3.1416f); p.arm = .35f + 2.3f * e; p.arm2 = -.2f + 2.4f * e; p.stretch = 1 + .08f * e; p.tilt += .22f * e; p.lean = -.08f * e; p.blink = e > .25f; return p; }
    Pose think(float time, float seed) { Pose p = rest(time, seed); p.arm2 = 1.95f; p.tilt = -.14f + .05f * sin(time * 2.1f); p.lean = -.03f; return p; }
    Pose hop(float time, float seed) { Pose p = rest(time, seed); float j = Math.max(0, sin(time * 5 + seed)); p.lift = 20 * j; p.legs = .4f * j; p.arm = .4f + 1.1f * j; p.arm2 = 1.1f * j; p.stretch = j > 0 ? 1.04f : .93f + .07f * Math.min(1, -4 * sin(time * 5 + seed)); return p; }
    Pose cower(float time, float seed) { Pose p = rest(time, seed); p.stretch = .88f; p.arm = 1.9f; p.arm2 = 1.9f; p.shift = 1.6f * sin(time * 40); p.tilt = -.2f; p.lean = -.12f; return p; }
    Pose block(float time, float seed) { Pose p = rest(time, seed); p.arm2 = 1.35f; p.arm = .9f; p.stretch = .93f; p.lean = -.10f; p.legs = .22f; return p; }
    /** Struck: knocked back and shaken, settling as u runs to 1. */
    Pose hurt(float time, float seed, float u) { Pose p = rest(time, seed); float e = 1 - ease(u); p.lean = -.42f * e; p.tilt = -.35f * e; p.arm = .35f + 1.5f * e; p.arm2 = -.2f + 1.7f * e; p.lift = 9 * e * Math.abs(sin(u * 8)); p.shift = 3 * e * sin(time * 50); p.legs = .35f * e; p.blink = u < .6f; return p; }
    /** Gathers power low, then throws both arms up at u = .55 and holds. */
    Pose cast(float time, float seed, float u) { Pose p = rest(time, seed); if (u < .55f) { float e = ease(u / .55f); p.arm = .35f + .9f * e; p.arm2 = -.2f + 1.3f * e; p.lean = .14f * e; p.stretch = 1 - .09f * e; p.shift = 1.2f * e * sin(time * 44); } else { float e = 1 - ease((u - .85f) / .4f); p.arm = .35f + 2.5f * e; p.arm2 = -.2f + 2.8f * e; p.lean = -.10f * e; p.stretch = 1 + .07f * e; p.lift = 11 * e; } return p; }
    /** Leaps with a full turn in the air and lands the blow at u = .55. */
    Pose leap(float time, float seed, float u) { Pose p = strike(time, seed, u); float q = Math.max(0, Math.min(1, (u - .12f) / .43f)); p.lift = 62 * 4 * q * (1 - q) * .62f; p.roll = 360 * ease(q); p.legs = .5f * sin(q * 3.1416f); return p; }
    Pose whirl(float time, float seed, float u) { Pose p = rest(time, seed); float e = sin(Math.max(0, Math.min(1, u)) * 3.1416f); p.arm = 1.55f; p.arm2 = 1.55f; p.lift = 8 * e; p.stretch = 1 + .05f * e; return p; }

    // ---- mythical creatures
    static final int STAND = 0, FLY = 1, STRIKE = 2;
    private static final Map<String, float[]> JOINT = new HashMap<>();
    /** hind hip x, fore hip x, hip y, head x y, wing x y, tail x y: the same numbers as tools/art/myth.py. */
    static { JOINT.put("dragon", new float[] {-16, 14, -24, 24, -56, -4, -66, -28, -38}); JOINT.put("griffin", new float[] {-24, 18, -28, 26, -58, -2, -60, -34, -48}); JOINT.put("unicorn", new float[] {-24, 20, -36, 28, -60, 0, -60, -36, -58}); JOINT.put("yeti", new float[] {-14, 14, -26, 4, -84, 0, -78, 0, 0}); JOINT.put("leviathan", new float[] {0, 0, 0, 34, -36, 6, -44, -50, -14}); JOINT.put("phoenix", new float[] {-5, 7, -26, 16, -58, 0, -56, -18, -42}); }
    static boolean mythical(String look) { return JOINT.containsKey(look); }
    static boolean winged(String look) { return look.equals("dragon") || look.equals("griffin") || look.equals("phoenix"); }
    /** u runs 0 to 1 through a strike, with contact at .55; it is ignored otherwise. */
    void myth(Gfx g, String kind, int mode, float u, float time, float seed, float x, float y, float step, float gait, float face, float scale, float alpha) {
        float[] j = JOINT.get(kind); if (j == null || world.s(kind + ".body") == null) return; float f = Math.abs(face) < .07f ? (face < 0 ? -.07f : .07f) : face, wing, wing2, head = .05f * sin(time * 1.6f + seed), tail = .16f * sin(time * 2.1f + seed), lift = 0, lean = 0, legs = .5f * sin(step) * gait, reach = 0; boolean yeti = kind.equals("yeti"), sea = kind.equals("leviathan");
        if (winged(kind)) { wing = mode == FLY ? .75f * sin(time * 7.5f + seed) : .10f * sin(time * 1.7f + seed); wing2 = wing; if (mode == FLY) { lift = 5 * sin(time * 7.5f + seed + 2.2f); legs = -.55f; lean = -.10f; } } else if (yeti) { wing = -.05f + .10f * sin(time * 1.9f + seed) + .5f * sin(step) * gait; wing2 = -.05f - .10f * sin(time * 1.7f + seed) - .5f * sin(step) * gait; } else wing = wing2 = .18f * sin(time * 2.6f + seed);
        if (mode == STRIKE) { float a = ease(u / .42f) * (1 - ease((u - .42f) / .13f)), b = ease((u - .42f) / .13f) * (1 - ease((u - .72f) / .28f)); lean += -.20f * a + .26f * b; head += -.35f * a + .40f * b; reach = 16 * b; tail += .5f * a - .4f * b; if (yeti) { wing = -2.6f * a - .9f * b; wing2 = -2.4f * a - .7f * b; } else if (winged(kind)) { wing += .9f * a - .8f * b; wing2 += .9f * a - .8f * b; } lift += 14 * a; }
        if (sea) lift += 3 * sin(time * 1.9f + seed); float breathe = 1 + .018f * sin(time * 2.2f + seed); g.push(); g.move(x + reach * scale * f, y - lift * scale); g.scale(f * scale, scale * breathe); if (lean != 0) g.turn(lean * 57.3f);
        for (int i = 0; i < 2; i++) { String e = i == 0 ? ".b" : ""; Sprite W = world.s(kind + ".wing" + e), L = world.s(kind + ".leg" + e), T = world.s(kind + ".tail" + e), H = world.s(kind + ".head" + e), B = world.s(kind + ".body" + e); if (!kind.equals("unicorn")) joint(g, W, j[5] + 8, j[6], wing2 - (winged(kind) ? .16f : 0), alpha); if (!yeti) joint(g, T, j[7], j[8], tail, alpha); if (sea) { joint(g, H, j[3], j[4], head, alpha); joint(g, B, 0, 0, 0, alpha); joint(g, W, j[5], j[6], wing, alpha); continue; }
            joint(g, L, j[1] - 7, j[2], legs, alpha); joint(g, L, j[0] + 7, j[2], -legs, alpha); joint(g, B, 0, 0, 0, alpha); joint(g, L, j[0], j[2], legs, alpha); joint(g, L, j[1], j[2], -legs, alpha); joint(g, H, j[3], j[4], head, alpha); if (!kind.equals("unicorn")) joint(g, W, j[5], j[6], wing, alpha); }
        g.pop();
    }

    /** face runs from -1 (left) to 1 (right); passing through zero shows the card edge-on. */
    static float size(String kind) { return kind.equals("lark") ? .78f : kind.equals("pip") ? .86f : kind.equals("blot") ? .84f : 1; }
    /** How Bram looks today: he starts as a peasant and is drawn wherever the story says king. */
    String you = "king";
    void draw(Gfx g, String kind, Pose p, float x, float y, float scale, float face, float alpha) {
        if (kind.equals("king")) kind = you;
        scale *= size(kind);
        Rig r = rig(kind); if (r.front[BODY] == null) return; float f = Math.abs(face) < .07f ? (face < 0 ? -.07f : .07f) : face; g.push(); g.move(x + p.shift * scale, y - p.lift * scale); g.scale(f * scale, scale * p.stretch); if (p.lean != 0) g.turn(p.lean * 57.3f); if (p.roll % 360 != 0) { g.move(0, -48); g.turn(p.roll); g.move(0, 48); } all(g, r, r.back, p, alpha); all(g, r, r.front, p, alpha); g.pop();
    }
    private void all(Gfx g, Rig r, Sprite[] s, Pose p, float a) {
        float up = 0; if (r.mounted) { up = -34; float q = p.legs * 1.15f; joint(g, s[MLEG], -28, -34, q, a); joint(g, s[MLEG], 24, -34, -q, a); joint(g, s[MBODY], 0, -52, 0, a); joint(g, s[MLEG], -38, -34, -q, a); joint(g, s[MLEG], 32, -34, q, a); }
        joint(g, s[ARM2], 9, -52 + up, p.arm2, a); if (s[SHIELD] != null) joint(g, s[SHIELD], 14 + 14 * Math.max(0, sin(p.arm2)), -36 + up - 12 * Math.max(0, sin(p.arm2)), 0, a);
        float leg = r.mounted ? .5f : p.legs; joint(g, s[LEG], 6, -26 + up, r.mounted ? leg : -leg, a); joint(g, s[LEG], -6, -26 + up, leg, a); joint(g, s[BODY], 0, -27 + up, 0, a); if (p.big != 1) { g.push(); g.move(0, -58 + up); g.scale(p.big, p.big); joint(g, p.blink && s == r.front ? s[BLINK] : s[HEAD], 0, 0, p.tilt, a); g.pop(); } else joint(g, p.blink && s == r.front ? s[BLINK] : s[HEAD], 0, -58 + up, p.tilt, a); if (p.wear != null) joint(g, world.s(s == r.front ? p.wear : p.wear + ".b"), 0, -58 + up, p.tilt, a);
        float arm = p.arm, tool; switch (r.grip) { case POLE: arm = .55f + p.thrust * .75f; tool = -.10f - Math.max(0, p.thrust) * 1.42f + Math.min(0, p.thrust) * .5f; if (p.arm > 2) { arm = p.arm; tool = -.2f; } break; case BOW: arm = p.thrust != 0 ? 1.45f : p.arm + .35f; tool = p.thrust != 0 ? .02f : -.35f; break; case CARRY: tool = 0; break; default: tool = arm - 1.05f - p.wrist; }
        if (s[TOOL] != null) joint(g, s[TOOL], -9 + 21 * sin(arm), -52 + up + 21 * (float) Math.cos(arm), tool, a); joint(g, s[ARM], -9, -52 + up, arm, a);
    }
    /** Animals: hip height, then the hips of the hind and fore legs. */
    private static final Map<String, float[]> BEAST = new HashMap<>();
    static { BEAST.put("sheep", new float[] {16, -15, 9}); BEAST.put("cow", new float[] {20, -25, 15}); BEAST.put("pig", new float[] {11, -16, 14}); BEAST.put("hen", new float[] {9, -3, 4}); BEAST.put("duck", new float[] {9, -3, 4}); BEAST.put("dog", new float[] {13, -15, 9}); BEAST.put("cat", new float[] {11, -10, 7}); BEAST.put("deer", new float[] {26, -17, 9}); BEAST.put("wolf", new float[] {17, -20, 12}); BEAST.put("boarling", new float[] {12, -20, 16}); BEAST.put("pheasant", new float[] {9, -4, 4}); BEAST.put("fox", new float[] {12, -14, 8}); BEAST.put("rabbit", new float[] {8, -10, 6}); BEAST.put("hedgehog", new float[] {6, -12, 8}); BEAST.put("owl", new float[] {6, -6, 6}); }
    void beast(Gfx g, String kind, float time, float seed, float x, float y, float step, float gait, float face, float scale, boolean afloat) {
        float[] b = BEAST.get(kind); float q = .5f * sin(step) * gait, f = Math.abs(face) < .07f ? (face < 0 ? -.07f : .07f) : face, dip = afloat ? 1.5f * sin(time * 1.8f + seed) + 8 : -1.6f * Math.abs(sin(step)) * gait; boolean two = kind.equals("hen") || kind.equals("duck") || kind.equals("owl") || kind.equals("pheasant"); if (kind.equals("rabbit") || kind.equals("owl")) dip = -9 * Math.max(0, sin(step * 1.4f)) * gait; g.push(); g.move(x, y + dip); g.scale(f * scale, scale * (1 + .015f * sin(time * 2.2f + seed)));
        for (int i = 0; i < 2; i++) { String e = i == 0 ? ".b" : ""; Sprite leg = world.s(kind + ".mleg" + e); if (!afloat) { joint(g, leg, b[2], -b[0], two ? -q : q, 1); joint(g, leg, b[1], -b[0], -q, 1); if (!two) { joint(g, leg, b[2] - 7, -b[0], -q, 1); joint(g, leg, b[1] + 7, -b[0], q, 1); } } float peck = kind.equals("hen") && gait < .1f && (time * .5f + seed) % 1 < .3f ? -.35f * Math.abs(sin(time * 9)) : 0; joint(g, world.s(kind + ".mbody" + e), 0, 0, peck, 1); }
        g.pop();
    }
    private static void joint(Gfx g, Sprite s, float x, float y, float turn, float alpha) { if (s == null) return; if (Math.abs(turn) < .002f) { g.sprite(s, x, y, 1, alpha, false); return; } g.push(); g.move(x, y); g.turn(-turn * 57.2958f); g.sprite(s, 0, 0, 1, alpha, false); g.pop(); }
    static float sin(float v) { return (float) Math.sin(v); }
    static float lerp(float a, float b, float t) { return a + (b - a) * t; }
    static float ease(float t) { t = Math.max(0, Math.min(1, t)); return t * t * (3 - 2 * t); }
    /** Springs past 1 and settles, like card snapping upright. */
    static float spring(float t) { if (t <= 0) return 0; if (t >= 1) return 1; return 1 - (float) (Math.exp(-6.2 * t) * Math.cos(11 * t)); }
}
