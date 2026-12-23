package com.slavs109.tinykingdom;
public final class Kingdom {
 public long gold=100, wood=100, stone=80, food=100;
 public int soldiers=0, territory=1;
 public final int[] levels={1,1,1,1,1,1};
 public static final String[] NAMES={"Farm","Lumber mill","Quarry","Mine","House","Castle"};
 public long cost(int i){return 20L*levels[i]*levels[i];}
 public int capacity(){return levels[4]*10;}
 public void tick(long seconds){long t=Math.max(0,Math.min(28800,seconds)); food+=t*levels[0];wood+=t*levels[1];stone+=t*levels[2];gold+=t*levels[3];}
 public boolean upgrade(int i){if(i<0||i>=6||levels[i]>=100)return false;long c=cost(i);if(wood<c||stone<c||gold<c)return false;wood-=c;stone-=c;gold-=c;levels[i]++;return true;}
 public boolean recruit(){if(soldiers>=capacity()||food<20||gold<15)return false;food-=20;gold-=15;soldiers++;return true;}
 public boolean conquer(){int need=territory*3;if(soldiers<need||food<need*10L||territory>=100)return false;food-=need*10L;soldiers-=need/2;territory++;gold+=territory*100L;return true;}
}