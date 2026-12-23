package com.slavs109.tinykingdom;
import org.junit.Test;import static org.junit.Assert.*;
public class KingdomTest {
 @Test public void production(){Kingdom k=new Kingdom();k.tick(10);assertEquals(110,k.gold);k.tick(-1);assertEquals(110,k.gold);}
 @Test public void upgrade(){Kingdom k=new Kingdom();assertTrue(k.upgrade(0));assertEquals(2,k.levels[0]);assertEquals(80,k.gold);assertFalse(k.upgrade(-1));}
 @Test public void military(){Kingdom k=new Kingdom();assertFalse(k.conquer());for(int i=0;i<3;i++)assertTrue(k.recruit());assertTrue(k.conquer());assertEquals(2,k.territory);}
 @Test public void offlineCap(){Kingdom k=new Kingdom();k.tick(Long.MAX_VALUE);assertEquals(28900,k.gold);}
}