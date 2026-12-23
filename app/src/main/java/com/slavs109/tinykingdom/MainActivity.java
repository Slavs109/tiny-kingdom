package com.slavs109.tinykingdom;
import android.app.Activity;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.content.SharedPreferences;
import android.graphics.Canvas;
import android.graphics.Paint;
import android.graphics.Color;
import android.view.View;
import android.view.WindowInsets;
import android.os.Build;
import android.graphics.Insets;
import android.widget.*;
public class MainActivity extends Activity {
 final Kingdom k=new Kingdom(); final LivingTown town=new LivingTown(); TextView townStatus; final Handler handler=new Handler(Looper.getMainLooper());
 SharedPreferences prefs; TextView stats, message; Button[] upgrades=new Button[6]; long last;
 final Runnable clock=new Runnable(){public void run(){advance();refresh();handler.postDelayed(this,1000);}};
 void advance(){long now=System.currentTimeMillis();long elapsed=Math.max(0,(now-last)/1000);if(elapsed>0){k.tick(elapsed);town.advance(elapsed,k);last+=elapsed*1000;save();}}
 void save(){SharedPreferences.Editor e=prefs.edit().putLong("gold",k.gold).putLong("wood",k.wood).putLong("stone",k.stone).putLong("food",k.food).putInt("soldiers",k.soldiers).putInt("territory",k.territory).putLong("last",last);for(int i=0;i<6;i++)e.putInt("level"+i,k.levels[i]);e.putLong("townSeed",town.seed).putLong("townDay",town.day).putLong("townRemainder",town.remainder).putInt("townMercy",town.mercy).putString("townEvent",town.event);for(int i=0;i<6;i++){e.putInt("townTrust"+i,town.trust[i]).putInt("townWealth"+i,town.wealth[i]).putBoolean("townShop"+i,town.shops[i]);}e.apply();}
 @Override public void onCreate(Bundle b){super.onCreate(b);prefs=getSharedPreferences("kingdom",0);k.gold=prefs.getLong("gold",100);k.wood=prefs.getLong("wood",100);k.stone=prefs.getLong("stone",80);k.food=prefs.getLong("food",100);k.soldiers=prefs.getInt("soldiers",0);k.territory=prefs.getInt("territory",1);for(int i=0;i<6;i++)k.levels[i]=prefs.getInt("level"+i,1);town.seed=prefs.getLong("townSeed",System.currentTimeMillis());town.day=prefs.getLong("townDay",0);town.remainder=prefs.getLong("townRemainder",0);town.mercy=prefs.getInt("townMercy",0);town.event=prefs.getString("townEvent",town.event);for(int i=0;i<6;i++){town.trust[i]=prefs.getInt("townTrust"+i,50);town.wealth[i]=prefs.getInt("townWealth"+i,0);town.shops[i]=prefs.getBoolean("townShop"+i,false);}last=prefs.getLong("last",System.currentTimeMillis());advance();
 ScrollView scroll=new ScrollView(this);LinearLayout root=new LinearLayout(this);root.setOrientation(LinearLayout.VERTICAL);root.setPadding(dp(12),dp(16),dp(12),dp(16));root.setBackgroundColor(Color.rgb(22,34,31));scroll.addView(root);setContentView(scroll);
 if(Build.VERSION.SDK_INT>=35){scroll.setOnApplyWindowInsetsListener((v,insets)->{Insets bars=insets.getInsets(WindowInsets.Type.systemBars()|WindowInsets.Type.displayCutout());root.setPadding(dp(12)+bars.left,dp(16)+bars.top,dp(12)+bars.right,dp(16)+bars.bottom);return insets;});scroll.requestApplyInsets();}

 TextView title=label("TINY KINGDOM",28);root.addView(title);root.addView(label("Build • Prosper • Conquer",16));root.addView(new Village(),new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT,dp(100)));stats=label("",18);stats.setId(R.id.stats);root.addView(stats);message=label("Welcome, ruler.",16);message.setId(R.id.message);message.setAccessibilityLiveRegion(View.ACCESSIBILITY_LIVE_REGION_POLITE);root.addView(message);root.addView(label("Living town",22));townStatus=label("",16);root.addView(townStatus);Button citizens=new Button(this);citizens.setText("Meet the villagers");root.addView(citizens);citizens.setOnClickListener(v->new android.app.AlertDialog.Builder(this).setTitle("Villagers").setItems(LivingTown.NAMES,(d,i)->new android.app.AlertDialog.Builder(this).setTitle(LivingTown.NAMES[i]).setMessage(town.talk(i)).setPositiveButton("Give 10 gold",(dialog,w)->{message.setText(town.aid(i,k)?town.event:"Not enough gold");save();refresh();}).setNegativeButton("Leave",null).show()).show());
 for(int i=0;i<6;i++){final int n=i;Button button=new Button(this);button.setId(new int[]{R.id.farm,R.id.lumber_mill,R.id.quarry,R.id.mine,R.id.house,R.id.castle}[n]);button.setMinHeight(dp(48));upgrades[i]=button;root.addView(button);button.setOnClickListener(v->{message.setText(k.upgrade(n)?"Building upgraded":"Not enough resources or maximum level");save();refresh();});}
 Button recruit=new Button(this);recruit.setId(R.id.recruit);recruit.setMinHeight(dp(48));recruit.setText("Recruit soldier");root.addView(recruit);recruit.setOnClickListener(v->{message.setText(k.recruit()?"Soldier recruited":"Need food, gold and housing");save();refresh();});
 Button conquer=new Button(this);conquer.setId(R.id.conquer);conquer.setMinHeight(dp(48));conquer.setText("Conquer territory");root.addView(conquer);conquer.setOnClickListener(v->{message.setText(k.conquer()?"Territory conquered":"Need more soldiers and food");save();refresh();});refresh();}
 int dp(int value){return Math.round(value*getResources().getDisplayMetrics().density);}
 TextView label(String s,int size){TextView t=new TextView(this);t.setText(s);t.setTextSize(size);t.setTextColor(0xfff4e6bd);t.setPadding(dp(2),dp(4),dp(2),dp(4));return t;}
 void refresh(){if(townStatus!=null){int count=0;for(boolean open:town.shops)if(open)count++;townStatus.setText("Day "+town.day+" • Businesses "+count+" • Mercy "+town.mercy+"\n"+town.event);}stats.setText("Gold "+k.gold+"   Wood "+k.wood+"\nStone "+k.stone+"   Food "+k.food+"\nSoldiers "+k.soldiers+"/"+k.capacity()+"   Lands "+k.territory);for(int i=0;i<6;i++)upgrades[i].setText(Kingdom.NAMES[i]+" Lv "+k.levels[i]+" • Upgrade "+k.cost(i));}
 @Override protected void onResume(){super.onResume();handler.removeCallbacks(clock);handler.post(clock);}
 @Override protected void onPause(){handler.removeCallbacks(clock);advance();save();super.onPause();}
 class Village extends View {final Paint p=new Paint();Village(){super(MainActivity.this);}void rect(Canvas c,int color,int x,int y,int w,int h){p.setColor(color);c.drawRect(x,y,x+w,y+h,p);}protected void onDraw(Canvas c){super.onDraw(c);c.save();c.scale(getWidth()/160f,getHeight()/64f);c.drawColor(0xff83b6b4);rect(c,0xff527a45,0,30,160,34);rect(c,0xffb99b68,0,51,160,7);for(int i=0;i<6;i++){int x=5+i*25;rect(c,0xffd8c49a,x,30,19,21);rect(c,0xff874c38,x-2,25,23,6);rect(c,0xff874c38,x+2,21,15,4);rect(c,0xff4c392b,x+7,41,5,10);rect(c,0xfff5d878,x+3,34,4,4);}c.restore();}}
}