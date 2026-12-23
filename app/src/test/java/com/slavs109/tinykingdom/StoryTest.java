package com.slavs109.tinykingdom;

import static org.junit.Assert.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.*;
import org.junit.Test;

/** Reads every line of the story and plays every tale both ways. */
public class StoryTest {
    private static final Path ASSETS = Paths.get("src/main/assets");
    private static String read(String n) { try { return new String(Files.readAllBytes(ASSETS.resolve(n)), StandardCharsets.UTF_8); } catch (java.io.IOException e) { throw new AssertionError(e); } }
    private static Set<String> sprites() { Set<String> s = new HashSet<>(); for (String l : read("sprites.txt").split("\n")) s.add(l.split(" ")[0]); return s; }
    private final Story st = new Story(read("story.txt"));
    private static Kingdom rich(int land) { Kingdom k = new Kingdom(); k.gold = k.wood = k.stone = k.food = 1_000_000; k.iron = 100_000; k.territory = land; for (int i = 0; i < 6; i++) k.levels[i] = 20; return k; }

    @Test public void everyLineCanBePerformed() {
        Set<String> art = sprites(), ids = new HashSet<>(), places = new HashSet<>(Arrays.asList("forest", "marsh", "snow", "coast", "ink", "town", "hall", "library_in", "inn")), sounds = new HashSet<>(Arrays.asList("build", "error", "achievement", "upgrade")); int chapters = 0, folk = 0, guests = 0;
        for (Story.Tale t : st.tales) {
            assertTrue("id twice: " + t.id, ids.add(t.id)); assertTrue(t.id + " place", places.contains(t.bg)); if (t.main()) chapters++; else if (t.guest()) guests++; else folk++; Set<String> on = new HashSet<>(), gone = new HashSet<>(); int choices = 0; boolean speech = false;
            for (Story.Line l : t.lines) { String at = t.id + ": " + l.who + " " + l.text; if (l.flag != null) assertTrue(at + " flag", st.allFlags.contains(l.flag)); switch (l.op) {
                case '+': assertTrue(at, art.contains(l.who + ".body")); assertTrue(at, l.x >= 0 && l.x <= 100); on.add(l.who); break;
                case '-': assertTrue(at, on.contains(l.who)); break;
                case '*': assertTrue(at, on.contains(l.who)); assertTrue(at, Arrays.asList("cheer", "sad", "shake").contains(l.text)); break;
                case '%': assertTrue(at, art.contains(l.who)); break;
                case '!': assertTrue(at, Arrays.asList("night", "day", "shake", "confetti").contains(l.who) || l.who.startsWith("sound:") && sounds.contains(l.who.substring(6))); break;
                case '?': choices++; assertTrue(at + " too long for a button", l.text.length() <= 30); st.apply(l.who, rich(5)); break;
                case 's': assertTrue(at + " speaks before coming on", on.contains(l.who)); speech = true; assertTrue(at + " is " + l.text.length() + " long", l.text.length() <= 190); break;
                default: assertEquals(at, ':', l.op); speech = true; assertTrue(at, l.text.length() <= 190); } if (l.pick > 0) assertTrue(at + " answers a choice", choices >= l.pick); }
            assertTrue(t.id + " says something", speech); assertTrue(t.id + " choices", choices == 0 || choices == 2); if (t.guest()) assertEquals(t.id + " offers a choice", 2, choices);
        }
        assertEquals(19, chapters); assertEquals(31, folk); assertEquals(20, guests);
    }
    @Test public void theWholeStoryCanBeHeard() {
        for (int way = 1; way <= 2; way++) { Story s = new Story(read("story.txt")); Kingdom k = rich(1); Progress p = new Progress(); int last = -1; for (int land = 1; land <= 100; land++) { k.territory = land; k.knights = 10; p.trips = 12; for (Story.Tale t; (t = s.chapter(k, p)) != null; ) { assertTrue(s.finish(t, choice(t) ? way : 0, k, 5)); assertFalse("pays once", s.finish(t, 0, k, 5)); } for (Story.Tale t : s.tales) if (!t.guest() && !t.main() && !s.seen(t.id) && s.ready(t, k, p)) s.finish(t, choice(t) ? way : 0, k, 5); } for (Story.Tale t : s.tales) if (!t.guest()) assertTrue("never told: " + t.id, s.seen(t.id)); assertEquals("all six pages", 63, k.pages); assertTrue(k.mood <= 100); }
    }
    private static boolean choice(Story.Tale t) { for (Story.Line l : t.lines) if (l.op == '?') return true; return false; }
    @Test public void whatYouCannotAffordIsRefused() { Kingdom k = new Kingdom(); k.gold = 10; assertFalse(Story.affordable("gold-40x flag:a", k)); assertTrue(Story.affordable("gold-10x mood+3", k)); assertTrue(Story.affordable("mood+3", k)); assertEquals(-20, Story.goods("gold-20 wood+5x", k)[0]); }
    @Test public void aBrokeKingAlwaysHasAnAnswer() { Kingdom k = new Kingdom(); k.gold = k.wood = k.stone = k.food = 0; for (Story.Tale t : st.tales) { boolean any = !choice(t); for (Story.Line l : t.lines) if (l.op == '?') any |= Story.affordable(l.who, k); assertTrue(t.id, any); } }
    @Test public void visitorsAreSpacedOutAndNeverRunDry() { Kingdom k = rich(12); Progress p = new Progress(); long now = 1_800_000_000_000L; Set<String> met = new HashSet<>(); st.visit(now, k, p); for (int i = 0; i < 30; i++) { assertFalse(st.visit(now + 1000, k, p)); now += 301_000; assertTrue("visit " + i, st.visit(now, k, p)); assertFalse("one at a time", st.visit(now, k, p)); met.add(st.guest); st.finish(st.find(st.guest), 1, k, now); } assertEquals("everybody calls before anybody returns", 20, met.size()); }
    @Test public void tornPagesHelp() { Kingdom a = rich(6), b = rich(6); a.soldiers = b.soldiers = 20; b.pages = 63; assertTrue(b.rates()[3] > a.rates()[3]); assertTrue(b.moodGoal() > a.moodGoal()); assertEquals(new Battle(a).spirit + 1, new Battle(b).spirit); assertTrue(new Battle(b).order(0, Battle.ATTACK, 0, 1).get(0).damage > new Battle(a).order(0, Battle.ATTACK, 0, 1).get(0).damage); assertEquals(Trade.risk(2, 0, a) - 6, Trade.risk(2, 0, b)); }
    @Test public void championsFollowTheStory() { String[] who = {"Baron Crease", "Mother Inkblot", "Sir Snip", "The Moth Queen", "Captain Smudge", "Mother Inkblot"}; for (int i = 0; i < 6; i++) assertEquals(who[i], Battle.foes(5 * i + 5)[0].name); for (int land = 35; land < 100; land += 5) assertNotEquals("she has made her peace", "Mother Inkblot", Battle.foes(land)[0].name); Set<String> art = sprites(); for (int land = 1; land < 100; land++) for (Battle.Squad s : Battle.foes(land)) assertTrue(s.look, art.contains(s.look + ".body")); }
    @Test public void everybodyWhoTalksHasSomethingToSay() { Set<String> when = new HashSet<>(Arrays.asList("any", "day", "night", "rain", "hungry", "happy", "sad", "war")), art = sprites(); int n = 0; for (String l : read("barks.txt").split("\n")) { if (l.startsWith("#") || l.isEmpty()) continue; String[] f = l.split(" ", 3); assertTrue(l, art.contains(f[0] + ".body")); assertTrue(l, when.contains(f[1])); assertTrue(l, f[2].length() <= 46); n++; } assertTrue(n > 60); }
}
