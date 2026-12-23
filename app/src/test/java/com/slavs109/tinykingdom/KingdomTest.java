package com.slavs109.tinykingdom;
import org.junit.Test;import static org.junit.Assert.*;
public class KingdomTest {
 @Test public void production(){Kingdom k=new Kingdom();k.tick(10);assertEquals(110,k.gold);k.tick(-1);assertEquals(110,k.gold);}
 @Test public void upgrade(){Kingdom k=new Kingdom();assertTrue(k.upgrade(0));assertEquals(2,k.levels[0]);assertEquals(80,k.gold);assertFalse(k.upgrade(-1));}
 @Test public void military(){Kingdom k=new Kingdom();assertFalse(k.conquer());for(int i=0;i<3;i++)assertTrue(k.recruit());assertTrue(k.conquer());assertEquals(2,k.territory);}
 @Test public void offlineCap(){Kingdom k=new Kingdom();k.tick(Long.MAX_VALUE);assertEquals(28900,k.gold);}
 @Test public void failedPurchasePreservesResources(){Kingdom k=new Kingdom();k.wood=0;assertFalse(k.upgrade(0));assertEquals(100,k.gold);assertEquals(80,k.stone);assertEquals(1,k.levels[0]);}
 @Test public void capacityLimit(){Kingdom k=new Kingdom();k.soldiers=k.capacity();assertFalse(k.recruit());assertEquals(100,k.food);}
 @Test public void failedConquestPreservesArmy(){Kingdom k=new Kingdom();k.soldiers=3;k.food=0;assertFalse(k.conquer());assertEquals(3,k.soldiers);assertEquals(1,k.territory);}
 @Test public void conquestEconomy(){Kingdom k=new Kingdom();for(int i=0;i<3;i++)assertTrue(k.recruit());assertTrue(k.conquer());assertEquals(255,k.gold);assertEquals(10,k.food);assertEquals(2,k.soldiers);assertEquals(2,k.territory);}
 @Test public void maximumLevelDoesNotCharge(){Kingdom k=new Kingdom();k.levels[0]=100;long before=k.gold;assertFalse(k.upgrade(0));assertEquals(before,k.gold);}
}
