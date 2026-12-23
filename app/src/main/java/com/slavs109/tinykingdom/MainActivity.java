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
import android.widget.*;
public class MainActivity extends Activity {
 final Kingdom k=new Kingdom(); final Handler handler=new Handler(Looper.getMainLooper());
 SharedPreferences prefs; TextView stats, message; Button[] upgrades=new Button[6]; long last;
 final Runnable clock=new Runnable(){public void run(){advance();refresh();handler.postDelayed(this,1000);}};
 void advance(){long now=System.currentTimeMillis();long elapsed=Math.max(0,(now-last)/1000);if(elapsed>0){k.tick(elapsed);last=now;save();}}
 void save(){SharedPreferences.Editor e=prefs.edit().putLong("gold",k.gold).putLong("wood",k.wood).putLong("stone",k.stone).putLong("food",k.food).putInt("soldiers",k.soldiers).putInt("territory",k.territory).putLong("last",last);for(int i=0;i<6;i++)e.putInt("level"+i,k.levels[i]);e.apply();}
 @Override public void onCreate(Bundle b){super.onCreate(b);prefs=getSharedPreferences("kingdom",0);k.gold=prefs.getLong("gold",100);k.wood=prefs.getLong("wood",100);k.stone=prefs.getLong("stone",80);k.food=prefs.getLong("food",100);k.soldiers=prefs.getInt("soldiers",0);k.territory=prefs.getInt("territory",1);for(int i=0;i<6;i++)k.levels[i]=prefs.getInt("level"+i,1);last=prefs.getLong("last",System.currentTimeMillis());advance();
 ScrollView scroll=new ScrollView(this);LinearLayout root=new LinearLayout(this);root.setOrientation(1);root.setPadding(24,48,24,32);root.setBackgroundColor(Color.rgb(22,34,31));scroll.addView(root);setContentView(scroll);
 TextView title=label("TINY KINGDOM",28);root.addView(title);root.addView(label("Build • Prosper • Conquer",16));root.addView(new Village(),new LinearLayout.LayoutParams(-1,220));stats=label("",18);root.addView(stats);message=label("Welcome, ruler.",16);root.addView(message);
 for(int i=0;i<6;i++){final int n=i;Button button=new Button(this);upgrades[i]=button;root.addView(button);button.setOnClickListener(v->{message.setText(k.upgrade(n)?"Building upgraded":"Not enough resources or maximum level");save();refresh();});}
 Button recruit=new Button(this);recruit.setText("Recruit soldier");root.addView(recruit);recruit.setOnClickListener(v->{message.setText(k.recruit()?"Soldier recruited":"Need food, gold and housing");save();refresh();});
 Button conquer=new Button(this);conquer.setText("Conquer territory");root.addView(conquer);conquer.setOnClickListener(v->{message.setText(k.conquer()?"Territory conquered":"Need more soldiers and food");save();refresh();});refresh();}
 TextView label(String s,int size){TextView t=new TextView(this);t.setText(s);t.setTextSize(size);t.setTextColor(0xfff4e6bd);t.setPadding(4,8,4,8);return t;}
 void refresh(){stats.setText("Gold "+k.gold+"   Wood "+k.wood+"\nStone "+k.stone+"   Food "+k.food+"\nSoldiers "+k.soldiers+"/"+k.capacity()+"   Lands "+k.territory);for(int i=0;i<6;i++)upgrades[i].setText(Kingdom.NAMES[i]+" Lv "+k.levels[i]+" • Upgrade "+k.cost(i));}
 @Override protected void onResume(){super.onResume();handler.removeCallbacks(clock);handler.post(clock);}
 @Override protected void onPause(){handler.removeCallbacks(clock);advance();save();super.onPause();}
 class Village extends View {final Paint p=new Paint();Village(){super(MainActivity.this);}void rect(Canvas c,int color,int x,int y,int w,int h){p.setColor(color);c.drawRect(x,y,x+w,y+h,p);}protected void onDraw(Canvas c){super.onDraw(c);c.save();c.scale(getWidth()/160f,getHeight()/64f);c.drawColor(0xff83b6b4);rect(c,0xff527a45,0,30,160,34);rect(c,0xffb99b68,0,51,160,7);for(int i=0;i<6;i++){int x=5+i*25;rect(c,0xffd8c49a,x,30,19,21);rect(c,0xff874c38,x-2,25,23,6);rect(c,0xff874c38,x+2,21,15,4);rect(c,0xff4c392b,x+7,41,5,10);rect(c,0xfff5d878,x+3,34,4,4);}c.restore();}}
}