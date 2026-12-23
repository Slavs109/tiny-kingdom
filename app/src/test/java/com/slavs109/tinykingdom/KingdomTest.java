package com.slavs109.tinykingdom;

import static org.junit.Assert.*;
import java.util.Random;
import org.junit.Test;

/** The rules on their own: economy, army, battles and trade. */
public class KingdomTest {
    private static Kingdom rich(int land) { Kingdom k = new Kingdom(); k.gold = k.wood = k.stone = k.food = 1_000_000; k.iron = 100_000; k.territory = land; for (int i = 0; i < 6; i++) k.levels[i] = 10; k.shareJobs(); return k; }

    @Test public void production() { Kingdom k = new Kingdom(); long[] was = {k.gold, k.wood, k.stone, k.food}; k.tick(60); for (int i = 0; i < 4; i++) assertTrue("good " + i, k.get(i) > was[i]); assertEquals("no iron before the forge", 0, k.iron); long g = k.gold; k.tick(-1); k.tick(0); assertEquals(g, k.gold); }
    @Test public void manyShortTicksMatchOneLongTick() { Kingdom a = rich(5), b = rich(5); for (int i = 0; i < 600; i++) a.tick(1); b.tick(600); for (int i = 0; i < 5; i++) assertEquals("good " + i, a.get(i), b.get(i), Math.max(3, Math.abs(b.get(i) - (i == 4 ? 100_000 : 1_000_000)) * .01)); }
    @Test public void offlineCap() { Kingdom a = new Kingdom(), b = new Kingdom(); a.tick(Long.MAX_VALUE); b.tick(28800); assertEquals(b.gold, a.gold); assertTrue(a.gold > 28800 && a.gold < 80000); }
    @Test public void nothingEverGoesNegative() { Kingdom k = rich(10); k.food = 5; k.levels[0] = 1; k.levels[4] = 60; k.soldiers = 400; k.knights = 50; for (int i = 0; i < 5; i++) k.jobs[i] = 0; k.autoJobs = false; k.tick(5000); assertEquals(0, k.food); assertTrue(k.mood >= 0); }
    @Test public void upgrade() { Kingdom k = new Kingdom(); assertTrue(k.upgrade(0)); assertEquals(2, k.levels[0]); assertEquals(80, k.gold); assertFalse(k.upgrade(-1)); assertFalse(k.upgrade(6)); }
    @Test public void failedPurchasePreservesResources() { Kingdom k = new Kingdom(); k.wood = 0; assertFalse(k.upgrade(0)); assertEquals(100, k.gold); assertEquals(80, k.stone); assertEquals(1, k.levels[0]); }
    @Test public void maximumLevelDoesNotCharge() { Kingdom k = rich(1); k.levels[0] = 100; long g = k.gold; assertFalse(k.upgrade(0)); assertEquals(g, k.gold); }
    @Test public void grandBuildingsNeedIron() { Kingdom k = rich(3); k.levels[0] = 8; k.iron = 5; assertFalse(k.upgrade(0)); k.iron = 6; assertTrue(k.upgrade(0)); assertEquals(0, k.iron); }

    @Test public void workersCanOnlyDoOneJob() { Kingdom k = new Kingdom(); assertEquals(0, k.idle()); assertFalse(k.assign(0, 1)); double food = k.rates()[3], wood = k.rates()[1]; assertTrue(k.assign(1, -1)); assertTrue(k.assign(0, 1)); assertFalse(k.autoJobs); assertTrue(k.rates()[3] > food); assertTrue(k.rates()[1] < wood); assertFalse("no smiths before the forge", k.assign(4, 1)); k.jobs[2] = 0; assertFalse(k.assign(2, -1)); }
    @Test public void sharedWorkUsesEveryone() { for (int l = 1; l < 30; l++) { Kingdom k = rich(l % 6 + 1); k.levels[4] = l; k.shareJobs(); assertEquals(0, k.idle()); } }
    @Test public void taxesTradeGoldForHappiness() { Kingdom a = rich(5), b = rich(5); a.tax = 0; b.tax = 2; assertTrue(b.taxIncome() > a.taxIncome()); assertTrue(a.moodGoal() > b.moodGoal()); a.tick(3600); b.tick(3600); assertTrue(a.mood > b.mood); assertTrue(a.spirit() > b.spirit()); }
    @Test public void forgeMakesIronButNeverStarvesBuilders() { Kingdom k = rich(3); k.forge = 50; double[] r = k.rates(); assertTrue(r[4] > 0); assertTrue(r[1] > 0 && r[2] > 0); }
    @Test public void researchCostsOnceAndStopsAtThree() { Kingdom k = rich(4); assertFalse("school closed", k.research(0)); k.territory = 5; long g = k.gold; assertTrue(k.research(0)); assertEquals(g - 300, k.gold); assertTrue(k.research(0) && k.research(0)); assertFalse(k.research(0)); k.gold = 0; assertFalse(k.research(1)); assertEquals(0, k.tech[1]); }

    @Test public void recruitingNeedsLandBedsAndSupplies() { Kingdom k = new Kingdom(); assertTrue(k.recruit(0)); assertEquals(80, k.food); assertEquals(85, k.gold); assertFalse(k.recruit(1)); assertFalse(k.recruit(2)); k = rich(4); k.levels[4] = 1; k.soldiers = 9; long f = k.food; assertFalse("a knight needs two beds", k.recruit(2)); assertEquals(f, k.food); assertTrue(k.recruit(1)); assertFalse(k.recruit(0)); }
    @Test public void refusedMarchCostsNothing() { Kingdom k = new Kingdom(); assertNull(k.march()); k.soldiers = 3; k.food = 0; assertNull(k.march()); assertEquals(3, k.soldiers); assertEquals(1, k.territory); }
    @Test public void firstConquest() {
        Kingdom k = new Kingdom(); for (int i = 0; i < 3; i++) assertTrue(k.recruit(0)); assertEquals(40, k.food); Battle b = k.march(); assertNotNull(b); assertEquals(16, k.food); b.finish(); assertTrue(b.won()); long gold = k.gold, loot = k.settle(b)[0]; assertEquals(200, loot); assertEquals(gold + 200, k.gold); assertEquals(2, k.territory); k.settle(b); assertEquals("a battle pays once", 2, k.territory); assertEquals(gold + 200, k.gold);
    }
    @Test public void defeatKeepsTheLandAndSomeSoldiers() { Kingdom k = rich(20); k.soldiers = 10; Battle b = k.march(); b.finish(); assertFalse(b.won()); long g = k.gold; k.settle(b); assertEquals(20, k.territory); assertTrue("a captain helps himself to a little, never much", k.gold < g && k.gold >= g * 19 / 20); assertEquals("three in ten recover", 3, k.soldiers); }
    @Test public void fleeingKeepsTheSurvivors() { Kingdom k = rich(3); k.soldiers = 12; Battle b = k.march(); b.fled = true; assertTrue(b.over()); assertFalse(b.won()); k.settle(b); assertEquals(12, k.soldiers); assertEquals(3, k.territory); }
    @Test public void unitsCounterEachOther() { for (int u = 0; u < 3; u++) { int n = 0; for (int v = 0; v < 3; v++) if (Battle.beats(u, v)) n++; assertEquals(1, n); } assertTrue(Battle.beats(Battle.SPEAR, Battle.HORSE)); assertTrue(Battle.beats(Battle.HORSE, Battle.BOW)); assertTrue(Battle.beats(Battle.BOW, Battle.SPEAR)); }
    @Test public void timingGuardAndCourage() {
        Kingdom k = rich(6); k.soldiers = 20; k.archers = 10; k.knights = 5; Battle a = k.march(), b = new Battle(k); int plain = a.order(0, Battle.ATTACK, 0, 1).get(0).damage, sharp = b.order(0, Battle.ATTACK, 0, 1.3).get(0).damage; assertTrue(sharp > plain); assertEquals(3, b.spirit); assertFalse(new Battle(k).can(0, Battle.RALLY));
        a = new Battle(k); b = new Battle(k); b.order(0, Battle.GUARD, -1, 1); double open = a.foeActs(0, 0, 1).get(0).damage, held = b.foeActs(0, 0, 1).get(0).damage; assertTrue(held < open * .65); a = new Battle(k); a.spirit = 0; assertTrue(a.order(1, Battle.SPECIAL, 0, 1).isEmpty());
    }
    @Test public void everyLandCanBeWonAndEveryBattleEnds() {
        for (int land = 1; land < 100; land++) { Battle.Squad[] f = Battle.foes(land); assertTrue(f.length > 0 && f.length <= 4); boolean guard = land > 30 && land % 5 == 3; for (int m : Heroes.MYTH_LAND) guard |= m == land; assertEquals("champion or creature at " + land, land % 5 == 0 || guard, f[0].boss); assertEquals(guard, f[0].myth); Kingdom k = rich(land); k.soldiers = 2 * land + 3; if (land > 1) k.archers = land; if (land > 3) k.knights = land; for (int l = 1; l < land; l++) { k.h.learn(0, 20 + 12 * l); k.h.earn(20 + 10 * l); for (int u = 0; u < 3; u++) k.h.drill(u, (20 + 12 * l) / 3); } Battle b = k.march(); b.finish(); assertTrue("ends at " + land, b.over()); assertTrue("winnable at " + land, b.won()); }
        Kingdom weak = rich(30); weak.soldiers = 15; Battle b = weak.march(); b.finish(); assertFalse("numbers still matter", b.won());
    }

    @Test public void tradingInCirclesNeverPays() {
        Random r = new Random(4); for (int n = 0; n < 400; n++) { Kingdom k = rich(2 + r.nextInt(20)); k.tech[5] = r.nextInt(4); Trade m = new Trade(); int g = Trade.GOODS[r.nextInt(4)]; m.price[g] = .4 + 2 * r.nextDouble(); long gold = k.gold, had = k.get(g), held = 0;
            for (int i = 0; i < 12; i++) { long q = 1 + r.nextInt(900); if (r.nextBoolean()) { if (m.buy(g, q, k)) held += q; } else { q = Math.min(q, held); if (q > 0 && m.sell(g, q, k)) held -= q; } } if (held > 0) assertTrue(m.sell(g, held, k)); assertEquals(had, k.get(g)); assertTrue("made " + (k.gold - gold), k.gold <= gold); }
    }
    @Test public void refusedTradesChangeNothing() { Kingdom k = new Kingdom(); Trade m = new Trade(); k.gold = 5; assertFalse(m.buy(1, 100, k)); assertFalse(m.sell(1, 101, k)); assertFalse(m.sell(1, 0, k)); assertFalse(m.buy(1, -5, k)); assertEquals(5, k.gold); assertEquals(100, k.wood); assertEquals(1, m.price[1], 0); }
    @Test public void pricesMoveButStayInBounds() { Trade m = new Trade(); long t = 1_800_000_000_000L; m.advance(t); double lo = 9, hi = 0; for (int i = 0; i < 3000; i++) { m.advance(t += 60_000); for (int g : Trade.GOODS) { lo = Math.min(lo, m.price[g]); hi = Math.max(hi, m.price[g]); } } assertTrue(lo >= .4 && lo < .9); assertTrue(hi <= 2.4 && hi > 1.1); m.advance(t - 9_000_000_000L); m.advance(t); }
    @Test public void caravansComeHomeWithPay() {
        Kingdom k = rich(5); k.soldiers = 10; Trade m = new Trade(); long now = 1_800_000_000_000L, food = k.food; assertFalse("too far", m.send(4, 0, 0, k, now)); assertFalse(m.send(0, 0, 11, k, now)); assertTrue(m.send(0, 1, 5, k, now)); assertEquals(food - 450, k.food); assertEquals(5, k.soldiers); assertFalse("one caravan only", m.send(0, 0, 0, k, now)); assertNull(m.collect(0, k, now + 179_000)); assertFalse(m.waiting(now + 179_000)); assertTrue(m.waiting(now + 180_000)); long gold = k.gold; Trade.Caravan c = m.collect(0, k, now + 180_000); assertFalse("fully escorted", c.raided); assertEquals(gold + 473, k.gold); assertEquals(10, k.soldiers); assertNull("paid once", m.collect(0, k, now + 999_999)); k.tech[5] = 1; assertEquals(2, m.slots(k));
    }
    @Test public void banditsTakeSomeButNeverAll() { int raids = 0; for (int i = 0; i < 1000; i++) { Kingdom k = rich(5); Trade m = new Trade(); m.send(2, 0, 0, k, 1_800_000_000_000L + i * 1000L); if (m.caravans[0].raided) { raids++; assertTrue(m.caravans[0].pay > 0 && m.caravans[0].pay < m.payFor(2, 150)); } } assertTrue("about 24 in 100, was " + raids, raids > 170 && raids < 310); }
    @Test public void merchantSwapsOncePerVisit() { Kingdom k = rich(4); Trade m = new Trade(); m.advance(1_800_000_000_000L); long[] o = m.offer(0, k); assertNotEquals(o[0], o[2]); long a = k.get((int) o[0]), b = k.get((int) o[2]); assertTrue(m.swap(0, k)); assertEquals(a - o[1], k.get((int) o[0])); assertEquals(b + o[3], k.get((int) o[2])); assertFalse(m.swap(0, k)); m.advance(1_800_000_600_000L); assertFalse(m.taken(0)); }
}
