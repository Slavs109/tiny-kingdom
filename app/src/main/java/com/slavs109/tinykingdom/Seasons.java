package com.slavs109.tinykingdom;

import java.util.Random;

/** The turning year: four seasons to a village year, a day and night that anybody can read off one clock, and the weather. */
final class Seasons {
    static final int SPRING = 0, SUMMER = 1, AUTUMN = 2, WINTER = 3, CLEAR = 0, RAIN = 1, STORM = 2, SNOW = 3, FOG = 4, HEAT = 5, WIND = 6;
    /** One day and night, a season and a stretch of weather, in seconds of play. */
    static final int DAY = 260, SEASON = (int) (Folk.YEAR / 4), SPELL = 50;
    static final String[] NAME = {"Spring", "Summer", "Autumn", "Winter"}, SKY = {"Clear skies", "Rain", "Thunderstorm", "Snow", "Fog", "Heat wave", "Strong wind"}, ICON = {"leaf", "sun", "food", "snow"}, SKY_ICON = {"sun", "rain", "bolt", "snow", "fog", "fire", "wind"};
    /** What each season and each sky does to a harvest, and to work out of doors. */
    private static final double[] CROP = {1.05, 1.2, 1.4, .45}, SKY_CROP = {1, 1.12, .85, .8, 1, .82, 1}, SKY_WORK = {1, .97, .80, .88, .96, .92, .96};
    /** How often each sky comes in each season, in parts of a hundred. */
    private static final int[][] ODDS = {{46, 30, 8, 0, 8, 0, 8}, {52, 14, 12, 0, 0, 16, 6}, {38, 24, 8, 0, 14, 0, 16}, {34, 0, 0, 44, 12, 0, 10}};

    static int at(Kingdom k) { return (int) (k.clock / SEASON) % 4; }
    static float phase(Kingdom k) { return (float) (k.clock % SEASON / SEASON); }
    /** The sky for a moment; the same moment always has the same weather. */
    static int sky(long clock, int season) { Random r = new Random(clock / SPELL * 7919L + season * 31L + 17); r.nextInt(); int q = r.nextInt(100); for (int i = 0; i < 7; i++) if ((q -= ODDS[season][i]) < 0) return i; return CLEAR; }
    static int sky(Kingdom k) { return sky((long) k.clock, at(k)); }
    /** 0 to 1 through a day that starts at midnight. */
    static float day(double clock) { return (float) (clock % DAY / DAY); }
    static boolean dark(double clock) { float d = day(clock); return d < .2f || d > .8f; }
    static double crop(Kingdom k) { return CROP[at(k)] * SKY_CROP[sky(k)]; }
    static double work(Kingdom k) { return SKY_WORK[sky(k)] * (dark(k.clock) ? .85 : 1.1); }
    /** Fires burn all winter, and nobody minds as long as there is wood. */
    static double hearth(Kingdom k) { return at(k) == WINTER ? k.people() * .015 : 0; }
    static String note(int season) { return new String[] {"Seeds go in, and lambs come out", "Long days and full barrows", "Harvest! Fill the barns", "Little grows. Everybody eats from the barn"}[season]; }
    static String change(double v) { long p = Math.round((v - 1) * 100); return (p >= 0 ? "+" : "") + p + "%"; }
}
