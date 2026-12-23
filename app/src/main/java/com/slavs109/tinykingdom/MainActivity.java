package com.slavs109.tinykingdom;

import android.app.Activity;
import android.app.ActivityManager;
import android.content.Context;
import android.content.SharedPreferences;
import android.graphics.Insets;
import android.graphics.Typeface;
import android.os.Build;
import android.os.Bundle;
import android.util.Log;
import android.view.DisplayCutout;
import android.view.HapticFeedbackConstants;
import android.view.View;
import android.view.WindowInsets;
import android.view.WindowInsetsController;
import android.view.WindowManager;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;

/** Android shell: owns saved data, sound, images and the window. The game itself is plain Java. */
public class MainActivity extends Activity implements Platform {
    private SharedPreferences prefs; private Pages pages; private Audio audio; private Game game; private GameView view;

    @Override protected void onCreate(Bundle state) {
        super.onCreate(state); prefs = getSharedPreferences("kingdom", 0);
        if (Build.VERSION.SDK_INT >= 28) { WindowManager.LayoutParams p = getWindow().getAttributes(); p.layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES; getWindow().setAttributes(p); }
        pages = new Pages(getAssets(), () -> { if (view != null) view.postInvalidate(); }); audio = new Audio(getAssets());
        if (!prefs.contains("graphics")) { ActivityManager m = (ActivityManager) getSystemService(Context.ACTIVITY_SERVICE); put("graphics", m.isLowRamDevice() ? 0 : m.getMemoryClass() < 192 ? 1 : 2); }
        game = new Game(this);
        AndroidGfx g = new AndroidGfx(pages, Typeface.createFromAsset(getAssets(), "fonts/title.ttf"), Typeface.createFromAsset(getAssets(), "fonts/body.ttf"), Typeface.createFromAsset(getAssets(), "fonts/bold.ttf"));
        view = new GameView(this, game, g); view.setId(R.id.game); setContentView(view); view.setOnApplyWindowInsetsListener((v, i) -> { inset(i); return i; });
    }
    /** The scene runs edge to edge; controls stay clear of cutouts and rounded corners. */
    @SuppressWarnings("deprecation") private void inset(WindowInsets i) {
        if (Build.VERSION.SDK_INT >= 30) { Insets c = i.getInsets(WindowInsets.Type.displayCutout() | WindowInsets.Type.systemBars()); view.insets(c.left, c.top, c.right, c.bottom); }
        else { int l = i.getSystemWindowInsetLeft(), t = 0, r = i.getSystemWindowInsetRight(), b = i.getSystemWindowInsetBottom(); if (Build.VERSION.SDK_INT >= 28) { DisplayCutout c = i.getDisplayCutout(); if (c != null) { l = Math.max(l, c.getSafeInsetLeft()); t = c.getSafeInsetTop(); r = Math.max(r, c.getSafeInsetRight()); b = Math.max(b, c.getSafeInsetBottom()); } } view.insets(l, t, r, b); }
    }
    /** Hides the status bar only. Hiding navigation too makes Android cover the game with a full-screen notice on first run. */
    @SuppressWarnings("deprecation") private void immerse() {
        if (Build.VERSION.SDK_INT >= 29) getWindow().setNavigationBarContrastEnforced(false);
        if (Build.VERSION.SDK_INT >= 30) { getWindow().setDecorFitsSystemWindows(false); WindowInsetsController c = getWindow().getInsetsController(); if (c != null) { c.hide(WindowInsets.Type.statusBars()); c.setSystemBarsBehavior(WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE); } }
        else getWindow().getDecorView().setSystemUiVisibility(View.SYSTEM_UI_FLAG_FULLSCREEN | View.SYSTEM_UI_FLAG_LAYOUT_STABLE | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION);
    }
    @Override public void onWindowFocusChanged(boolean has) { super.onWindowFocusChanged(has); if (has) immerse(); }
    @Override protected void onResume() { super.onResume(); immerse(); game.resume(); view.run(true); }
    @Override protected void onPause() { view.run(false); game.pause(); audio.silence(); if (view.frames > 0) Log.i("TinyKingdom", "frames=" + view.frames + " meanDrawMicros=" + view.busyNanos / view.frames / 1000); super.onPause(); }
    @Override protected void onDestroy() { audio.close(); pages.close(); super.onDestroy(); }
    @Override public void onTrimMemory(int level) { super.onTrimMemory(level); pages.trim(); }
    @SuppressWarnings({"deprecation", "MissingSuperCall"}) @Override public void onBackPressed() { if (!game.back()) super.onBackPressed(); }

    // ---- Platform
    @Override public String asset(String name) { try (InputStream in = getAssets().open(name)) { ByteArrayOutputStream o = new ByteArrayOutputStream(); byte[] b = new byte[8192]; int n; while ((n = in.read(b)) > 0) o.write(b, 0, n); return o.toString("UTF-8"); } catch (IOException e) { throw new IllegalStateException(name, e); } }
    @Override public boolean ready(String page) { return pages.get(page) != null; }
    @Override public void quality(int level) { pages.quality(level); }
    @Override public long now() { return System.currentTimeMillis(); }
    @Override public long getLong(String key, long f) { return prefs.getLong(key, f); }
    @Override public int getInt(String key, int f) { return prefs.getInt(key, f); }
    @Override public String getText(String key, String f) { return prefs.getString(key, f); }
    @Override public boolean has(String key) { return prefs.contains(key); }
    @Override public void put(Object... kv) { SharedPreferences.Editor e = prefs.edit(); for (int i = 0; i < kv.length; i += 2) { String key = (String) kv[i]; Object v = kv[i + 1]; if (v == null) e.remove(key); else if (v instanceof Long) e.putLong(key, (Long) v); else if (v instanceof String) e.putString(key, (String) v); else e.putInt(key, (Integer) v); } e.apply(); }
    @Override public void sound(String name, float v) { audio.play(name, v); }
    @Override public void loop(int channel, String name, float v) { audio.loop(channel, name, v); }
    @Override public void haptic(int s) { view.performHapticFeedback(s >= 3 && Build.VERSION.SDK_INT >= 30 ? HapticFeedbackConstants.REJECT : s == 2 && Build.VERSION.SDK_INT >= 30 ? HapticFeedbackConstants.CONFIRM : HapticFeedbackConstants.VIRTUAL_KEY); }
    @Override public void exit() { finish(); }
}
