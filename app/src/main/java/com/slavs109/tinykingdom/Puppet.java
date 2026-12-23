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
    static final class Pose { float legs, arm = .35f, arm2 = -.2f, wrist, tilt, lean, lift, stretch = 1, thrust; boolean blink; }

    private final World world; private final Map<String, Rig> rigs = new HashMap<>(); final Pose pose = new Pose();
    Puppet(World w) { world = w; }

    private Rig rig(String kind) {
        Rig r = rigs.get(kind); if (r != null) return r; r = new Rig(); for (int i = 0; i < 8; i++) { r.front[i] = world.s(kind + "." + PART[i]); r.back[i] = world.s(kind + "." + PART[i] + ".b"); }
        String m = kind.equals("knight") ? "horse" : kind.equals("rider") ? "boar" : null; if (m != null) { r.mounted = true; r.front[MBODY] = world.s(m + ".mbody"); r.back[MBODY] = world.s(m + ".mbody.b"); r.front[MLEG] = world.s(m + ".mleg"); r.back[MLEG] = world.s(m + ".mleg.b"); }
        r.grip = kind.startsWith("spear") || kind.equals("king") || kind.equals("witch") ? POLE : kind.equals("archer") || kind.equals("slinger") ? BOW : kind.equals("woman") || kind.equals("trader") ? CARRY : SWING; rigs.put(kind, r); return r;
    }
    Pose rest(float time, float seed) {
        Pose p = pose; p.legs = 0; p.arm = .35f + .05f * sin(time * 1.9f + seed); p.arm2 = -.18f - .05f * sin(time * 1.7f + seed); p.wrist = 0; p.tilt = .035f * sin(time * 1.3f + seed * 2); p.lean = 0; p.lift = 0; p.thrust = 0;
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

    /** face runs from -1 (left) to 1 (right); passing through zero shows the card edge-on. */
    void draw(Gfx g, String kind, Pose p, float x, float y, float scale, float face, float alpha) {
        Rig r = rig(kind); if (r.front[BODY] == null) return; float f = Math.abs(face) < .07f ? (face < 0 ? -.07f : .07f) : face; g.push(); g.move(x, y - p.lift * scale); g.scale(f * scale, scale * p.stretch); if (p.lean != 0) g.turn(p.lean * 57.3f); all(g, r, r.back, p, alpha); all(g, r, r.front, p, alpha); g.pop();
    }
    private void all(Gfx g, Rig r, Sprite[] s, Pose p, float a) {
        float up = 0; if (r.mounted) { up = -34; float q = p.legs * 1.15f; joint(g, s[MLEG], -28, -34, q, a); joint(g, s[MLEG], 24, -34, -q, a); joint(g, s[MBODY], 0, -52, 0, a); joint(g, s[MLEG], -38, -34, -q, a); joint(g, s[MLEG], 32, -34, q, a); }
        joint(g, s[ARM2], 9, -52 + up, p.arm2, a); if (s[SHIELD] != null) joint(g, s[SHIELD], 14 + 14 * Math.max(0, sin(p.arm2)), -36 + up - 12 * Math.max(0, sin(p.arm2)), 0, a);
        float leg = r.mounted ? .5f : p.legs; joint(g, s[LEG], 6, -26 + up, r.mounted ? leg : -leg, a); joint(g, s[LEG], -6, -26 + up, leg, a); joint(g, s[BODY], 0, -27 + up, 0, a); joint(g, p.blink && s == r.front ? s[BLINK] : s[HEAD], 0, -58 + up, p.tilt, a);
        float arm = p.arm, tool; switch (r.grip) { case POLE: arm = .55f + p.thrust * .75f; tool = -.10f - Math.max(0, p.thrust) * 1.42f + Math.min(0, p.thrust) * .5f; if (p.arm > 2) { arm = p.arm; tool = -.2f; } break; case BOW: arm = p.thrust != 0 ? 1.45f : p.arm + .35f; tool = p.thrust != 0 ? .02f : -.35f; break; case CARRY: tool = 0; break; default: tool = arm - 1.05f - p.wrist; }
        if (s[TOOL] != null) joint(g, s[TOOL], -9 + 21 * sin(arm), -52 + up + 21 * (float) Math.cos(arm), tool, a); joint(g, s[ARM], -9, -52 + up, arm, a);
    }
    private static void joint(Gfx g, Sprite s, float x, float y, float turn, float alpha) { if (s == null) return; if (Math.abs(turn) < .002f) { g.sprite(s, x, y, 1, alpha, false); return; } g.push(); g.move(x, y); g.turn(-turn * 57.2958f); g.sprite(s, 0, 0, 1, alpha, false); g.pop(); }
    static float sin(float v) { return (float) Math.sin(v); }
    static float lerp(float a, float b, float t) { return a + (b - a) * t; }
    static float ease(float t) { t = Math.max(0, Math.min(1, t)); return t * t * (3 - 2 * t); }
    /** Springs past 1 and settles, like card snapping upright. */
    static float spring(float t) { if (t <= 0) return 0; if (t >= 1) return 1; return 1 - (float) (Math.exp(-6.2 * t) * Math.cos(11 * t)); }
}
