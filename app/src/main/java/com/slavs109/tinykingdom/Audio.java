package com.slavs109.tinykingdom;

import android.content.res.AssetFileDescriptor;
import android.content.res.AssetManager;
import android.media.AudioAttributes;
import android.media.MediaPlayer;
import android.media.SoundPool;
import android.util.Log;
import java.io.IOException;
import java.util.HashMap;
import java.util.Map;

/** Short effects from a pool, music and ambience from two looping players. */
final class Audio {
    private static final String[] FX = {"sfx_tap", "sfx_open", "sfx_close", "sfx_coin", "sfx_wood", "sfx_stone", "sfx_food", "sfx_build", "sfx_chop", "sfx_anvil", "sfx_pick", "sfx_error", "sfx_sword1", "sfx_sword2", "sfx_sword3", "sfx_march", "sfx_crash", "sfx_upgrade", "sfx_achievement", "sfx_recruit", "sting_victory", "sting_defeat"};
    private final AssetManager assets; private final Map<String, Integer> ids = new HashMap<>(); private final SoundPool pool;
    private final MediaPlayer[] player = new MediaPlayer[2]; private final AudioAttributes how = new AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build();

    Audio(AssetManager assets) {
        this.assets = assets; pool = new SoundPool.Builder().setMaxStreams(10).setAudioAttributes(new AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()).build();
        for (String n : FX) try (AssetFileDescriptor f = assets.openFd("audio/" + n + ".ogg")) { ids.put(n.substring(n.indexOf('_') + 1), pool.load(f, 1)); } catch (IOException e) { Log.w("TinyKingdom", "No sound " + n, e); }
    }
    void play(String name, float v) { Integer id = ids.get(name); if (id != null && v > .003f) pool.play(id, Math.min(1, v), Math.min(1, v), 1, 0, 1); }
    void loop(int channel, String name, float v) {
        stop(channel); if (name == null || v <= .003f) return;
        MediaPlayer m = new MediaPlayer(); player[channel] = m;
        try (AssetFileDescriptor f = assets.openFd("audio/" + name + ".ogg")) { m.setAudioAttributes(how); m.setDataSource(f.getFileDescriptor(), f.getStartOffset(), f.getLength()); m.setLooping(true); m.setVolume(v, v); m.setOnPreparedListener(p -> { if (player[channel] == p) p.start(); }); m.setOnErrorListener((p, a, b) -> true); m.prepareAsync(); }
        catch (IOException | IllegalStateException e) { Log.w("TinyKingdom", "No track " + name, e); stop(channel); }
    }
    private void stop(int channel) { if (player[channel] != null) { player[channel].release(); player[channel] = null; } }
    void silence() { stop(0); stop(1); pool.autoPause(); }
    void close() { silence(); pool.release(); }
}
