package com.slavs109.tinykingdom;

import java.util.ArrayList;
import java.util.List;
import java.util.Random;

/** The paper theatre: plays a Battle turn by turn. Tap as the ring closes to strike harder or block. */
final class Stage {
    static final int OPEN = 0, CHOOSE = 1, AIM = 2, ACT = 3, FOE = 4, BOW = 5, DONE = 6, MAGIC = 7, CALL = 8, SIT = 9, TICK = 10;
    static final float LEN = 1.45f, HIT = .78f, LATE = .11f;
    /** AIM holds an order for a squad, or CAST + n for a spell. */
    private static final int CAST = 100;

    final Battle b; private final World world; private final Platform os; private final Ui ui; private final Puppet dolls; private final Random rnd = new Random(3);
    int phase = OPEN, who, cmd, target; float t, time; boolean auto, fast; private float tap = -1, curtain = 1, shake, noteT, hold, punch, slow, flashT, cut; private double timing = 1; private boolean struck, sitting, launched; private int foeAim = -1, menu, noteColor, flashColor, spell; private String note = "", cutName = "", cutFace = "", cutSub = ""; private Heroes.Move act;
    private List<Battle.Blow> blows;
    private final float[] flash = new float[8], shownHp = new float[8], icy = new float[8];
    float vw = 400, vh = 800; private float ground, unit = 1;

    Stage(Battle b, World world, Platform os, Ui ui) { this.b = b; this.world = world; this.os = os; this.ui = ui; dolls = world.dolls; prepare(os, world, country(b.land)); os.ready("magic"); os.ready("myth"); java.util.Arrays.fill(shownHp, 1); }
    private void sound(String s, float v) { os.sound(s, v * world.sfx); }

    // ------------------------------------------------------------------ flow
    void update(float dt) {
        if (hold > 0) { hold -= dt; return; }      // a beat of stillness when a blow lands
        dt *= (fast ? 1.8f : 1) * (auto ? 1.35f : 1) * (slow > 0 ? .35f : 1); slow -= dt; time += dt; if (cut > 0) { cut -= dt; bits(dt); return; } t += dt; shake = Math.max(0, shake - dt * 3); punch = Math.max(0, punch - dt * 2.6f); flashT = Math.max(0, flashT - dt * 3.2f); noteT -= dt; bits(dt);
        for (int i = 0; i < 8; i++) { flash[i] = Math.max(0, flash[i] - dt * 2.4f); Battle.Squad s = squad(i); if (s != null) { float v = (float) (s.hp / s.full()); shownHp[i] += (v - shownHp[i]) * Math.min(1, dt * 7); icy[i] += ((s.alive() && s.stun > 0 ? 1 : 0) - icy[i]) * Math.min(1, dt * 6); embers(i, s, dt); } }
        curtain += ((phase == DONE || phase == BOW && t > 2.1f ? 1 : 0) - curtain) * Math.min(1, dt * 4.5f);
        switch (phase) {
            case OPEN: if (t > 1.5f) turn(0); break;
            case CHOOSE: if (auto && t > .16f) { if (b.canCall()) { call(); break; } int w = b.wish(); if (w >= 0) { cast(w, -1); break; } int[] o = b.suggest(who); command(o[0], o[1]); } break;
            case ACT: case FOE: case MAGIC: case CALL: if (!launched && t > hit() * .55f) { launched = true; launch(); } if (!struck && t >= hit() + (timed() ? LATE : 0)) land(); if (t >= len()) next(); break;
            case SIT: if (t > .8f) next(); break;
            case TICK: if (t > .75f) after(); break;
            case BOW: if (b.won() && (int) ((t - dt) * 7) != (int) (t * 7) && t < 2.2f) confetti(rnd.nextFloat() * vw, vh * .15f, 6); if (t > 2.8f) { phase = DONE; t = 0; } break;
            default:
        }
    }
    private float hit() { return phase == CALL ? 1.25f : phase == MAGIC ? .85f : HIT; }
    private float len() { return phase == CALL ? 2.4f : phase == MAGIC ? 1.7f : LEN + (act != null && act.aim != Heroes.ONE && phase == ACT ? .2f : 0); }
    private void go(int p) { phase = p; t = 0; tap = -1; timing = 1; struck = launched = false; blows = null; act = null; }
    private void turn(int i) { while (i < b.us.length && !b.us[i].alive()) i++; if (b.over()) { finish(); return; } if (i >= b.us.length) { foe(0); return; } who = i; sitting = true; if (b.skips(b.us[i])) { go(SIT); say(b.us[i].name + (b.us[i].hero < 0 ? " cannot move!" : " can't move!"), 0xffbfe6ff); return; } sitting = false; menu = 0; go(CHOOSE); }
    private void foe(int i) {
        while (i < b.them.length && !b.them[i].alive()) i++; if (b.over()) { finish(); return; }
        if (i >= b.them.length) { List<Battle.Blow> burn = b.nextRound(); go(TICK); for (Battle.Blow q : burn) show(q, .7f); if (!burn.isEmpty()) { sound("wood", .6f); return; } after(); return; }
        who = i; if (b.skips(b.them[i])) { go(SIT); sitting = false; phase = SIT; say(b.them[i].name + " can't move!", 0xffbfe6ff); foeAim = -2; return; } foeAim = b.foeTarget(i); go(FOE); if (b.sweeps(i)) { act = Battle.curse(b.them[i]); cutIn(b.them[i].look, b.them[i].name, "A blow for everyone!", .75f); }
    }
    private void after() { if (b.over()) { finish(); return; } say("Round " + b.round, 0xffffffff); turn(0); }
    private void next() { if (phase == MAGIC || phase == CALL) { if (b.over()) finish(); else { go(CHOOSE); menu = 0; } } else if (phase == ACT || phase == SIT && sitting) turn(who + 1); else foe(who + 1); }
    private void finish() { go(BOW); say(b.won() ? b.floor > 0 ? "Floor " + b.floor + " cleared!" : "Victory!" : b.fled ? "Retreat!" : "Defeated...", b.won() ? 0xffffdc6b : 0xffd8d8ff); if (b.won()) sound("achievement", .7f); else sound("defeat", .8f); }
    private int foesLeft() { int n = 0; for (Battle.Squad s : b.them) if (s.alive()) n++; return n; }
    void command(int c, int aim) {
        if (phase != CHOOSE || !b.can(who, c)) return; if (c == Battle.SPECIAL) c = Battle.MORE; cmd = c; if (b.needsTarget(who, c) && aim < 0 && foesLeft() > 1) { phase = AIM; t = 0; return; } aim(aim < 0 ? b.firstFoe() : aim);
    }
    void cast(int s, int aim) { if (phase != CHOOSE || !b.canCast(s)) return; cmd = CAST + s; if (Heroes.SPELL[s].aim == Heroes.ONE && aim < 0 && foesLeft() > 1 && !auto) { phase = AIM; t = 0; return; } aim(aim < 0 ? b.firstFoe() : aim); }
    void call() { if (phase != CHOOSE || !b.canCall()) return; target = Heroes.CALL[b.pet].aim == Heroes.ONE ? strongest() : b.firstFoe(); go(CALL); act = Heroes.CALL[b.pet]; cutIn(Heroes.MYTH[b.pet], act.name + "!", act.gives, 1.05f); }
    private int strongest() { int n = b.firstFoe(); for (int i = 0; i < b.them.length; i++) if (b.them[i].hp > b.them[n].hp) n = i; return n; }
    void aim(int i) {
        target = i; int c = cmd; if (c >= CAST) { spell = c - CAST; go(MAGIC); act = Heroes.SPELL[spell]; if (act.cost >= 4) cutIn(b.us[heroAt()].look, act.name + "!", act.gives, .8f); else say(act.name + "!", 0xffe4c8ff); sound("open", .7f); return; }
        go(ACT); cmd = c; act = b.move(who, c); Battle.Squad s = b.us[who]; if (act != null && s.hero >= 0) cutIn(s.look, act.name + "!", act.gives, .85f); else if (act != null) say(act.name + "!", 0xffffffff); if (c == Battle.GUARD || c == Battle.RALLY) sound(c == Battle.RALLY ? "recruit" : "open", .6f); else sound(s.kind == Battle.BOW ? "open" : "march", .5f);
    }
    private int heroAt() { for (int i = 0; i < b.us.length; i++) if (b.us[i].hero >= 0) return i; return 0; }
    private void cutIn(String look, String name, String sub, float seconds) { cut = seconds; cutTotal = seconds; cutFace = look; cutName = name; cutSub = sub; sound("recruit", .6f); os.haptic(1); } private float cutTotal = 1;
    boolean timed() { return phase == FOE || phase == ACT && (cmd == Battle.ATTACK || act != null && act.power > 0); }
    /** A tap anywhere while a blow is on its way. */
    void tap() { if (cut > 0 || !timed() || tap >= 0 || struck || t <= .22f) return; tap = t; float e = Math.abs(t - HIT); boolean foe = phase == FOE; if (e < .085f) { timing = foe ? .65 : 1.3; say(foe ? "Perfect block!" : "Perfect!", 0xffffdc6b); sound("coin", .8f); } else if (e < .19f) { timing = foe ? .82 : 1.15; say(foe ? "Blocked!" : "Good!", 0xffb9f0a0); sound("tap", .8f); } else say("Too soon", 0xffd8d8ff); os.haptic(1); }
    void flee() { if (phase == CHOOSE || phase == AIM) { b.fled = true; finish(); } }
    /** Ends the show at once; the rules play out the rest. */
    void skip() { b.finish(); phase = DONE; }

    // ------------------------------------------------------------------ blows and what they look like
    private String style() { return act != null ? act.fx : phase == FOE ? "slash" : b.us[who].kind == Battle.BOW ? "arrows" : "slash"; }
    /** Things that have to travel set off a little before the blow. */
    private void launch() {
        String f = style(); boolean foe = phase == FOE; int side = foe ? 0 : 4; Battle.Squad[] line = foe ? b.us : b.them; if (act == null || act.power <= 0 && !foe) { if (act != null && act.aim == Heroes.OURS) for (int i = 0; i < b.us.length; i++) if (b.us[i].alive()) add("rune", x(i), y(i) - 6, 0, 0, 0, .9f, .25f, .75f, 90, .26f); return; }
        boolean many = foe || act.aim == Heroes.FOES; if (f.equals("wave")) { for (int i = 0; i < 3; i++) add("wave", foe ? vw + 90 : -90, y(side + Math.min(line.length - 1, i)) - 4, foe ? -vw * 1.7f : vw * 1.7f, 0, 0, 1.0f, 1.0f + .15f * i, 1.2f, 0, 1).flip = foe; sound("food", .9f); return; }
        for (int i = 0; i < line.length; i++) if (line[i].alive() && (many || i == target)) { float X = x(side + i), Y = y(side + i) - 46 * unit * size(side + i), d = hit() - t + .02f;
            switch (f) { case "star": { float sx = X + (foe ? 150 : -150); add("rock", sx, Y - 420, (X - sx) / d, 420 / d, 0, d, .9f, 1.35f, 300, 1).glow = 0xff9a3a; break; } case "fire": { float sx = foe ? x(4 + who) : phase == CALL ? vw * .34f : x(phase == MAGIC ? heroAt() : who), sy = (foe ? y(4 + who) : phase == CALL ? ground - 60 : y(phase == MAGIC ? heroAt() : who)) - 60 * unit; for (int j = 0; j < 4; j++) { Bit q = add("flame", sx, sy, (X - sx) / d, (Y - sy) / d, 0, d, .5f + .15f * j, 1.0f, 0, 1); q.delay = j * .035f; q.glow = 0xff8a2a; } break; } case "ice": for (int j = 0; j < 5; j++) { Bit q = add("ice", X + rnd(-34, 34), Y - 260 - 30 * j, 0, 280 / d, 0, d, .8f, 1, 0, 1); q.delay = j * .02f; } break; default: }
        }
    }
    private void land() {
        struck = true; boolean ours = phase != FOE; blows = phase == ACT ? b.order(who, cmd, target, timing) : phase == FOE ? b.foeActs(who, foeAim, timing) : phase == MAGIC ? b.cast(spell, target) : b.call(target);
        if (phase == ACT && act == null && cmd != Battle.ATTACK) { boolean heal = cmd == Battle.RALLY; if (!heal) pop("i_shield", "", x(who), y(who) - 96 * unit, 0, -30, .9f, 34); say(heal ? "Rally!" : "On guard", 0xffffffff); }
        boolean won = b.won(), hurt = false; String f = style(); for (Battle.Blow q : blows) { show(q, 1); hurt |= !q.heal; int n = at(q.on); if (!q.heal && n >= 0) burst(f, x(n), y(n) - 46 * unit * size(n), q.crit ? 1.4f : 1); }
        if (act != null && (act.shield > 0 || act.guard || act.fury > 0)) for (int i = 0; i < b.us.length; i++) if (b.us[i].alive()) burst(act.shield > 0 || act.guard ? "shield" : "rally", x(i), y(i) - 46 * unit, 1);
        if (!hurt) { sound("upgrade", .5f); return; } shake = 1; punch = 1; hold = .06f; boolean big = act != null && (act.cost >= 4 || phase == CALL); if (big) { flashT = 1; flashColor = f.equals("ice") ? 0xd8f4ff : f.equals("ink") ? 0x3d3358 : 0xfff3c8; hold = .11f; sound("crash", .8f); } if (won) { slow = .55f; hold = .14f; }
        sound(f.equals("arrows") ? "wood" : f.equals("bolt") ? "crash" : f.equals("ice") ? "pick" : f.equals("fire") || f.equals("star") ? "crash" : "sword" + (1 + rnd.nextInt(3)), .8f); os.haptic(big || timing > 1.2 || timing < .7 ? 2 : 1);
    }
    private int at(Battle.Squad s) { for (int i = 0; i < 8; i++) if (squad(i) == s) return i; return -1; }
    private void show(Battle.Blow q, float k) {
        int n = at(q.on); if (n < 0) return; float X = x(n), Y = y(n) - 52 * unit * size(n);
        if (q.heal) { if (q.damage > 0) pop(null, "+" + q.damage, X, Y - 20, 0, -34, 1.1f, 22).tint = 0xffb9f0a0; for (int i = 0; i < 6; i++) add(i % 2 == 0 ? "heart" : "spark", X + rnd(-26, 26), Y + rnd(0, 40), 0, rnd(-90, -40), 0, rnd(.7f, 1.2f), .55f, .3f, 0, 1).delay = i * .05f; if (q.mark.equals("back")) { pop(null, "Back again!", X, Y - 46, 0, -20, 1.2f, 17); burst("holy", X, Y, 1); } return; }
        flash[n] = 1; if (q.damage == 0) pop(null, "Shielded", X, Y - 20, 0, -26, .9f, 16); else pop("boom", "" + q.damage, X, Y, 0, -18, .75f, k * (1 + (q.edge > 1 ? .25f : 0) + (q.crit ? .45f : 0))); if (q.crit) pop(null, "Critical!", X, Y - 58, 0, -30, 1.0f, 19).tint = 0xffffdc6b; else if (q.edge > 1) pop(null, "Strong!", X, Y - 44, 0, -26, .9f, 15); else if (q.edge < 1) pop(null, "Weak", X, Y - 40, 0, -20, .9f, 13);
        if (!q.mark.isEmpty() && k == 1) { String w = q.mark.equals("burn") ? "Burning!" : q.mark.equals("weak") ? "Weakened!" : q.mark.equals("frozen") ? "Frozen!" : "Stunned!"; Bit c = pop(null, w, X, Y + 34, 0, -12, 1.2f, 15); c.tint = q.mark.equals("burn") ? 0xffffb27a : q.mark.equals("frozen") ? 0xffbfe6ff : 0xffe4c8ff; c.delay = .25f; }
        if (k < 1) for (int i = 0; i < 5; i++) add("flame", X + rnd(-22, 22), Y + 36, 0, rnd(-120, -60), 0, .6f, .6f, .2f, 0, 1); confetti(X, Y, q.crit ? 12 : 6); for (int m = 0; m < Math.min(3, q.fell); m++) if (!Puppet.mythical(q.on.look)) { Bit c = add("@" + q.on.look, X + (m - 1) * 16, y(n), n >= 4 ? 52 : -52, -140, 330, 1, size(n), size(n), n >= 4 ? 230 : -230, 1); c.flip = n < 4; }
    }
    /** The look of each kind of magic as it lands. */
    private void burst(String f, float X, float Y, float k) {
        int n = (int) ((world.quality + 2) * 4 * k);
        switch (f) {
            case "fire": for (int i = 0; i < n; i++) { Bit q = add("flame", X + rnd(-34, 34), Y + rnd(-10, 44), rnd(-50, 50), rnd(-190, -60), -40, rnd(.45f, 1.0f), rnd(.5f, 1.1f), .1f, rnd(-60, 60), 1); q.glow = 0xff8a2a; q.delay = i * .012f; } break;
            case "star": for (int i = 0; i < n; i++) { float a = rnd(0, 6.28f), v = rnd(90, 300); add(i % 3 == 0 ? "flame" : "spark", X, Y, (float) Math.cos(a) * v, (float) Math.sin(a) * v, 160, rnd(.5f, 1.1f), .9f, .2f, rnd(-400, 400), 1).glow = 0xffc04a; } shake = 1.6f; break;
            case "ice": for (int i = 0; i < n; i++) { float a = rnd(0, 6.28f), v = rnd(60, 220); add(i % 2 == 0 ? "ice" : "flake", X, Y, (float) Math.cos(a) * v, (float) Math.sin(a) * v - 40, 240, rnd(.5f, 1.1f), rnd(.35f, .8f), .3f, rnd(-300, 300), 1); } break;
            case "bolt": { Bit q = add("bolt", X, Y - 70, 0, 0, 0, .34f, 2.3f * unit, 2.3f * unit, 0, 1); q.glow = 0xffe14a; Bit z = add("bolt", X + 18, Y - 60, 0, 0, 0, .26f, 1.7f * unit, 1.7f * unit, 0, 1); z.delay = .1f; z.flip = true; flashT = Math.max(flashT, .7f); flashColor = 0xfffbd0; for (int i = 0; i < n / 2; i++) { float a = rnd(0, 6.28f); add("spark", X, Y + 20, (float) Math.cos(a) * 170, (float) Math.sin(a) * 120 - 50, 260, .6f, .6f, .2f, 300, 1); } break; }
            case "holy": for (int i = 0; i < 5; i++) { Bit q = add("ray", X, Y + 46, 0, 0, 0, .8f, 1.1f, 1.3f, 0, .75f); q.rot = -50 + 25 * i; } for (int i = 0; i < n; i++) add("spark", X + rnd(-36, 36), Y + rnd(-20, 46), 0, rnd(-150, -50), 0, rnd(.6f, 1.2f), .8f, .1f, 200, 1).glow = 0xffe27a; break;
            case "ink": for (int i = 0; i < n; i++) { float a = rnd(0, 6.28f), v = rnd(40, 200); add("ink", X, Y, (float) Math.cos(a) * v, (float) Math.sin(a) * v - 60, 320, rnd(.6f, 1.1f), rnd(.4f, 1.1f), .3f, rnd(-90, 90), 1); } break;
            case "leaf": for (int i = 0; i < n; i++) { float a = i * .9f; add("leaf", X + (float) Math.cos(a) * 30, Y, (float) Math.cos(a) * 110, rnd(-150, 30), 90, rnd(.8f, 1.4f), rnd(.6f, 1.1f), .5f, rnd(-400, 400), 1); } break;
            case "feather": case "arrows": for (int i = 0; i < n * 2 / 3; i++) add(f.equals("feather") ? "feather" : "spark", X + rnd(-20, 20), Y + rnd(-20, 20), rnd(-130, 130), rnd(-160, 20), 170, rnd(.6f, 1.2f), .7f, .4f, rnd(-300, 300), 1); break;
            case "storm": { add("wind", X, Y, 0, -10, 0, 1.0f, .9f * unit, 1.5f * unit, 0, .95f); for (int i = 0; i < n; i++) { float a = rnd(0, 6.28f); Bit q = add("sheet", X + (float) Math.cos(a) * 40, Y + rnd(-50, 40), (float) Math.cos(a) * 190, rnd(-160, 40), 60, rnd(.7f, 1.3f), .8f, .6f, rnd(-700, 700), 1); q.delay = i * .012f; } break; }
            case "wind": add("wind", X, Y, 0, 0, 0, .9f, .8f, 1.5f, 0, .95f); for (int i = 0; i < n; i++) add("feather", X, Y, rnd(-190, 190), rnd(-190, 40), 160, 1, .8f, .5f, rnd(-400, 400), 1); break;
            case "wave": for (int i = 0; i < n; i++) add("drop", X + rnd(-30, 30), Y + 20, rnd(-120, 160), rnd(-240, -60), 520, .9f, rnd(3, 7), 2, 0, 1); break;
            case "shield": add("bubble", X, Y, 0, 0, 0, .8f, .3f, 1.15f * unit, 0, 1); break;
            case "rally": for (int i = 0; i < 7; i++) add("spark", X + rnd(-26, 26), Y + 44, 0, rnd(-190, -90), 0, .8f, .8f, .1f, 200, 1).glow = 0xffb84a; break;
            case "charge": case "quake": for (int i = 0; i < n; i++) add("puff", X + rnd(-30, 30), Y + 44, rnd(-140, 140), rnd(-70, -10), 0, rnd(.4f, .9f), .5f, 1.1f, 0, .9f); add("slash", X, Y, 0, 0, 0, .22f, 1.3f * k, 1.7f * k, 0, 1); break;
            default: { Bit q = add("slash", X, Y, 0, 0, 0, .24f, 1.0f * k, 1.6f * k, 0, 1); q.rot = rnd(-40, 30); q.flip = phase == FOE; if (k > 1 || timing > 1.2) { Bit z = add("slash", X, Y, 0, 0, 0, .24f, 1.0f, 1.6f, 0, 1); z.rot = 70; z.delay = .07f; } }
        }
    }
    private void embers(int i, Battle.Squad s, float dt) { if (!s.alive() || phase == OPEN || phase >= BOW && phase <= DONE) return; float X = x(i), Y = y(i); if (s.burn > 0 && rnd.nextFloat() < dt * 9) add("flame", X + rnd(-24, 24), Y - rnd(0, 50) * unit, rnd(-8, 8), -60, 0, .55f, .45f, .1f, 0, .95f); if (s.fury > 0 && rnd.nextFloat() < dt * 5) add("spark", X + rnd(-26, 26), Y - 6, 0, -90, 0, .7f, .5f, .1f, 200, 1); if (s.weak > 0 && rnd.nextFloat() < dt * 4) add("ink", X + rnd(-22, 22), Y - 84 * unit * size(i), 0, 50, 60, .8f, .28f, .15f, 0, .9f); }

    // ---- loose bits of paper: sprites, confetti, falling soldiers and words
    private static final class Bit { String s, text = ""; float x, y, vx, vy, g, life, full, s0, s1, rot, spin, a, delay; boolean flip; int glow, tint = 0xffffffff, col; }
    private final List<Bit> bits = new ArrayList<>(); private final List<Bit> spare = new ArrayList<>();
    private float rnd(float a, float c) { return a + rnd.nextFloat() * (c - a); }
    private Bit add(String s, float x, float y, float vx, float vy, float g, float life, float s0, float s1, float spin, float alpha) { Bit q = spare.isEmpty() ? new Bit() : spare.remove(spare.size() - 1); q.s = s; q.text = ""; q.x = x; q.y = y; q.vx = vx; q.vy = vy; q.g = g; q.life = q.full = life; q.s0 = s0; q.s1 = s1; q.rot = 0; q.spin = spin; q.a = alpha; q.delay = 0; q.flip = false; q.glow = 0; q.tint = 0xffffffff; q.col = 0; if (bits.size() > 260) spare.add(bits.remove(0)); bits.add(q); return q; }
    private Bit pop(String sprite, String text, float x, float y, float vx, float vy, float life, float size) { Bit q = add(sprite == null ? "$" : sprite, x, y, vx, vy, 0, life, size, size, 0, 1); q.text = text; return q; }
    private void confetti(float x, float y, int n) { for (int k = 0; k < n; k++) { float a = rnd(0, 6.28f), v = rnd(60, 190); Bit q = add("#", x, y, (float) Math.cos(a) * v, (float) Math.sin(a) * v - 70, 260, 1.2f, 1, 1, rnd(300, 800), 1); q.rot = rnd(0, 360); q.col = PAPER[rnd.nextInt(5)]; } }
    private void bits(float dt) { for (int i = bits.size() - 1; i >= 0; i--) { Bit q = bits.get(i); if (q.delay > 0) { q.delay -= dt; continue; } q.life -= dt; if (q.life <= 0) { spare.add(bits.remove(i)); continue; } q.x += q.vx * dt; q.y += q.vy * dt; q.vy += q.g * dt; q.rot += q.spin * dt; } }
    private static final int[] PAPER = {0xffe2483d, 0xffffc83a, 0xff3f7fd6, 0xff4fae4d, 0xffffffff};
    private void drawBits(Gfx g, boolean under) {
        for (int i = 0; i < bits.size(); i++) { Bit q = bits.get(i); if (q.delay > 0 || q.s.equals("rune") != under) continue; float u = 1 - q.life / q.full, a = Math.min(1, q.life / q.full * 3) * q.a, z = q.s0 + (q.s1 - q.s0) * u, in = Puppet.spring(Math.min(1, (q.full - q.life) * 5));
            switch (q.s.charAt(0)) {
                case '#': g.push(); g.move(q.x, q.y); g.turn(q.rot * .6f); g.scale(1, Puppet.sin(q.rot * .06f)); g.rect(-4, -3, 4, 3, World.fade(q.col, a)); g.pop(); continue;
                case '@': { g.push(); g.move(q.x, q.y - 30 * unit); g.turn(q.rot); Puppet.Pose p = dolls.rest(0, 0); p.arm = 2.2f; p.arm2 = 2; p.legs = .4f; dolls.draw(g, q.s.substring(1), p, 0, 30 * unit, unit * z, q.flip ? 1 : -1, a); g.pop(); continue; }
                case '$': g.push(); g.move(q.x, q.y); g.scale(in, in); g.text(q.text, 0, 0, z, World.fade(q.tint, a), Gfx.CENTER, Gfx.TITLE, World.fade(Ui.EDGE, a)); g.pop(); continue;
                default: }
            if (q.s.startsWith("i_")) { ui.icon(g, q.s.substring(2), q.x, q.y, z * in); continue; } if (q.s.equals("drop")) { g.circle(q.x, q.y, z, World.fade(0xff8fd6f5, a)); continue; }
            if (q.glow != 0 && world.quality > 1) g.glow(q.x, q.y, 46 * z, q.glow, a * .5f); if (q.s.equals("boom")) { g.push(); g.move(q.x, q.y); g.scale(in, in); g.turn(8 * (1 - in)); g.sprite(world.s("boom"), 0, 0, .74f * z, a, false); g.text(q.text, 0, 8, 23 * Math.min(1.25f, z), World.fade(0xffffffff, a), Gfx.CENTER, Gfx.TITLE, World.fade(Ui.EDGE, a)); g.pop(); continue; }
            Sprite s = world.s(q.s); if (s == null || !os.ready(s.page)) continue; g.push(); g.move(q.x, q.y); if (under) g.scale(1, .36f); if (q.rot != 0) g.turn(q.rot); g.sprite(s, 0, 0, z * unit, a, q.flip); g.pop(); }
    }

    // ------------------------------------------------------------------ places: 0-3 ours, 4-7 theirs
    private Battle.Squad squad(int n) { Battle.Squad[] l = n < 4 ? b.us : b.them; int i = n % 4; return i < l.length ? l[i] : null; }
    private float size(int n) { Battle.Squad s = squad(n); return s == null ? 1 : s.myth ? 1.2f : s.boss ? 1.65f : s.hero >= 0 ? s.look.equals("rowan") ? 1.05f : 1.22f : 1; }
    private float x(int n) { int i = n % 4, c = (n < 4 ? b.us : b.them).length; boolean wide = vw > vh; float in = wide ? vw * .14f : vw * .10f, off = wide ? (c == 1 ? .10f : .20f - i * .30f / (c + 1)) * vw : (c == 1 ? .5f : i % 2 == 0 ? .30f : .80f) * vw * .30f; return n < 4 ? in + off : vw - in - off; }
    private float y(int n) { int c = (n < 4 ? b.us : b.them).length; float first = ground + (vw > vh ? 24 : 22), last = vh - ui.inB - (vw > vh ? 164 : 262); return c == 1 ? (first + last) / 2 : first + (last - first) * (n % 4) / (c - 1); }

    // ------------------------------------------------------------------ drawing, in dp
    void draw(Gfx g, float w, float h, float top, float bottom) {
        vw = w; vh = h; boolean wide = w > h; ground = wide ? h * .40f : Math.min(h * .48f, h - ui.inB - 420); unit = wide ? .66f : World.clamp(w / 411, .8f, 1.5f) * .66f; float k = shake > 0 ? Puppet.sin(time * 60) * shake * 4 : 0, z = 1 + .05f * punch * punch + (phase == CALL ? .05f * Puppet.ease(t / .6f) * (1 - Puppet.ease((t - 1.9f) / .4f)) : 0), fx = w * (phase == FOE ? .35f : .62f), fy = ground + 40;
        g.push(); g.move(fx + k, fy + k * .4f); g.scale(z, z); g.move(-fx, -fy); scene(g, w, h, ground, time, world, country(b.land), phase == MAGIC || phase == CALL ? .55f * Puppet.ease(t * 3) * (1 - Puppet.ease((t - len() + .35f) * 3)) : 0); drawBits(g, true); int[] ord = {0, 4, 1, 5, 2, 6, 3, 7}; int actor = phase == ACT ? who : phase == FOE ? 4 + who : -1; for (int n : ord) if (n != actor) group(g, n); if (actor >= 0) group(g, actor);
        if (phase == CALL) creature(g); for (int n : ord) { status(g, n); meter(g, n); } drawBits(g, false); aimRing(g); g.pop(); if (flashT > 0) g.rect(0, 0, w, h, World.fade(0xff000000 | flashColor, flashT * flashT * .36f)); curtains(g, world, w, h, curtain, time); hud(g, top, bottom); if (cut > 0) cutScene(g, w, h);
    }
    /** A strip of card slides across with a portrait and the name of the move. */
    private void cutScene(Gfx g, float w, float h) {
        float in = Puppet.ease((cutTotal - cut) * 6), out = Puppet.ease(cut * 6), q = in * out, y = h * .40f, hh = Math.min(74, h * .17f); g.rect(0, 0, w, h, World.fade(0xb0301c30, q)); g.push(); g.move(w / 2, y); g.turn(-5); g.scale(1, q); g.rect(-w, -hh - 7, w, hh + 7, 0xffffffff); boolean foe = phase == FOE; g.rect(-w, -hh, w, hh, foe ? 0xffb04a5f : phase == CALL ? 0xff2fa7a0 : phase == MAGIC ? 0xff8a55c4 : 0xffe2483d);
        for (int i = 0; i < 16; i++) { float X = ((i * 137.5f + time * (foe ? -900 : 900)) % (w * 2) + w * 2) % (w * 2) - w, Y = -hh + 8 + i * 29.7f % (2 * hh - 16); g.line(X, Y, X + 90, Y, 3, 0x50ffffff); } g.pop();
        float s = (1 - in) * (foe ? w : -w) + (1 - out) * (foe ? -w : w), fs = hh * 1.75f, fx = w / 2 + (foe ? 1 : -1) * Math.min(w * .27f, 190) + s, u = (cutTotal - cut) / .5f; g.push(); g.clip(0, y - hh * 1.5f, w, y + hh + 4); if (Puppet.mythical(cutFace)) dolls.myth(g, cutFace, Puppet.STRIKE, Math.min(1, u * .7f), time, 0, fx, y + hh + 6, 0, 0, foe ? -1 : 1, fs / 92, 1); else dolls.draw(g, cutFace, dolls.cast(time, 0, Math.min(.84f, u)), fx, y + hh + fs * .34f, fs / 66 / Puppet.size(cutFace), foe ? -1 : 1, 1); g.pop();
        float tx = w / 2 + (foe ? -1 : 1) * Math.min(w * .15f, 90) - s * .6f, tw = Math.min(w * .60f, 340); g.text(cutName, tx, y + 4, ui.fit(g, cutName, 32, tw, Gfx.TITLE), World.fade(0xffffffff, q), Gfx.CENTER, Gfx.TITLE, World.fade(Ui.EDGE, q)); g.text(cutSub, tx, y + 28, ui.fit(g, cutSub, 15, tw, Gfx.BOLD), World.fade(0xfffff3c8, q), Gfx.CENTER, Gfx.BOLD, 0); ui.read(cutName, 0, y - hh, w, y + hh);
    }
    /** The companion swoops, gallops or surfaces, strikes, and is gone. */
    private void creature(Gfx g) {
        String k = Heroes.MYTH[b.pet]; boolean fly = Puppet.winged(k), sea = k.equals("leviathan"); float u = t / len(), in = Puppet.ease(t / .75f), out = Puppet.ease((t - 1.75f) / .6f), z = unit * 2.0f * (.75f + .25f * Math.min(1, (float) b.petScale())), X = -120 + (vw * .36f + 120) * in + (fly ? (vw * .8f) * out : -(vw * .5f) * out), Y = ground + (vw > vh ? 70 : 110) - (fly ? 60 + 90 * (1 - in) + 160 * out : 0) + (sea ? 130 * (1 - in) + 160 * out : 0); if (sea) X = vw * .34f; boolean strike = t > .7f && t < 1.75f;
        oval(g, X, ground + (vw > vh ? 74 : 114), 60 * z / 2, 12, 0x30402838); dolls.myth(g, k, strike ? Puppet.STRIKE : fly ? Puppet.FLY : Puppet.STAND, (t - .7f) / 1.0f, time, 1, X, Y, t * 14, strike || sea ? 0 : 1, out > .02f && !fly && !sea ? -1 : 1, z, 1);
    }
    /** Which country a battle is fought in: five lands to each, following the story. */
    static String country(int land) { return new String[] {"hills", "marsh", "snow", "forest", "coast", "ink"}[(land - 1) / 5 % 6]; }
    /** Asks for the painted scenery early, so it is there when the curtain opens. */
    static void prepare(Platform os, World world, String place) { if (!place.equals("hills")) os.ready("bio_" + place); os.ready("stage"); os.ready("cast"); }
    static void scene(Gfx g, float w, float h, float ground, float time, World world, String place, float dark) {
        Platform os = world.os; float z = Math.max(Math.max(.42f, w / 1440 * 1.1f), w > h ? 0 : ground / 900); boolean hills = place.equals("hills"), ink = place.equals("ink"), room = place.equals("hall") || place.equals("library_in") || place.equals("inn"); if (!os.ready("stage")) return;
        if (room) { g.rect(0, 0, w, h, 0xffc9a7d8); Sprite s = world.s(place); if (os.ready(s.page)) { float q = Math.max(ground / s.h, w / s.w); g.part(s, 0, 0, s.w, s.h, w / 2 - s.w * q / 2, ground - s.h * q, w / 2 + s.w * q / 2, ground, 1); } }
        else {
            int a = 0xff7fd3f2, b = 0xffe4f7ff; switch (place) { case "forest": a = 0xff8fd8d2; b = 0xfff0fbe0; break; case "marsh": a = 0xffa9b9d6; b = 0xfff3e9d2; break; case "snow": a = 0xff9cc4ee; b = 0xfff4f8ff; break; case "coast": a = 0xff5cc2f2; b = 0xfffff3d6; break; case "ink": a = 0xff4c3f78; b = 0xffb493c9; break; default: }
            g.gradient(0, 0, w, h, World.mix(a, 0xff27325f, dark), World.mix(b, 0xff6c78b8, dark)); if (dark > .4f || ink) for (int i = 0; i < 26; i++) g.circle((i * 97.3f + 31) % w, (i * 53.7f) % (ground * .7f), 1.4f + .8f * Math.abs(Puppet.sin(time * 1.4f + i)), (int) (200 * Math.max(dark, ink ? .6f : 0)) << 24 | 0xfff6d8);
            boolean moon = dark > .5f || ink; g.sprite(world.s(moon ? "moon" : "sun"), w * (hills ? .5f : .72f), ground - 250 * z * (hills ? 1.5f : 1.75f), moon ? .62f : (.42f * z / .42f) * (1 + .012f * Puppet.sin(time * 2)), 1, false);
            if (!ink) for (int i = 0; i < 4; i++) { float x = (time * (5 + i * 2) + i * 190) % (w + 260) - 130; g.sprite(world.s("cloud" + i % 3), x, ground - (210 + i * 34) * z * 1.6f, .8f, 1, false); }
            if (hills) { tile(g, world.s("hills1"), w, ground - 6, z, time * 2); tile(g, world.s("hills2"), w, ground + 2, z, 200 + time * 3.2f); tile(g, world.s("hills3"), w, ground + 14, z, 90 + time * 5); }
            else if (os.ready("bio_" + place)) { float sway = Puppet.sin(time * .25f); tile(g, world.s(place + "1"), w, ground - 30, z * 1.1f, 60 + 6 * sway); tile(g, world.s(place + "2"), w, ground - 10, z * 1.1f, 240 + 11 * sway); tile(g, world.s(place + "3"), w, ground + 10, z * 1.1f, 120 + 17 * sway); }
            if (place.equals("snow")) for (int i = 0; i < 34; i++) { float u = (time * (.10f + i % 4 * .02f) + i * .618f) % 1; g.circle((i * 61.7f + 22 * Puppet.sin(time + i)) % w, u * ground, 1.8f + i % 3, 0xf0ffffff); } if (place.equals("forest")) for (int i = 0; i < 9; i++) { float u = (time * .07f + i * .618f) % 1; g.push(); g.move((i * 83.1f + 40 * Puppet.sin(time * .8f + i)) % w, u * ground); g.turn(time * 60 + i * 40); g.rect(-4, -2.2f, 4, 2.2f, i % 2 == 0 ? 0xffb5e07a : 0xffffd24a); g.pop(); }
        }
        if (dark > .02f) g.rect(0, 0, w, h, (int) (dark * 96) << 24 | 0x1c2560);
        Sprite f = world.s("boards"); float bw = Math.max(w * 1.25f, 520), bh = h - ground + 40; g.part(f, 0, 0, f.w, f.h, w / 2 - bw / 2, ground - 8, w / 2 + bw / 2, ground - 8 + bh, 1); g.rect(0, ground - 11, w, ground - 7, 0xffffffff); g.rect(0, ground - 8, w, ground - 5, Ui.EDGE); if (dark > .02f) g.rect(0, ground - 8, w, h, (int) (dark * 60) << 24 | 0x1c2560);
    }
    static void tile(Gfx g, Sprite s, float w, float y, float z, float shift) { float W = s.w * z, x = -(shift % W); while (x < w) { g.part(s, 0, 0, s.w, s.h, x, y - s.h * z, x + W + .6f, y, 1); x += W; } }
    static void curtains(Gfx g, World world, float w, float h, float c, float time) {
        Sprite s = world.s("curtain"); float cw = w * .5f + 14, edge = Math.min(34, w * .06f), x = -cw + edge + (cw - edge + 6) * Puppet.ease(c), sway = Puppet.sin(time * 1.3f) * 2; g.part(s, 0, 0, s.w, s.h, x, -12, x + cw + sway, h + 14, 1); g.push(); g.move(w, 0); g.scale(-1, 1); g.part(s, 0, 0, s.w, s.h, x, -12, x + cw + sway, h + 14, 1); g.pop();
    }

    private void group(Gfx g, int n) {
        Battle.Squad s = squad(n); if (s == null || !s.alive() && !(struck && t < hit() + LATE + .05f)) return; boolean ours = n < 4, acting = (phase == ACT && ours || phase == FOE && !ours) && n % 4 == who; float X = x(n), Y = y(n), dir = ours ? 1 : -1, z = unit * size(n); int show = s.boss || s.hero >= 0 ? 1 : s.start <= 4 ? s.men : Math.max(1, (int) Math.ceil(4.0 * s.men / s.start)); show = Math.min(show, s.kind == Battle.HORSE && s.hero < 0 ? 2 : 4);
        if (phase == OPEN) X += -dir * (vw * .55f) * (1 - Puppet.ease((t - .12f * (n % 4)) / .95f));
        boolean aims = act == null ? cmd == Battle.ATTACK : act.power > 0, all = act != null && act.aim == Heroes.FOES, arrows = s.kind == Battle.BOW && (phase == FOE ? !b.sweeps(who) : act == null || act.fx.equals("arrows") || act.fx.equals("fire") || act.fx.equals("feather")), spell = acting && act != null && (!aims || act.fx.equals("ice") || act.fx.equals("ink") || act.fx.equals("leaf") || act.fx.equals("storm") || s.kind == Battle.BOW && !arrows) || acting && phase == FOE && b.sweeps(who);
        boolean melee = acting && aims && !spell && !arrows && (phase == FOE || cmd == Battle.ATTACK || act != null), shoot = acting && aims && !spell && arrows; float run = 0; int aimed = ours ? 4 + target : Math.max(0, foeAim); if (phase == FOE) { melee = acting && s.kind != Battle.BOW && !spell; shoot = acting && s.kind == Battle.BOW && !spell; }
        if (melee) { float a = Puppet.ease(t / (HIT * .66f)), z2 = Puppet.ease((t - HIT - .22f) / (len() - HIT - .24f)); run = a * (1 - z2); float tx = all ? vw * (ours ? .62f : .38f) : x(aimed), ty = all ? (y(4) + y(4 + b.them.length - 1)) / 2 : y(aimed) + 3; X += (tx - (all ? 0 : dir * (s.kind == Battle.HORSE || s.myth ? 74 : 46) * unit * (.5f + size(aimed) * .5f)) - X) * run; Y += (ty - Y) * run; if (run > .3f && z2 < .01f && world.quality > 0 && (int) (time * 30) % 2 == 0 && t < HIT) add("puff", X - dir * 20, Y, -dir * 40, -14, 0, .4f, .3f, .7f, 0, .7f); }
        boolean pick = phase == CHOOSE && ours && n == who; if (pick) { float q = 1 + .06f * Puppet.sin(time * 5); oval(g, X, Y + 3, 46 * z * q, 14 * z * q, 0x90ffdc6b); } if (s.hero >= 0) { oval(g, X, Y + 2, 44 * z, 13 * z, 0x60ffe27a); } oval(g, X, Y + 2, 38 * z, 10 * z, 0x2a402838);
        float u = World.clamp((t - HIT * .30f) / (HIT * 1.27f), 0, 1), still = icy[n] > .5f && !acting ? 7 : time;
        for (int i = show - 1; i >= 0; i--) {
            float gx = X + (show == 1 ? 0 : (i % 2 == 0 ? -1 : 1) * (s.kind == Battle.HORSE ? 26 : 17) * unit - dir * (i / 2) * 9), gy = Y + (i < 2 ? 4 : -13) * unit, seed = i * 1.7f + n, face = dir; Puppet.Pose p;
            if (s.myth) { int mode = melee && t < HIT * .66f || phase == OPEN ? Puppet.winged(s.look) ? Puppet.FLY : Puppet.STAND : acting ? Puppet.STRIKE : Puppet.STAND; dolls.myth(g, s.look, mode, u, still, seed, gx - dir * 14 * flash[n], gy, time * 12, mode == Puppet.STAND && (melee || phase == OPEN) ? 1 : 0, face, z, 1); continue; }
            if (phase == OPEN) p = dolls.walk(time, seed, time * 11, World.clamp((1.15f - t) * 5, 0, 1)); else if (phase == BOW && b.won() && ours) p = i % 3 == 0 ? dolls.dance(time, seed) : i % 3 == 1 ? dolls.cheer(time, seed) : dolls.hop(time, seed); else if (phase == BOW && !b.won() && !b.fled && !ours) p = dolls.laugh(time, seed);
            else if (melee) { boolean back = t > HIT + .30f; if (t < HIT * .30f || t < HIT * .62f && !(act != null)) p = dolls.walk(time, seed, t * 17, 1); else if (back) { p = dolls.walk(time, seed, t * 17, World.clamp((len() - t) * 9, 0, 1)); face = -dir * World.clamp(t < len() - .13f ? (t - HIT - .30f) * 12 - 1 : (len() - t) * 15 - 1, -1, 1); } else if (all) { p = dolls.whirl(time, seed, u); face = dir * (float) Math.cos((t - HIT * .3f) * 26); } else if (act != null && s.kind != Battle.HORSE) p = dolls.leap(time, seed, u); else p = dolls.strike(time, seed, World.clamp((t - HIT * .62f) / (HIT * .38f + .28f), 0, 1)); }
            else if (shoot) { p = dolls.rest(time, seed); float q = World.clamp(t / HIT, 0, 1.4f); p.thrust = q < .62f ? .01f + q : .4f; p.arm2 = q < .62f ? 1.2f - q * 1.1f : 1.3f; p.lean = q < .62f ? -.1f * q : .06f; if (act != null) p.lift = 26 * Puppet.sin(World.clamp(q / 1.1f, 0, 1) * 3.1416f); }
            else if (spell || acting && cmd == Battle.RALLY) p = dolls.cast(time, seed, World.clamp(t / HIT * .55f, 0, 1.25f)); else if (phase == MAGIC && ours && s.hero >= 0) p = dolls.cast(time, seed, World.clamp(t / hit() * .55f, 0, 1.25f)); else if (flash[n] > 0) { p = dolls.hurt(time, seed, 1 - flash[n]); gx -= dir * 12 * flash[n]; } else if (s.guard) p = dolls.block(still, seed); else if (phase == CALL && !ours && !struck) p = dolls.cower(time, seed); else if (s.weak > 0) { p = dolls.rest(still, seed); p.tilt -= .2f; p.lean = .08f; p.stretch *= .96f; } else if (pick) { p = dolls.rest(time, seed); p.lift = 3 * Math.abs(Puppet.sin(time * 5)); } else p = dolls.rest(still, seed);
            dolls.draw(g, s.look, p, gx, gy, z, face, 1);
        }
        if (shoot && t > HIT * .62f && t < HIT + .03f) { float q = (t - HIT * .62f) / (HIT * .38f); boolean many = act != null && act.aim == Heroes.FOES; Battle.Squad[] line = ours ? b.them : b.us; for (int i = 0; i < line.length; i++) { int at = (ours ? 4 : 0) + i; if (!line[i].alive() || !many && at != aimed) continue; for (int a = 0; a < 3; a++) { float qq = World.clamp(q * 1.12f - a * .06f, 0, 1), sx = X + dir * 24 * z, sy = Y - 46 * z, ex = x(at), ey = y(at) - 46 * unit * size(at), H = many ? 130 : 46, px = sx + (ex - sx) * qq, py = sy + (ey - sy) * qq - H * 4 * qq * (1 - qq) * .8f - a * 7, slope = (ey - sy) - H * 3.2f * (1 - 2 * qq); g.push(); g.move(px, py); g.turn((float) Math.toDegrees(Math.atan2(slope, ex - sx))); if (act != null && act.fx.equals("fire")) { g.push(); g.turn(90); g.sprite(world.s("flame"), 0, 0, .55f, 1, false); g.pop(); } g.sprite(world.s("arrow"), 0, 0, .62f, 1, false); g.pop(); } } }
    }
    static void oval(Gfx g, float x, float y, float a, float b, int c) { g.push(); g.move(x, y); g.scale(1, b / a); g.circle(0, 0, a, c); g.pop(); }
    /** Ice, stars, bubbles: anything a squad is wearing. */
    private void status(Gfx g, int n) {
        Battle.Squad s = squad(n); if (s == null || !s.alive() || phase == OPEN || phase == BOW || phase == DONE || !os.ready("magic")) return; float X = x(n), Y = y(n), z = unit * size(n); if (icy[n] > .03f) { for (int i = 0; i < 4; i++) { g.push(); g.move(X + (i - 1.5f) * 19 * z, Y + 4); g.turn((i - 1.5f) * 9); g.scale(1, icy[n]); g.sprite(world.s("ice"), 0, -24 * z, (i % 3 == 0 ? .9f : 1.3f) * z, .72f, i % 2 == 0); g.pop(); } for (int i = 0; i < 3; i++) { float a = time * 3 + i * 2.1f; g.push(); g.move(X + 26 * z * (float) Math.cos(a), Y - 104 * z + 6 * Puppet.sin(a)); g.sprite(world.s("spark"), 0, 0, .5f * z * icy[n], 1, false); g.pop(); } }
        if (s.shield > 0) g.sprite(world.s("bubble"), X, Y - 44 * z, 1.05f * z * (1 + .02f * Puppet.sin(time * 3 + n)), .85f, false);
    }
    private void meter(Gfx g, int n) {
        Battle.Squad s = squad(n); if (s == null || !s.alive() || phase == OPEN || phase == BOW || phase == DONE) return; float X = x(n), Y = y(n) + 13, bw = s.boss ? 62 : 46; ui.bar(g, X - bw / 2, Y, X + bw / 2, Y + 9, shownHp[n], n < 4 ? 0xff5ccb5a : 0xffef5d6c); if (s.shield > 0) g.round(X - bw / 2 + 2, Y + 1.5f, X - bw / 2 + 2 + (bw - 4) * (float) Math.min(1, s.shield / s.full()), Y + 4, 1.2f, 0xff8fe0ff); String c = s.boss ? s.name : s.hero >= 0 ? s.name : "" + s.men; float cw = g.width(c, 13, Gfx.TITLE) + (s.boss || s.hero >= 0 ? 10 : 24); float N = World.clamp(X, cw / 2 + 24, vw - cw / 2 - 24); g.round(N - cw / 2 - 1.5f, Y - 17.5f, N + cw / 2 + 1.5f, Y - 1, 8, 0xffffffff); g.round(N - cw / 2, Y - 16, N + cw / 2, Y - 2, 7, n < 4 ? s.hero >= 0 ? 0xffd98a1e : 0xff3f7fd6 : 0xffb04a5f); if (!s.boss && s.hero < 0) ui.icon(g, new String[] {"spear", "bow", "horse"}[s.kind], N - cw / 2 + 9, Y - 9.5f, 15); g.text(c, s.boss || s.hero >= 0 ? N : N + 7, Y - 4.6f, 12.5f, Ui.CREAM, Gfx.CENTER, Gfx.TITLE, 0);
        float ix = X + bw / 2 + 11; if (s.guard) { ui.icon(g, "shield", ix, Y + 3, 18); ix += 15; } if (s.fury > 0) { ui.icon(g, "sword", ix, Y + 3, 17); ix += 15; } if (s.burn > 0) { ui.icon(g, "fire", ix, Y + 3, 17); ix += 15; } if (s.weak > 0) ui.icon(g, "down", ix, Y + 3, 17);
        ui.read((s.boss || s.hero >= 0 ? s.name : s.men + " " + s.name) + (s.guard ? ", on guard" : "") + (s.stun > 0 ? ", stunned" : "") + (s.burn > 0 ? ", burning" : "") + (s.weak > 0 ? ", weakened" : ""), X - 30, Y - 18, X + 30, Y + 12);
    }
    private void aimRing(Gfx g) { if (!timed() || struck || t <= .2f || tap >= 0 || auto) return; boolean all = act != null && act.aim == Heroes.FOES; int n = phase == FOE ? Math.max(0, foeAim) : 4 + target; float X = all && phase == ACT ? vw * .66f : x(n), Y = all && phase == ACT ? (y(4) + y(4 + b.them.length - 1)) / 2 - 30 : y(n) - 48 * unit * size(n), q = World.clamp((HIT - t) / (HIT - .2f), 0, 1), r = 25 + 62 * q; ring(g, X, Y, 25, 5, 0xffffffff); ring(g, X, Y, 25, 2.4f, 0xffe2483d); ring(g, X, Y, r, 6, 0xffffffff); ring(g, X, Y, r, 3.2f, q < .16f ? 0xff4fae4d : 0xff3f7fd6); }
    private void say(String s, int color) { note = s; noteColor = color; noteT = 1.1f; }
    static void ring(Gfx g, float x, float y, float r, float w, int c) { float px = x + r, py = y; for (int i = 1; i <= 30; i++) { float a = 6.2832f * i / 30, nx = x + r * (float) Math.cos(a), ny = y + r * Puppet.sin(a); g.line(px, py, nx, ny, w, c); px = nx; py = ny; } }


    private void hud(Gfx g, float top, float bottom) {
        float w = vw, h = vh; boolean wide = w > h; Sprite v = world.s("valance"); if (!wide) { float vh_ = 74 + top; g.part(v, 0, 0, v.w, v.h, -8, -vh_ * .30f, w + 8, vh_ * .82f, 1); }
        if (phase == OPEN || phase == BOW || phase == DONE) { if (phase != DONE && t > .15f) { String s = phase == OPEN ? b.floor > 0 ? "The Paper Tower, floor " + b.floor : "Battle for land " + (b.land + 1) : note; float z = Puppet.spring(Math.min(1, (t - .15f) * 2)); g.push(); g.move(w / 2, h * .34f); g.scale(z, z); ui.ribbon(g, s, 0, 0); g.pop(); ui.read(s, w / 2 - 100, h * .34f - 20, w / 2 + 100, h * .34f + 20); } return; }
        float ty = top + (wide ? 18 : 74); g.round(w / 2 - 42, ty - 14, w / 2 + 42, ty + 9, 11, 0xffffffff); g.round(w / 2 - 40, ty - 12, w / 2 + 40, ty + 7, 9, Ui.EDGE); g.text("Round " + b.round, w / 2, ty + 2.6f, 14, Ui.CREAM, Gfx.CENTER, Gfx.TITLE, 0);
        if (noteT > 0) { float z = Puppet.spring(Math.min(1, (1.1f - noteT) * 4)); g.push(); g.move(w / 2, ground - (wide ? 118 : 172)); g.scale(z, z); g.text(note, 0, 0, ui.fit(g, note, 28, w - 40, Gfx.TITLE), World.fade(noteColor, Math.min(1, noteT * 4)), Gfx.CENTER, Gfx.TITLE, World.fade(Ui.EDGE, Math.min(1, noteT * 4))); g.pop(); }
        float ph = wide ? 92 : 176, L = Math.max(ui.inL + 10, w / 2 - (wide ? 350 : 195)), R = w - Math.max(ui.inR + 10, w / 2 - (wide ? 350 : 195)), B = h - bottom - 10, T = B - ph; ui.nine(g, "panel", L, T, R, B, 26, 1);
        // courage stars pay for specials; mana drops pay for magic
        float sy = T - 11; int full = b.maxMana(); float sw = Battle.MAX_SPIRIT * 17 + 12; g.round(L + 6, sy - 15, L + 10 + sw, sy + 13, 13, 0xffffffff); g.round(L + 8, sy - 13, L + 8 + sw, sy + 11, 11, Ui.EDGE); for (int i = 0; i < Battle.MAX_SPIRIT; i++) { float X = L + 23 + i * 17; if (i < b.spirit) ui.icon(g, "star", X, sy - 1, 17); else g.circle(X, sy - 1, 4, 0x50ffffff); } ui.read("Courage " + b.spirit + " of " + Battle.MAX_SPIRIT, L + 8, sy - 15, L + 8 + sw, sy + 13);
        float ml = L + 16 + sw; g.round(ml - 2, sy - 15, ml + 52, sy + 13, 13, 0xffffffff); g.round(ml, sy - 13, ml + 50, sy + 11, 11, 0xff4a3d78); ui.icon(g, "mana", ml + 13, sy - 1, 18); g.text(b.mana + "/" + full, ml + 24, sy + 4, 13, Ui.CREAM, Gfx.LEFT, Gfx.TITLE, 0); ui.read("Mana " + b.mana + " of " + full, ml, sy - 15, ml + 52, sy + 13);
        float bx = R - 6; ui.button(g, "auto_battle", "Auto", auto ? "green" : "blue", bx - 60, sy - 24, bx, sy + 15, auto ? "Auto battle, on" : "Auto battle", () -> auto = !auto); bx -= 64; ui.button(g, "battle_speed", fast ? "x2" : "x1", fast ? "amber" : "blue", bx - 40, sy - 24, bx, sy + 15, fast ? "Double speed, on" : "Double speed", () -> { fast = !fast; os.put("battle_fast", fast ? 1 : 0); }); bx -= 44; ui.button(g, "flee", "Flee", "gray", bx - 52, sy - 24, bx, sy + 15, "Retreat from battle", this::flee);
        boolean mine = phase == CHOOSE || phase == AIM; if (!mine) { String s = phase == FOE ? (auto ? b.them[who].name + (b.them[who].boss ? " attacks!" : " attack!") : "Tap when the ring closes to block!") : phase == MAGIC || phase == CALL ? act == null ? "" : act.gives : phase == TICK ? "The fire bites" : phase == SIT ? note : timed() && !auto ? "Tap when the ring closes to hit harder!" : b.us[Math.min(who, b.us.length - 1)].name + "!"; g.text(s, w / 2, (T + B) / 2 + 6, ui.fit(g, s, 19, R - L - 40, Gfx.TITLE), Ui.INK, Gfx.CENTER, Gfx.TITLE, 0); ui.read(s, L, T, R, B); return; }
        Battle.Squad s = b.us[who]; if (phase == AIM) { aimPanel(g, s, w, T, B, wide); return; }
        if (menu > 0) { choices(g, L, T, R, B, wide); return; }
        String who_ = (s.hero >= 0 ? s.name : s.men + " " + s.name) + ", your orders?"; if (wide) { g.text(who_, L + 22, T + 26, 16, Ui.INK, Gfx.LEFT, Gfx.TITLE, 0); } else { ui.face(g, s.look, L + 38, T + 37, 44); g.text(who_, L + 70, T + 34, ui.fit(g, who_, 18, R - L - 90, Gfx.TITLE), Ui.INK, Gfx.LEFT, Gfx.TITLE, 0); g.text(new String[] {"Strong against horses", "Strong against spears", "Strong against bows"}[s.kind], L + 70, T + 52, 13.5f, Ui.INK2, Gfx.LEFT, Gfx.BOLD, 0); }
        ui.read(who_, L + 14, T + 8, R - 14, T + (wide ? 34 : 60));
        boolean special = false; for (int i = 0; i < s.moves.length; i++) special |= b.can(who, Battle.MORE + i); int wish = -1; for (int i = 0; i < 6; i++) if (b.canCast(i)) wish = i; boolean book = false; for (int i = 0; i < 6; i++) book |= b.spellLevel(i) > 0; final boolean known = book, sp = special;
        String pet = b.pet < 0 ? "Creature" : Heroes.MYTH_NAME[b.pet]; String[] nm = {"Attack", "Special", "Magic", "Guard", "Rally", pet}, col = {"red", sp ? "amber" : "gray", wish >= 0 ? "purple" : "gray", "blue", b.can(who, Battle.RALLY) ? "green" : "gray", b.canCall() ? "green" : "gray"}; String[] aria = {"Attack", "Special moves", "Magic", "Guard", "Rally, costs 3 courage", b.pet < 0 ? "No creature yet" : "Call the " + pet.toLowerCase(java.util.Locale.ROOT)};
        Runnable[] does = {() -> command(Battle.ATTACK, -1), () -> { menu = 1; t = 0; }, () -> { if (!known) no("No spells yet. Raise your crown level"); else { menu = 2; t = 0; } }, () -> command(Battle.GUARD, -1), () -> { if (b.can(who, Battle.RALLY)) command(Battle.RALLY, -1); else no("Not enough courage"); }, () -> { if (b.canCall()) call(); else no(b.pet < 0 ? "Hatch a creature first" : "Your bond is still growing"); }};
        String[] ids = {"cmd_0", "specials", "magic", "cmd_2", "cmd_3", "summon"}; float cw = (R - L - 28) / (wide ? 6 : 3); for (int i = 0; i < 6; i++) { float l = L + 14 + (wide ? i : i % 3) * cw, tp = wide ? T + 36 : T + 66 + i / 3 * 51; ui.button(g, ids[i], nm[i], col[i], l + 3, tp, l + cw - 3, tp + 45, aria[i], does[i]); if (i == 5 && b.pet >= 0 && !b.canCall()) for (int j = 0; j < Battle.BOND; j++) g.circle(l + cw / 2 + (j - (Battle.BOND - 1) / 2f) * 11, tp + 39, 3, j < b.bond ? 0xffffdc6b : 0x60ffffff); if (i == 4) { ui.icon(g, "star", l + cw - 16, tp + 9, 13); g.text("3", l + cw - 8, tp + 13, 11, Ui.CREAM, Gfx.CENTER, Gfx.TITLE, 0xd046303c); } if (i == 2 && b.castDone()) ui.icon(g, "lock", l + cw - 13, tp + 10, 15); }
    }
    private void no(String s) { say(s, 0xffffb3a6); sound("error", .6f); }
    private void aimPanel(Gfx g, Battle.Squad s, float w, float T, float B, boolean wide) {
        g.text("Choose a target", w / 2, T + (wide ? 32 : 58), 22, Ui.INK, Gfx.CENTER, Gfx.TITLE, 0); ui.button(g, "aim_back", "Back", "gray", w / 2 - 60, B - (wide ? 52 : 74), w / 2 + 60, B - (wide ? 10 : 28), null, () -> { phase = CHOOSE; t = 0; });
        for (int i = 0; i < b.them.length; i++) if (b.them[i].alive()) { final int n = i; float X = x(4 + i), Y = y(4 + i), e = cmd >= CAST ? 1 : (float) Battle.edge(s.kind, b.them[i].kind), bob = 5 * Math.abs(Puppet.sin(time * 5)), ay = Y - 108 * unit * size(4 + i) - bob; int c = e > 1 ? 0xff4fae4d : e < 1 ? 0xffe2483d : 0xffffc83a; g.circle(X, ay, 15, 0xffffffff); g.circle(X, ay, 12.5f, c); g.line(X - 5, ay - 2, X, ay + 4, 3.4f, 0xffffffff); g.line(X + 5, ay - 2, X, ay + 4, 3.4f, 0xffffffff); if (e != 1) g.text(e > 1 ? "Strong" : "Weak", X, ay - 19, 13, 0xffffffff, Gfx.CENTER, Gfx.TITLE, Ui.EDGE); ui.hit("target_" + i, "Target " + b.them[i].name, X - 42, Y - 92, X + 42, Y + 24, () -> aim(n)); ui.drawing.get(ui.drawing.size() - 1).b = Math.min(Y + 24, i + 1 < b.them.length && Math.abs(x(5 + i) - X) < 60 ? y(5 + i) - 40 : Y + 24); }
    }
    /** The list of specials or spells, with what each does and costs. */
    private void choices(Gfx g, float L, float T, float R, float B, boolean wide) {
        boolean magic = menu == 2; Battle.Squad s = b.us[who]; List<Integer> list = new ArrayList<>(); if (magic) { for (int i = 0; i < 6; i++) if (b.spellLevel(i) > 0) list.add(i); } else for (int i = 0; i < s.moves.length; i++) list.add(i); int cols = wide ? Math.max(3, list.size()) : magic ? 3 : 1, rows = (list.size() + cols - 1) / cols; float back = 44, l0 = L + 12, r0 = R - 12 - back - 4, cw = (r0 - l0) / cols, hh = wide ? 62 : Math.min(52, 152f / Math.max(rows, 2) - 4);
        for (int i = 0; i < list.size(); i++) { final int n = list.get(i); Heroes.Move m = magic ? Heroes.SPELL[n] : s.moves[n]; boolean ok = magic ? b.canCast(n) : b.can(who, Battle.MORE + n); float l = l0 + i % cols * cw, tp = T + (wide ? 15 : 12) + i / cols * (hh + 4); boolean small = cols > 1; ui.button(g, (magic ? "spell_" : "special_") + n, "", ok ? magic ? "purple" : "amber" : "gray", l + 2, tp, l + cw - 2, tp + hh, m.name + ", " + m.gives + ", costs " + m.cost + (magic ? " mana" : " courage"), () -> { if (magic) { if (b.canCast(n)) cast(n, -1); else no(b.castDone() ? "One spell a round" : "Not enough mana"); } else if (b.can(who, Battle.MORE + n)) command(Battle.MORE + n, -1); else no("Not enough courage"); });
            float cx = small ? l + cw / 2 : l + 14; if (small) { if (magic) ui.icon(g, Heroes.SPELL_ICON[n], cx - 14, tp + 16, 23); g.text("" + m.cost, cx + (magic ? 20 : 8), tp + 21, 14, Ui.CREAM, Gfx.CENTER, Gfx.TITLE, 0xd046303c); ui.icon(g, magic ? "mana" : "star", cx + (magic ? 7 : -7), tp + 16, 15); g.text(m.name, cx, tp + hh - 12, ui.fit(g, m.name, 14, cw - 14, Gfx.TITLE), Ui.CREAM, Gfx.CENTER, Gfx.TITLE, 0xd046303c); } else { g.text(m.name, cx, tp + 21, 16.5f, Ui.CREAM, Gfx.LEFT, Gfx.TITLE, 0xd046303c); g.text(m.gives, cx, tp + 38, ui.fit(g, m.gives, 13, cw - 74, Gfx.BOLD), 0xfffff3d8, Gfx.LEFT, Gfx.BOLD, 0); ui.icon(g, "star", l + cw - 36, tp + hh / 2 - 2, 21); g.text("" + m.cost, l + cw - 18, tp + hh / 2 + 4, 16, Ui.CREAM, Gfx.CENTER, Gfx.TITLE, 0xd046303c); } }
        if (!magic && s.hero < 0 && s.moves.length < 2 && !wide) g.text("A second special comes at veteran rank " + Heroes.VETERAN, (l0 + r0) / 2, T + 92, 13, Ui.INK2, Gfx.CENTER, Gfx.BOLD, 0); if (magic && !wide) { String q = b.castDone() ? "One spell a round. More next round!" : "Casting does not use up a turn"; g.text(q, (l0 + r0) / 2, B - 14, 13, Ui.INK2, Gfx.CENTER, Gfx.BOLD, 0); }
        float X = R - 12 - back / 2, Y = (T + B) / 2; ui.disc(g, "menu_back", "none", "roundb", X, Y, 21, "Back", false, () -> { menu = 0; t = 0; }); g.line(X + 4, Y - 9, X - 5, Y - 1, 3.6f, Ui.CREAM); g.line(X - 5, Y - 1, X + 4, Y + 7, 3.6f, Ui.CREAM);
    }
    /** Back one step inside the menus. False when there is nothing to step back from. */
    boolean back() { if (phase == AIM) { phase = CHOOSE; t = 0; return true; } if (phase == CHOOSE && menu > 0) { menu = 0; t = 0; return true; } return false; }
}
