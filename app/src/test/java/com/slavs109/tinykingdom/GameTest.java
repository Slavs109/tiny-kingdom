package com.slavs109.tinykingdom;

import static org.junit.Assert.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.*;
import org.junit.Test;

/** Plays the real game, with its real assets, through its own touch input. */
public class GameTest {
    private static final Path ASSETS = Paths.get("src/main/assets");
    private static final class Os implements Platform {
        final Map<String, Object> store = new HashMap<>(); final Set<String> pages = new HashSet<>(), sounds = new HashSet<>(); long clock = 1_800_000_000_000L; boolean loaded = true;
        public String asset(String n) { try { return new String(Files.readAllBytes(ASSETS.resolve(n)), StandardCharsets.UTF_8); } catch (java.io.IOException e) { throw new AssertionError(e); } }
        public boolean ready(String p) { pages.add(p); return loaded; } public void quality(int q) { } public long now() { return clock; }
        public long getLong(String k, long f) { return store.containsKey(k) ? (Long) store.get(k) : f; } public int getInt(String k, int f) { return store.containsKey(k) ? (Integer) store.get(k) : f; } public boolean has(String k) { return store.containsKey(k); }
        public void put(Object... kv) { for (int i = 0; i < kv.length; i += 2) if (kv[i + 1] == null) store.remove((String) kv[i]); else store.put((String) kv[i], kv[i + 1]); }
        public void sound(String n, float v) { sounds.add(n); } public void loop(int c, String n, float v) { if (n != null) sounds.add(n); } public void haptic(int s) { } public void exit() { }
    }
    private static final class Blank implements Gfx {
        int depth; Set<Sprite> drawn = new HashSet<>();
        public void push() { depth++; } public void pop() { depth--; } public void move(float x, float y) { } public void scale(float x, float y) { } public void turn(float a) { } public void skew(float k) { } public void clip(float l, float t, float r, float b) { }
        public void sprite(Sprite s, float x, float y, float k, float a, boolean f) { assertNotNull("missing sprite", s); assertFalse(Float.isNaN(x + y + k)); drawn.add(s); } public void shade(Sprite s, float x, float y, float k, float a) { assertNotNull(s); } public void part(Sprite s, float x, float y, float w, float h, float l, float t, float r, float b, float a) { assertNotNull("missing art", s); drawn.add(s); }
        public void rect(float l, float t, float r, float b, int c) { } public void round(float l, float t, float r, float b, float q, int c) { } public void circle(float x, float y, float r, int c) { } public void line(float a, float b, float x, float y, float w, int c) { } public void gradient(float l, float t, float r, float b, int p, int q) { } public void multiply(float l, float t, float r, float b, int c) { } public void glow(float x, float y, float r, int c, float a) { }
        public void text(String s, float x, float y, float z, int c, int a, int f, int o) { assertNotNull(s); } public float width(String s, float z, int f) { return s.length() * z * .5f; }
    }
    private final Os os = new Os(); private final Blank g = new Blank(); private int w = 1080, h = 2280; private float d = 2.625f;
    private Game start() { Game q = new Game(os); run(q, 1); return q; }
    private void run(Game q, float seconds) { for (float t = 0; t < seconds; t += .033f) { os.clock += 33; q.update(.033f); } q.draw(g, w, h, d, 0, 0, 0, 0); assertEquals("unbalanced canvas state", 0, g.depth); }
    private Game.Hit find(Game q, String id) { for (Game.Hit x : q.hits) if (id.equals(x.id)) return x; return null; }
    private void skipTale(Game q) { for (int i = 0; i < 60 && q.show != null; i++) { if (find(q, "choice_2") != null) tap(q, "choice_2"); else if (find(q, "story_skip") != null) tap(q, "story_skip"); else run(q, .3f); } assertNull("tale ended", q.show); run(q, .1f); if (q.panel == Game.REWARD) tap(q, "collect"); }
    private void tap(Game q, String id) { Game.Hit x = find(q, id); assertNotNull("no control " + id, x); float cx = (x.l + x.r) / 2 * q.d, cy = (x.t + x.b) / 2 * q.d; q.touch(0, 1, cx, cy, 0, 0); q.touch(2, 1, cx, cy, 0, 0); run(q, .4f); }
    private boolean says(Game q, String text) { for (Game.Hit x : q.hits) if (x.label != null && x.label.contains(text)) return true; return false; }
    private void rich(int lands, int men, int level) { os.put("gold", 90000L, "wood", 90000L, "stone", 90000L, "food", 90000L, "soldiers", men, "territory", lands, "last", os.clock); for (int i = 0; i < 6; i++) os.put("level" + i, level); }

    @Test public void freshInstallOffersOnlyANewKingdom() { Game q = start(); assertEquals(Game.MENU, q.screen); assertNull(find(q, "continue_kingdom")); tap(q, "new_kingdom"); assertEquals(Game.PLAY, q.screen); assertTrue(os.has("last")); assertEquals("the first chapter plays by itself", "m1", q.show.tale.id); long gold = q.k.gold; skipTale(q); assertEquals(gold + 40, q.k.gold, 12); assertTrue(start().st.seen("m1")); }
    @Test public void savesFromVersionOneAreKept() {
        os.put("gold", 1234L, "wood", 55L, "stone", 66L, "food", 77L, "soldiers", 7, "territory", 3, "last", os.clock); for (int i = 0; i < 6; i++) os.put("level" + i, i + 2);
        Game q = start(); assertTrue(q.k.gold >= 1234 && q.k.gold < 1300); assertEquals(7, q.k.soldiers); assertEquals(3, q.k.territory); assertArrayEquals(new int[] {2, 3, 4, 5, 6, 7}, q.k.levels); assertEquals("old upgrades count towards achievements", 21, q.p.upgrades); assertNotNull(find(q, "continue_kingdom"));
    }
    @Test public void upgradeFromBuildPanelSurvivesRestart() { Game q = start(); tap(q, "new_kingdom"); skipTale(q); tap(q, "build"); tap(q, "row_up_0"); assertEquals(2, q.k.levels[0]); q.pause(); assertEquals(2, start().k.levels[0]); }
    @Test public void failedPurchaseCostsNothing() { os.put("gold", 0L, "wood", 0L, "stone", 0L, "food", 0L, "last", os.clock); Game q = start(); tap(q, "continue_kingdom"); tap(q, "build"); long gold = q.k.gold; q.upgrade(0); assertEquals(1, q.k.levels[0]); assertEquals(gold, q.k.gold); }
    @Test public void olderQuestProgressMovesToTheMatchingQuest() { rich(5, 3, 4); os.put("quest", 5); Game q = start(); assertEquals(7, q.p.quest); q.pause(); assertEquals("only once", 7, start().p.quest); }
    @Test public void battlePlaysOutByHand() {
        rich(4, 12, 3); os.put("archers", 6, "knights", 3); Game q = start(); tap(q, "continue_kingdom"); tap(q, "conquer"); tap(q, "attack"); assertNotNull(q.stage); assertEquals("the march is paid for at once", q.k.food, (long) (Long) os.store.get("food")); int orders = 0;
        for (int i = 0; i < 2000 && q.stage != null; i++) { if (find(q, "cmd_0") != null) { tap(q, "cmd_0"); orders++; } else if (find(q, "target_0") != null || find(q, "target_1") != null || find(q, "target_2") != null) tap(q, find(q, "target_0") != null ? "target_0" : find(q, "target_1") != null ? "target_1" : "target_2"); else { q.touch(0, 1, 5, 5, 0, 0); q.touch(2, 1, 5, 5, 0, 0); run(q, .1f); } }
        assertNull("battle ended", q.stage); assertTrue(orders >= 3); assertEquals(Game.SUMMARY, q.panel); assertEquals(5, q.k.territory); assertTrue(says(q, "Territory conquered")); tap(q, "collect"); assertNotNull("a new chapter follows a victory", q.show); skipTale(q); assertEquals(Game.NONE, q.panel); assertEquals(5, start().k.territory);
    }
    @Test public void autoBattleFinishesAndIsSaved() { rich(1, 5, 3); Game q = start(); tap(q, "continue_kingdom"); q.conquer(); run(q, 2); tap(q, "auto_battle"); for (int i = 0; i < 90 && q.stage != null; i++) run(q, 1); assertNull(q.stage); assertEquals(2, (int) (Integer) os.store.get("territory")); }
    @Test public void losingShowsDefeatAndKeepsTheLand() { rich(12, 6, 5); Game q = start(); tap(q, "continue_kingdom"); q.conquer(); run(q, 2); tap(q, "auto_battle"); for (int i = 0; i < 90 && q.stage != null; i++) run(q, 1); assertNull(q.stage); assertEquals(Game.SUMMARY, q.panel); assertEquals(12, q.k.territory); assertFalse(says(q, "Territory conquered")); }
    @Test public void backLeavesABattleWithoutLosingAnyone() { rich(3, 9, 5); Game q = start(); tap(q, "continue_kingdom"); q.conquer(); run(q, 2); tap(q, "cmd_0"); assertTrue(q.back()); assertNotNull("first back only cancels the aim", q.stage); run(q, .3f); assertTrue(q.back()); run(q, 5); assertNull(q.stage); assertEquals(9, q.k.soldiers); assertEquals(3, q.k.territory); }
    @Test public void refusedConquestStartsNoBattle() { Game q = start(); tap(q, "new_kingdom"); skipTale(q); q.conquer(); assertNull(q.stage); assertEquals(1, q.k.territory); }
    @Test public void workTaxesAndSchoolSurviveRestart() {
        rich(5, 3, 5); os.put("iron", 500L); Game q = start(); tap(q, "continue_kingdom"); tap(q, "people"); int was = q.k.jobs[0]; tap(q, "job_less_0"); assertEquals(1, q.k.idle()); tap(q, "job_more_4"); assertEquals(0, q.k.idle()); tap(q, "forge"); tap(q, "tab_taxes"); tap(q, "tax_2"); tap(q, "tab_school"); tap(q, "study_2"); q.pause();
        Game r = start(); assertEquals(was - 1, r.k.jobs[0]); assertFalse(r.k.autoJobs); assertEquals(2, r.k.forge); assertEquals(2, r.k.tax); assertEquals(1, r.k.tech[2]);
    }
    @Test public void tradeAndCaravansSurviveRestart() {
        rich(5, 9, 5); Game q = start(); tap(q, "continue_kingdom"); tap(q, "trade"); long gold = q.k.gold; tap(q, "sell_1"); assertTrue(q.k.gold > gold); tap(q, "tab_caravans"); for (int i = 0; i < 5; i++) tap(q, "escort_more"); tap(q, "row_send_0"); assertEquals(4, q.k.soldiers); double price = q.m.price[1]; q.pause();
        os.clock += 200_000; Game r = start(); assertNotNull(r.m.caravans[0]); assertEquals(0, r.m.caravans[0].town); assertEquals(5, r.m.caravans[0].escort); assertTrue(price > 0); tap(r, "continue_kingdom"); if (r.panel == Game.AWAY) tap(r, "collect"); tap(r, "trade"); tap(r, "tab_caravans"); tap(r, "unload_0"); assertNull(r.m.caravans[0]); assertEquals(9, r.k.soldiers); assertNull(start().m.caravans[0]);
    }
    @Test public void tradeStaysShutUntilTheMarketIsBuilt() { Game q = start(); tap(q, "new_kingdom"); skipTale(q); tap(q, "trade"); assertEquals(Game.NONE, q.panel); }
    @Test public void newKingdomCanBeUndone() {
        rich(6, 9, 5); os.put("knights", 4, "tech1", 2, "iron", 77L, "decor", 3); Game q = start(); tap(q, "new_kingdom"); assertEquals(Game.CONFIRM, q.panel); tap(q, "confirm_new"); assertEquals(1, q.k.territory); skipTale(q); q.back(); run(q, .2f); tap(q, "saves"); tap(q, "restore"); assertEquals(6, q.k.territory); assertEquals(5, q.k.levels[3]); assertEquals(4, q.k.knights); assertEquals(2, q.k.tech[1]); assertTrue(q.k.iron >= 77); assertEquals(3, q.p.decor); tap(q, "restore"); assertEquals("swapping again brings the newer kingdom back", 1, q.k.territory);
    }
    @Test public void offlineGainsAreShownOnceAndCapped() { rich(3, 0, 2); os.put("last", os.clock - 1000L * 3600 * 24 * 30); Game q = start(); long day = q.k.gold - 90000; assertTrue("gained " + day, day > 28800 * 2 && day < 28800 * 6); tap(q, "continue_kingdom"); run(q, 2.5f); assertEquals(Game.AWAY, q.panel); tap(q, "collect"); assertEquals(Game.NONE, q.panel); }
    @Test public void clockMovedBackwardsNeverRemovesResources() { rich(2, 0, 2); os.put("last", os.clock + 9_000_000L); Game q = start(); long gold = q.k.gold; run(q, 3); assertTrue(q.k.gold > gold); }
    @Test public void questPaysExactlyOnce() { Progress p = new Progress(); Kingdom k = new Kingdom(); assertEquals(0, p.claim(k)); k.levels[0] = 2; long gold = k.gold; assertEquals(40, p.claim(k)); assertEquals(gold + 40, k.gold); assertEquals(0, p.claim(k)); }
    @Test public void ornamentsCannotBeBoughtTwice() { Progress p = new Progress(); Kingdom k = new Kingdom(); k.gold = 200; assertTrue(p.buy(0, k)); assertEquals(50, k.gold); k.gold = 9999; assertFalse(p.buy(0, k)); assertFalse(p.buy(9, k)); assertEquals(9999, k.gold); }
    @Test public void everyLevelUpToSixteenLooksDifferent() { Set<String> seen = new HashSet<>(); for (int n = 1; n <= 16; n++) assertTrue("level " + n, seen.add(Progress.tier(n) + ":" + Progress.dressing(n))); assertEquals(0, Progress.nextTier(16)); assertEquals(4, Progress.tier(100)); }
    @Test public void settingsPersist() { Game q = start(); tap(q, "settings"); tap(q, "music_down"); tap(q, "haptics"); tap(q, "gfx_0"); Game r = start(); assertEquals(6, r.music); assertEquals(0, r.haptics); assertEquals(0, r.gfx); }
    @Test public void dragPansAndDoesNotTap() { rich(3, 3, 3); Game q = start(); tap(q, "continue_kingdom"); run(q, 2); float x = q.world.cx; q.touch(0, 1, 540, 1000, 0, 0); q.touch(1, 1, 440, 1000, 0, 0); q.touch(1, 1, 300, 1000, 0, 0); q.touch(2, 1, 300, 1000, 0, 0); assertTrue(q.world.cx > x + 50); assertEquals(Game.NONE, q.panel); }
    @Test public void pinchZoomsWithinLimits() { rich(3, 3, 3); Game q = start(); tap(q, "continue_kingdom"); run(q, 2); float z = q.world.zoom; q.touch(0, 1, 500, 1000, 0, 0); q.touch(1, 2, 500, 1000, 600, 1000); q.touch(1, 2, 400, 1000, 700, 1000); assertTrue(q.world.zoom > z); for (int i = 0; i < 40; i++) { q.touch(1, 2, 540, 1000, 560, 1000); q.touch(1, 2, 100, 1000, 1000, 1000); q.touch(1, 2, 100, 1000, 1000, 1000); } assertTrue(q.world.zoom <= q.world.maxZoom() + .001f); }
    @Test public void backClosesPanelThenReturnsToMenu() { Game q = start(); tap(q, "new_kingdom"); skipTale(q); tap(q, "quests"); assertTrue(q.back()); assertEquals(Game.NONE, q.panel); assertTrue(q.back()); assertEquals(Game.MENU, q.screen); assertFalse(q.back()); }
    @Test public void controlsFitEveryScreen() {
        int[][] size = {{720, 1280}, {1080, 2280}, {1440, 3200}, {2280, 1080}, {1600, 2560}, {2560, 1600}, {1768, 2208}}; float[] den = {2, 2.625f, 3.5f, 2.625f, 2, 2, 2.625f};
        for (int i = 0; i < size.length; i++) { w = size[i][0]; h = size[i][1]; d = den[i]; os.store.clear(); rich(5, 12, 4); Game q = start(); fits(q, "menu"); tap(q, "continue_kingdom"); run(q, 1.5f); fits(q, "play"); for (int p = Game.BUILDING; p < Game.PANELS; p++) { if (p == Game.REWARD || p == Game.SUMMARY || p == Game.AWAY) continue; if (p == Game.BUILDING) q.select(5); else q.open(p); run(q, .6f); fits(q, "panel " + p); for (String tab : new String[] {"tab_taxes", "tab_school", "tab_caravans", "tab_merchant", "tab_ornaments", "tab_townsfolk", "tab_pages"}) if (find(q, tab) != null) { tap(q, tab); fits(q, "panel " + p + " " + tab); } if (q.panel != Game.NONE) q.back(); } if (q.panel != Game.NONE) q.back(); q.conquer(); run(q, 2); fits(q, "battle"); tap(q, "cmd_0"); fits(q, "aim"); q.stage = null; q.play(q.st.find("m3"), false); run(q, 2); fits(q, "tale"); tap(q, "story_skip"); fits(q, "choice"); }
    }
    private void fits(Game q, String where) { for (Game.Hit x : q.hits) if (x.action != null && !x.id.endsWith("_site")) { String at = where + " " + x.id + " on " + w + "x" + h; assertTrue(at, x.l >= -1 && x.t >= -1 && x.r <= q.w + 1 && x.b <= q.h + 1); if (!x.id.startsWith("row_")) assertTrue(at + " too small", x.r - x.l >= 37.9f * q.shrink && x.b - x.t >= 37.9f * q.shrink); } }
    @Test public void aGreatKingdomDrawsWithEveryPageShipped() throws Exception {
        rich(12, 60, 17); os.put("decor", 31); Game q = start(); tap(q, "continue_kingdom"); for (float z : new float[] {0, .6f, 9}) for (float day : new float[] {.3f, .77f, .98f}) { q.world.focus(1600, 1600, z); q.world.day = day; q.world.rain = 1; run(q, 2); }
        for (Sprite s : q.world.sprites.values()) assertTrue(s.page, Files.exists(ASSETS.resolve("img/" + s.page + ".webp"))); for (String p : os.pages) assertTrue(p, Files.exists(ASSETS.resolve("img/" + p + ".webp")));
    }
    @Test public void twentyMinutesOfPlayStaysBounded() { rich(9, 40, 9); os.put("archers", 12, "knights", 6); Game q = start(); tap(q, "continue_kingdom"); int folk = q.world.folk.size(); for (int i = 0; i < 1200 * 20; i++) { os.clock += 50; q.update(.05f); } run(q, .1f); assertTrue(q.world.folk.size() <= folk + 3); for (World.Walker x : q.world.folk) assertTrue(x.kind + " wandered off", x.x > -50 && x.x < 3250 && x.y > -50 && x.y < 3250); }

    @Test public void aTalePaysOnceAndReplaysForFree() {
        rich(3, 9, 5); Game q = start(); tap(q, "continue_kingdom"); run(q, 2); tap(q, "tales"); tap(q, "row_tale_m1"); assertNotNull(q.show); skipTale(q); q.play(q.st.find("m3"), false); for (int i = 0; i < 40 && find(q, "choice_1") == null; i++) { if (find(q, "story_skip") != null) tap(q, "story_skip"); else run(q, .2f); }
        long gold = q.k.gold; int men = q.k.soldiers; tap(q, "choice_1"); skipTale(q); assertTrue("paid 120", q.k.gold < gold - 60); assertEquals(men + 1, q.k.soldiers); assertTrue(q.st.flags.contains("wrenpaid")); q.pause(); Game r = start(); assertTrue(r.st.flags.contains("wrenpaid")); assertEquals(2, (int) r.st.told.get("m3")); men = r.k.soldiers; tap(r, "continue_kingdom"); r.play(r.st.find("m3"), true); skipTale(r); assertEquals("a replay changes nothing", men, r.k.soldiers); assertEquals(Game.TALES, r.panel); assertEquals(2, (int) r.st.told.get("m3"));
    }
    @Test public void backAndTapsMoveATaleAlong() { Game q = start(); tap(q, "new_kingdom"); run(q, 3); for (int i = 0; i < 80 && q.show != null; i++) { q.touch(0, 1, 540, 1900, 0, 0); q.touch(2, 1, 540, 1900, 0, 0); run(q, .5f); } assertNull("read by tapping", q.show); q.play(q.st.find("m3"), false); run(q, 1); q.back(); run(q, .5f); assertTrue(q.show.choosing()); assertTrue(q.back()); assertNotNull("a choice has to be made", q.show); }
    @Test public void visitorsComeAndGo() { rich(4, 9, 5); os.put("tale_m1", 1, "tale_m2", 1, "tale_m3", 1, "tale_m4", 1); Game q = start(); tap(q, "continue_kingdom"); run(q, 2); for (int i = 0; i < 40 && q.st.guest == null; i++) { os.clock += 20_000; run(q, .1f); } String who = q.st.guest; assertNotNull(who); q.pause(); assertEquals(who, start().st.guest); q.world.focus(q.world.site.get("monument")[0], q.world.site.get("monument")[1], q.world.zoom); run(q, 2); tap(q, "guest"); skipTale(q); assertNull(q.st.guest); assertTrue(q.st.seen(who)); }
    @Test public void aTornPageIsShownAndKept() { rich(6, 9, 5); for (int i = 1; i < 6; i++) os.put("tale_m" + i, 1); Game q = start(); tap(q, "continue_kingdom"); run(q, 2); q.play(q.st.chapter(q.k, q.p), false); for (int i = 0; i < 40 && q.show != null; i++) { if (find(q, "story_skip") != null) tap(q, "story_skip"); else run(q, .3f); } run(q, .5f); assertEquals(Game.REWARD, q.panel); assertTrue(q.k.page(1)); tap(q, "collect"); assertTrue(start().k.page(1)); }
    @Test public void olderSavesMeetTheStoryInOrder() { rich(12, 40, 9); Game q = start(); assertEquals("m1", q.st.chapter(q.k, q.p).id); q.st.told.put("m1", 1); assertEquals("m2", q.st.chapter(q.k, q.p).id); }
}
