package com.slavs109.tinykingdom;

import android.content.Context;
import android.graphics.Canvas;
import android.graphics.Rect;
import android.os.Bundle;
import android.view.Choreographer;
import android.view.MotionEvent;
import android.view.View;
import android.view.accessibility.AccessibilityEvent;
import android.view.accessibility.AccessibilityManager;
import android.view.accessibility.AccessibilityNodeInfo;
import android.view.accessibility.AccessibilityNodeProvider;
import java.util.ArrayList;
import java.util.List;

/** Hosts the game: frame pacing, touch, and a virtual view tree for accessibility services and UI tests. */
final class GameView extends View implements Choreographer.FrameCallback {
    private final Game game; private final AndroidGfx gfx; private final float density;
    private long lastFrame, slowSince; private boolean running, slow; private int insetL, insetT, insetR, insetB, focused = -1; private String spoken = ""; private long spokenAt;
    int frames; long busyNanos;

    GameView(Context c, Game game, AndroidGfx gfx) { super(c); this.game = game; this.gfx = gfx; density = c.getResources().getDisplayMetrics().density; setImportantForAccessibility(IMPORTANT_FOR_ACCESSIBILITY_YES); setFocusable(true); }
    void insets(int l, int t, int r, int b) { insetL = l; insetT = t; insetR = r; insetB = b; invalidate(); }
    void run(boolean on) { if (on == running) return; running = on; lastFrame = 0; if (on) Choreographer.getInstance().postFrameCallback(this); else Choreographer.getInstance().removeFrameCallback(this); }

    /**
     * Draws on every n-th screen refresh, so motion is even on 60, 90 and 120 Hz screens alike: at least 60 fps in play,
     * up to 120 on Ultra, and 30 on Low, when the device cannot keep up, or after a while without a touch.
     */
    @Override public void doFrame(long now) {
        if (!running) return; Choreographer.getInstance().postFrameCallback(this); float hz = getDisplay() == null ? 60 : Math.max(30, getDisplay().getRefreshRate()), want = game.gfx == 0 || slow || !game.busy() ? 30 : game.gfx == 3 ? 120 : 60; long beat = (long) (1e9 / hz), gone = now - lastFrame; int every = Math.max(1, (int) (hz / want + .05f));
        if (lastFrame != 0 && gone < beat * every - beat / 2) return;
        if (lastFrame != 0 && !slow) { if (gone > 27_000_000L && every * beat < 25_000_000L && game.screen == Game.PLAY) { if (slowSince == 0) slowSince = now; else if (now - slowSince > 3_000_000_000L) slow = true; } else slowSince = 0; }
        float dt = lastFrame == 0 ? .016f : Math.min(.05f, Math.max(1, Math.round((double) gone / beat)) * beat / 1e9f); lastFrame = now; game.update(dt); invalidate(); speak(now);
    }
    @Override protected void onDraw(Canvas canvas) { long s = System.nanoTime(); gfx.on(canvas); game.draw(gfx, getWidth(), getHeight(), scale(), insetL, insetT, insetR, insetB); busyNanos += System.nanoTime() - s; frames++; }
    /** Keeps the interface usable on very small windows by shrinking it slightly. */
    private float scale() { return Math.min(density, Math.min(getWidth(), getHeight()) / 340f); }

    @Override public boolean onTouchEvent(MotionEvent e) {
        int a = e.getActionMasked(), n = e.getPointerCount(); float x1 = n > 1 ? e.getX(1) : 0, y1 = n > 1 ? e.getY(1) : 0;
        switch (a) {
            case MotionEvent.ACTION_DOWN: game.touch(0, 1, e.getX(), e.getY(), 0, 0); break;
            case MotionEvent.ACTION_MOVE: game.touch(1, n, e.getX(), e.getY(), x1, y1); break;
            case MotionEvent.ACTION_UP: game.touch(2, 1, e.getX(), e.getY(), 0, 0); performClick(); break;
            case MotionEvent.ACTION_CANCEL: game.touch(3, 1, e.getX(), e.getY(), 0, 0); break;
            default:
        }
        return true;
    }
    @Override public boolean performClick() { super.performClick(); return true; }

    // ---- accessibility: each on-screen control is a virtual child
    private List<Game.Hit> controls() { List<Game.Hit> out = new ArrayList<>(); for (Game.Hit q : game.hits) if (q.label != null) out.add(q); return out; }
    private static String clean(String s) { return s.replace("\u200b", ""); }
    private void speak(long now) {
        AccessibilityManager m = (AccessibilityManager) getContext().getSystemService(Context.ACCESSIBILITY_SERVICE); if (m == null || !m.isEnabled() || now - spokenAt < 700_000_000L) return;
        StringBuilder b = new StringBuilder(); for (Game.Hit q : game.hits) if (q.label != null) b.append(q.label).append((int) q.l / 8).append(',').append((int) q.t / 8).append(';'); String s = b.toString(); if (s.equals(spoken)) return; spoken = s; spokenAt = now;
        AccessibilityEvent e = AccessibilityEvent.obtain(AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED); e.setSource(this); e.setPackageName(getContext().getPackageName()); e.setContentChangeTypes(AccessibilityEvent.CONTENT_CHANGE_TYPE_SUBTREE); if (getParent() != null) getParent().requestSendAccessibilityEvent(this, e);
    }
    private final AccessibilityNodeProvider nodes = new AccessibilityNodeProvider() {
        @Override public AccessibilityNodeInfo createAccessibilityNodeInfo(int id) {
            List<Game.Hit> all = controls();
            if (id == View.NO_ID) { AccessibilityNodeInfo n = AccessibilityNodeInfo.obtain(GameView.this); onInitializeAccessibilityNodeInfo(n); for (int i = 0; i < all.size(); i++) n.addChild(GameView.this, i); return n; }
            if (id < 0 || id >= all.size()) return null; Game.Hit q = all.get(id); AccessibilityNodeInfo n = AccessibilityNodeInfo.obtain(GameView.this, id); float d = scale(); int[] at = new int[2]; getLocationOnScreen(at);
            n.setPackageName(getContext().getPackageName()); n.setClassName(q.action != null ? "android.widget.Button" : "android.widget.TextView"); n.setParent(GameView.this); n.setText(clean(q.label)); n.setContentDescription(clean(q.label)); if (q.id != null) n.setViewIdResourceName(getContext().getPackageName() + ":id/" + q.id);
            Rect r = new Rect(Math.round(q.l * d) + at[0], Math.round(q.t * d) + at[1], Math.round(q.r * d) + at[0], Math.round(q.b * d) + at[1]); if (!r.intersect(at[0], at[1], at[0] + getWidth(), at[1] + getHeight())) r.set(0, 0, 0, 0); n.setBoundsInScreen(r); n.setVisibleToUser(!r.isEmpty()); n.setEnabled(true); n.setFocusable(true); n.setClickable(q.action != null); if (q.action != null) n.addAction(AccessibilityNodeInfo.AccessibilityAction.ACTION_CLICK);
            n.setAccessibilityFocused(focused == id); n.addAction(focused == id ? AccessibilityNodeInfo.AccessibilityAction.ACTION_CLEAR_ACCESSIBILITY_FOCUS : AccessibilityNodeInfo.AccessibilityAction.ACTION_ACCESSIBILITY_FOCUS); return n;
        }
        @Override public boolean performAction(int id, int action, Bundle args) {
            if (id == View.NO_ID) return performAccessibilityAction(action, args); List<Game.Hit> all = controls(); if (id < 0 || id >= all.size()) return false;
            if (action == AccessibilityNodeInfo.ACTION_CLICK && all.get(id).action != null) { all.get(id).action.run(); invalidate(); return true; }
            if (action == AccessibilityNodeInfo.ACTION_ACCESSIBILITY_FOCUS) { focused = id; note(id, AccessibilityEvent.TYPE_VIEW_ACCESSIBILITY_FOCUSED); return true; }
            if (action == AccessibilityNodeInfo.ACTION_CLEAR_ACCESSIBILITY_FOCUS) { focused = -1; note(id, AccessibilityEvent.TYPE_VIEW_ACCESSIBILITY_FOCUS_CLEARED); return true; } return false;
        }
    };
    private void note(int id, int type) { AccessibilityEvent e = AccessibilityEvent.obtain(type); e.setSource(this, id); e.setPackageName(getContext().getPackageName()); if (getParent() != null) getParent().requestSendAccessibilityEvent(this, e); }
    @Override public AccessibilityNodeProvider getAccessibilityNodeProvider() { return nodes; }
}
