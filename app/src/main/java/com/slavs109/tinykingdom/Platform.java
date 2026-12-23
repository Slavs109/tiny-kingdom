package com.slavs109.tinykingdom;

/** Device services the game needs. */
interface Platform {
    String asset(String name);
    /** Starts loading an image page if needed; true once it can be drawn. */
    boolean ready(String page);
    void quality(int level);

    long now();
    long getLong(String key, long fallback);
    int getInt(String key, int fallback);
    String getText(String key, String fallback);
    boolean has(String key);
    /** Writes all pairs together. Values are Long, Integer or String; null removes the key. */
    void put(Object... pairs);

    void sound(String name, float volume);
    /** Loops a track on a channel (0 music, 1 ambience). null fades it out. */
    void loop(int channel, String name, float volume);
    void haptic(int strength);
    void exit();
}
