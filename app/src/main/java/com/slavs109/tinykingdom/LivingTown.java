package com.slavs109.tinykingdom;
import java.util.Random;
/** Persistent, deterministic first layer of the living town simulation. */
public final class LivingTown {
 public static final String[] NAMES={"Mara","Osric","Bram","Ada","Silas","Rowan"};
 public static final String[] TRAITS={"Ambitious","Sarcastic","Generous","Paranoid","Greedy","Curious"};
 public static final String[] PETS={"Black-and-white corgi","Orange tabby","Raven","Fox","Miniature griffin","Calico cat"};
 public static final String[] SHOPS={"Bakery","Inn","Blacksmith","Apothecary","Market","Library"};
 public final int[] trust={50,50,50,50,50,50}, wealth={0,0,0,0,0,0};
 public final boolean[] shops=new boolean[6];
 public long seed=1, day=0, remainder=0;
 public int mercy=0;
 public String event="The town awaits its first story.";
 public void advance(long seconds, Kingdom k){
  remainder+=Math.max(0,Math.min(28800,seconds));
  while(remainder>=60){remainder-=60;day++; Random random=new Random(seed+day);
   int i=random.nextInt(6), j=(i+1+random.nextInt(5))%6;
   wealth[i]+=5+random.nextInt(10);
   if(!shops[i]&&wealth[i]>=40){shops[i]=true;wealth[i]-=40;event=NAMES[i]+" opened a "+SHOPS[i]+".";}
   else if(shops[i]&&k.food>=2){k.food-=2;k.gold+=3;wealth[i]+=2;event=NAMES[i]+" served customers at the "+SHOPS[i]+".";}
   else {trust[j]=Math.max(0,Math.min(100,trust[j]+(random.nextBoolean()?2:-2)));event=NAMES[i]+" traded gossip with "+NAMES[j]+".";}
  }
 }
 public boolean aid(int i,Kingdom k){if(i<0||i>=6||k.gold<10)return false;k.gold-=10;trust[i]=Math.min(100,trust[i]+10);mercy=Math.min(100,mercy+1);event=NAMES[i]+" remembers your generosity.";return true;}
 public String talk(int i){String[] lines={"I intend to own this town. Legally, if convenient.","The royal budget is a wonderful work of fiction.","Even the dead deserve a decent funeral. Especially my creditors.","The pigeons know too much.","Taxes? I prefer the term involuntary donations.","I found a cursed spoon. It stirs itself."};return NAMES[i]+" ("+TRAITS[i]+"): "+lines[i]+" Trust: "+trust[i]+". Pet: "+PETS[i];}
}