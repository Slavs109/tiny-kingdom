"""Original score, ambience and effects for Tiny Kingdom.

The music is composed here and played with FluidR3 GM note samples (Frank Wen, CC BY 3.0).
Ambience and most effects are synthesised from scratch.   usage: audio.py <FluidR3_GM dir> <out dir> [parts, comma separated]
"""
import sys, os, re, subprocess, numpy as np
SF, OUT = sys.argv[1:3]; SR = 44100; os.makedirs(OUT, exist_ok=True); rng = np.random.default_rng(3); _c = {}
N = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}; FL = ['C', 'Db', 'D', 'Eb', 'E', 'F', 'Gb', 'G', 'Ab', 'A', 'Bb', 'B']
def midi(s): m = re.match(r'([A-G])([#b]?)(\d)', s); return 12*(int(m[3])+1)+N[m[1]]+{'#': 1, 'b': -1, '': 0}[m[2]]
def sample(inst, m):
    if (inst, m) not in _c:
        raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', f'{SF}/{inst}-mp3/{FL[m%12]}{m//12-1}.mp3', '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True).stdout
        _c[inst, m] = np.frombuffer(raw, np.float32)
    return _c[inst, m]
class Song:
    def __init__(s, bpm, beats): s.b = 60/bpm; s.n = int(beats*s.b*SR); s.x = np.zeros((s.n, 2), np.float32); s.wet = np.zeros((s.n, 2), np.float32)
    def note(s, inst, m, t, d, v=.5, pan=0, rel=.25, att=0, wet=.3):
        a = sample(inst, m); L = min(len(a), int((d*s.b+rel)*SR)); a = a[:L].copy(); r = min(L, int(rel*SR)); a[-r:] *= np.linspace(1, 0, r)**1.5
        if att: k = min(L, int(att*SR)); a[:k] *= np.linspace(0, 1, k)
        i = (np.arange(L)+int((t*s.b+rng.uniform(0, .010))*SR)) % s.n; st = np.stack([a*(1-max(0, pan)), a*(1+min(0, pan))], 1)*v*rng.uniform(.9, 1.05); np.add.at(s.x, i, st); np.add.at(s.wet, i, st*wet)
    def line(s, inst, txt, t=0, v=.5, pan=0, tr=0, **k):
        for tok in txt.split():
            if tok == '|': continue
            p, d = tok.split(':'); d = float(d)
            if p != 'r': s.note(inst, midi(p)+tr, t, d*.96, v, pan, **k)
            t += d
        return t
    def out(s, name, q=4, loop=True, gain=.82):
        n = int(2.2*SR); ir = rng.normal(size=(n, 2))*np.exp(-np.arange(n)/SR*3.2)[:, None]; F = np.fft
        ir = F.irfft(F.rfft(ir, axis=0)*(1/(1+(np.fft.rfftfreq(n, 1/SR)/3200)**2))[:, None], n, axis=0); ir /= np.sqrt((ir**2).sum(0)); pad = np.zeros((s.n, 2)); pad[:min(n, s.n)] = ir[:s.n]
        y = s.x+F.irfft(F.rfft(s.wet, axis=0)*F.rfft(pad, axis=0), s.n, axis=0)*.8      # circular, so the loop point is seamless
        save(name, y, q, gain)
def save(name, y, q=4, gain=.82):
    y = np.asarray(y, np.float32); y = y/np.abs(y).max(); y = np.tanh(y*1.1)/np.tanh(1.1)*gain; ch = 2 if y.ndim == 2 else 1
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', str(ch), '-i', '-', '-c:a', 'libvorbis', '-q:a', str(q), f'{OUT}/{name}.ogg'], input=y.astype(np.float32).tobytes(), check=True); print(name, round(len(y)/SR, 1), 's')
CH = dict(Dm='D A D F A D', C='C G C E G C', Bb='Bb F Bb D F Bb', F='F C F A C F', G='G D G B D G', Am='A E A C E A', Gm='G D G Bb D G', A='A E A C# E A', D='D A D F# A D', Em='E B E G B E')
def voicing(c, base):
    out = []; last = base
    for p in CH[c].split():
        m = midi(p+'0')
        while m < last: m += 12
        out.append(m); last = m+1
    return out

def menu():      # "The Little Crown": a slow waltz
    prog = 'D G D A | D G Em A | Bb F C D | G D A D'.replace('|', '').split(); prog = prog*2; s = Song(92, len(prog)*3)
    for i, c in enumerate(prog):
        v = voicing(c, 38); t = i*3
        for k, q in enumerate([0, 2, 3, 4, 3, 2] if i % 2 else [0, 1, 3, 5, 4, 3]): s.note('orchestral_harp', v[q]+12, t+k*.5, 1.5, .36 if k else .5, -.25, rel=.9)
        s.note('cello', v[0], t, 2.9, .30, .2, rel=.4, att=.08)
        for q in (2, 3, 4): s.note('synth_strings_1', v[q]+12, t, 3, .10 if i < 16 else .15, .1, rel=.6, att=.35)
        if i >= 16: s.note('acoustic_guitar_nylon', v[2]+12, t+1, .8, .22, .4); s.note('acoustic_guitar_nylon', v[3]+12, t+2, .8, .2, .4)
    A = 'F#5:1.5 E5:.5 D5:1 | B4:2 D5:1 | A4:1.5 D5:.5 F#5:1 | E5:3 | F#5:1.5 G5:.5 A5:1 | B5:1 A5:1 G5:1 | F#5:.5 E5:.5 D5:1 E5:1 | E5:3 '
    B = 'D5:1.5 F5:.5 Bb5:1 | A5:2 F5:1 | G5:1 E5:1 C5:1 | D5:3 | B4:1 D5:1 G5:1 | F#5:1.5 E5:.5 D5:1 | C#5:1 E5:1 A4:1 | D5:3 '
    s.line('recorder', A+B, 0, .30, .12, rel=.12, att=.03, wet=.5); s.line('pan_flute', A+B, 48, .34, -.1, rel=.2, att=.04, wet=.5)
    s.line('violin', 'D5:3 | D5:3 | A5:3 | C#5:3 | A5:3 | D5:3 | G5:3 | A5:3 | F5:3 | C5:3 | E5:3 | F#5:3 | D5:3 | A5:3 | E5:3 | F#5:3', 48, .10, .35, att=.25, rel=.4, wet=.5); s.out('music_menu')
def village():   # "Market Morning": a light walking tune in D dorian
    prog = 'Dm C Dm Am Dm C G Dm F C Gm Dm Bb C Dm Dm'.split(); prog = prog*2; s = Song(104, len(prog)*4)
    for i, c in enumerate(prog):
        v = voicing(c, 45); t = i*4
        for k, q in enumerate([0, 3, 2, 4, 1, 3, 5, 3]): s.note('acoustic_guitar_nylon', v[q], t+k*.5, .7, .42 if k % 4 == 0 else .27, -.3, rel=.35)
        s.note('pizzicato_strings', v[0]-12+12*(v[0] < 48), t, 1, .32, .25); s.note('pizzicato_strings', v[1], t+2, 1, .26, .25)
        if i >= 16:
            for q in (2, 3): s.note('synth_strings_1', v[q]+12, t, 4, .10, .2, att=.4, rel=.5)
            s.note('taiko_drum', 48, t, 1, .12, 0); s.note('tinkle_bell', 86, t+3, .5, .035, .5)
    A = 'D5:1.5 E5:.5 F5:1 A5:1 | G5:1.5 F5:.5 E5:2 | F5:1 E5:.5 D5:.5 A4:2 | C5:1.5 D5:.5 E5:2 | D5:1.5 E5:.5 F5:1 A5:1 | C6:1 B5:.5 A5:.5 G5:2 | B5:1 A5:.5 G5:.5 F5:.5 E5:.5 D5:1 | D5:4 '
    B = 'A5:1.5 G5:.5 F5:1 C5:1 | E5:1.5 F5:.5 G5:2 | Bb5:1 A5:.5 G5:.5 D5:2 | F5:1 E5:1 D5:2 | F5:1.5 G5:.5 F5:1 D5:1 | E5:1 G5:1 C6:1 B5:1 | A5:3 G5:.5 F5:.5 | D5:4 '
    s.line('pan_flute', A, 0, .34, .15, rel=.15, att=.03, wet=.45); s.line('dulcimer', B, 32, .30, .2, rel=.5); s.line('recorder', A, 64, .28, .15, rel=.12, att=.03, wet=.45); s.line('pan_flute', B, 96, .33, -.1, rel=.15, att=.03, wet=.45); s.line('dulcimer', A, 64, .13, -.4, tr=12, rel=.5); s.out('music_kingdom')
def battle():
    prog = 'Dm Dm Bb C Dm Dm Gm A'.split()*2; s = Song(138, len(prog)*4)
    for i, c in enumerate(prog):
        v = voicing(c, 38); t = i*4
        for k in range(8): s.note('cello', v[0]+(12 if k in (3, 6) else 0), t+k*.5, .3, .5 if k % 2 == 0 else .36, -.2, rel=.08)
        for k, vv in ((0, .8), (1.5, .5), (2, .65), (3, .55), (3.5, .5)): s.note('taiko_drum', 45 if k in (0, 2) else 50, t+k, .8, vv, .1)
        if i % 4 == 3: [s.note('timpani', 45, t+2+k*.25, .3, .2+.05*k, 0) for k in range(8)]
        for q in (2, 3, 4): s.note('tremolo_strings', v[q]+12, t, 4, .13, .3, rel=.2)
    M = 'D4:1.5 E4:.5 F4:1 A4:1 | G4:1 F4:1 E4:1 D4:1 | F4:1.5 G4:.5 Bb4:2 | G4:1 A4:1 C5:2 | D5:1.5 C5:.5 A4:1 F4:1 | A4:1 G4:.5 F4:.5 D4:2 | Bb4:1 A4:1 G4:2 | A4:2 C#5:2 '
    s.line('french_horn', M, 0, .5, -.1, rel=.15); s.line('french_horn', M, 32, .45, -.1, rel=.15); s.line('trumpet', M, 32, .2, .2, tr=12, rel=.1); s.out('music_battle')
def story():      # "Once, on Paper": harp and music box, unhurried
    prog = 'F C Dm Bb F Am Bb C | Dm Am Bb F Gm Dm Bb C'.replace('|', '').split(); s = Song(76, len(prog)*4)
    for i, c in enumerate(prog):
        v = voicing(c, 41); t = i*4
        for k, q in enumerate((0, 2, 3, 4, 5, 4, 3, 2)): s.note('orchestral_harp', v[q]+12, t+k*.5, 1.6, .30 if k else .42, -.25, rel=.9)
        s.note('cello', v[0], t, 3.9, .22, .2, rel=.5, att=.12)
        for q in (2, 3, 4): s.note('synth_strings_1', v[q]+12, t, 4, .09, .15, rel=.7, att=.5)
    s.line('tinkle_bell', 'A5:1.5 C6:.5 F6:2 | E6:1.5 D6:.5 C6:2 | D6:1 F6:1 A5:2 | Bb5:3 r:1 | A5:1.5 C6:.5 F6:2 | E6:1 G6:1 C6:2 | D6:1.5 C6:.5 Bb5:2 | C6:3 r:1', 0, .05, .3, wet=.6)
    s.line('recorder', 'F5:1.5 E5:.5 D5:2 | C5:1.5 D5:.5 E5:2 | F5:1 G5:1 D5:2 | C5:3 r:1 | D5:1.5 Eb5:.5 D5:1 Bb4:1 | A4:2 D5:2 | D5:1 F5:1 Bb5:1 A5:1 | G5:3 r:1', 32, .24, -.05, rel=.2, att=.05, wet=.55); s.out('music_story')
def ink():        # "Spilled": low strings and a limping bell for Mother Inkblot
    prog = 'Dm Dm Gm A Dm Bb Gm A'.split()*2; s = Song(112, len(prog)*4)
    for i, c in enumerate(prog):
        v = voicing(c, 38); t = i*4
        for k, d in ((0, 0), (1, 0), (2, 0), (2.5, 1), (3, 0)): s.note('pizzicato_strings', v[0]+d*6, t+k, .5, .5 if k == 0 else .34, -.2, rel=.2)
        for q in (2, 3, 4): s.note('tremolo_strings', v[q]+12, t, 4, .12, .3, rel=.3, att=.2)
        s.note('taiko_drum', 43, t, 1, .5, .1); s.note('taiko_drum', 48, t+2.5, 1, .35, .1); s.note('tubular_bells', v[2]+12, t+3.5, 1, .07, .4)
    M = 'D4:1 F4:.5 E4:.5 Eb4:1 D4:1 | A4:2 Ab4:1 G4:1 | Bb4:1 A4:.5 G4:.5 F#4:1 G4:1 | C#4:3 r:1 | D4:1 F4:.5 A4:.5 D5:2 | Bb4:1 A4:1 F4:2 | G4:1 Bb4:.5 A4:.5 G4:1 E4:1 | A3:3 r:1 '
    s.line('cello', M, 0, .5, -.1, rel=.2); s.line('cello', M, 32, .4, -.1, rel=.2); s.line('violin', M, 32, .22, .25, tr=12, rel=.2, wet=.5); s.out('music_ink')
def stings():
    s = Song(120, 13); s.line('trumpet', 'D5:.5 D5:.25 D5:.25 G5:1 F#5:.5 G5:.5 A5:3', 0, .32); s.line('french_horn', 'B3:1 B3:1 D4:1 F#4:3', 0, .5); s.line('french_horn', 'G3:1 G3:1 B3:1 D4:3', 0, .4)
    [s.note('timpani', m, t, 1, .5) for m, t in ((43, 0), (43, 1), (50, 3), (50, 3.5))]; [s.note('orchestral_harp', m, 3+i*.09, 2, .3) for i, m in enumerate((62, 66, 69, 74, 78, 81, 86))]; s.note('tubular_bells', 74, 3, 3, .25); s.out('sting_victory', 4)
    s = Song(84, 9); s.line('french_horn', 'A3:1 G3:1 F3:1 D3:3', 0, .5, rel=.5); s.line('cello', 'D3:2 Bb2:1 D2:3', 0, .5, rel=.6); s.note('timpani', 38, 3, 2, .4); s.out('sting_defeat', 4)
    s = Song(120, 5); [s.note('orchestral_harp', m, i*.16, 1.5, .4, rel=.7) for i, m in enumerate((67, 71, 74, 79, 83))]; s.note('tinkle_bell', 91, .85, 1, .18); s.line('trumpet', 'G4:.25 B4:.25 D5:1.5', 0, .22); s.out('sfx_upgrade', 3)
    s = Song(120, 6); s.line('trumpet', 'D5:.25 F#5:.25 A5:.25 D6:1.7', 0, .25); [s.note('orchestral_harp', m, .75+i*.1, 1.5, .34) for i, m in enumerate((74, 78, 81, 86))]; s.note('tubular_bells', 86, .75, 2, .2); s.out('sfx_achievement', 3)
    s = Song(120, 3); s.line('french_horn', 'D4:.25 r:.05 D4:.2 A4:1', 0, .5); s.out('sfx_recruit', 3)
def bp(x, lo, hi):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1/SR); return np.fft.irfft(X*np.exp(-(np.log(np.maximum(f, 1)/np.sqrt(lo*hi))/np.log(hi/lo)*1.9)**2), len(x))
def tt(d): return np.arange(int(d*SR))/SR
def modal(d, fs, dec, amp): t = tt(d); return sum(a*np.sin(2*np.pi*f*t+i)*np.exp(-t*k) for i, (f, k, a) in enumerate(zip(fs, dec, amp)))
def nz(d, lo, hi, dec): t = tt(d); return bp(rng.normal(size=len(t)), lo, hi)*np.exp(-t*dec)
def fade(x): x = np.array(x); n = min(len(x)//4, 900); x[-n:] *= np.linspace(1, 0, n); x[:40] *= np.linspace(0, 1, 40); return x
def cat(d, *parts):
    y = np.zeros(int(d*SR))
    for t, x in parts: i = int(t*SR); m = min(len(x), len(y)-i); y[i:i+m] += x[:m]
    return y
def effects():
    nrm = lambda x: x/np.abs(x).max(); fx = lambda n, x, g=.8: save('sfx_'+n, fade(x), 3, g)
    wood = lambda f=420, d=.25: nrm(modal(d, [f, f*2.3, f*3.7], [28, 40, 60], [1, .5, .3]))+.5*nrm(nz(d, 300, 2500, 70))
    metal = lambda f=1900, d=.9, k=6: nrm(modal(d, [f, f*1.47, f*2.09, f*2.56, f*3.4], [k, k*1.3, k*1.8, k*2.4, k*3], [1, .7, .6, .4, .3]))+.4*nrm(nz(d, 2000, 9000, 60))
    fx('tap', wood(620, .12), .5); fx('open', cat(.4, (0, nrm(nz(.3, 700, 5000, 12))*.5), (.07, wood(360, .2)*.6)), .5); fx('close', cat(.3, (0, wood(300, .2)*.7), (.02, nrm(nz(.2, 500, 3000, 22))*.4)), .45)
    ping = lambda f, d=.5: nrm(modal(d, [f, f*2.76, f*1.5, f*4.1], [9, 14, 11, 20], [1, .45, .3, .2]))
    fx('coin', cat(.7, (0, ping(2300)*.8), (.06, ping(2900)), (.14, ping(2600)*.6)), .55); fx('wood', cat(.45, (0, wood(330)), (.11, wood(410)*.7), (.2, wood(290)*.6)), .6)
    fx('stone', cat(.45, (0, nrm(nz(.3, 200, 1400, 26))), (.12, nrm(nz(.25, 300, 1800, 32))*.7), (.0, wood(190)*.4)), .6); fx('food', cat(.5, (0, nrm(nz(.12, 2500, 9000, 30))*.7), (.1, nrm(nz(.12, 2500, 9000, 30))*.6), (.2, nrm(nz(.2, 1500, 7000, 20))*.8)), .5)
    fx('build', cat(1.2, *[(t, wood(f)) for t, f in ((0, 380), (.22, 430), (.44, 360), (.72, 440), (.92, 390))]), .7); fx('chop', cat(.35, (0, wood(260)), (0, nrm(nz(.2, 400, 3000, 35))*.8)), .6)
    fx('anvil', cat(1.0, (0, metal(2100, .95, 7))), .4); fx('pick', cat(.4, (0, metal(2700, .35, 16)*.6), (0, nrm(nz(.3, 300, 2200, 28)))), .45); fx('error', cat(.4, (0, wood(210)*.9), (.13, wood(170))), .6)
    for i, f in enumerate((1500, 1850, 1250)): fx(f'sword{i+1}', cat(.7, (0, metal(f, .7, 8)), (0, nrm(nz(.25, 1500, 8000, 24))*.7)), .6)
    fx('march', cat(.9, *[(k*.21, nrm(nz(.18, 90, 420, 34))) for k in range(4)]), .7); fx('crash', cat(1.4, (0, nrm(nz(1.3, 60, 700, 5))), (.05, nrm(nz(1, 300, 2500, 9))*.6), (.2, wood(200)), (.42, wood(260)*.7)), .8)
def ambience():
    def loop(d, f): n = int(d*SR); y = np.zeros((n, 2)); f(y, n); return y
    def add(y, x, t, pan): i = (np.arange(len(x))+int(t*SR)) % len(y); y[i, 0] += x*(1-max(0, pan)); y[i, 1] += x*(1+min(0, pan))
    def water(n, lo, hi):   # shaped in the frequency domain, so it loops without a click
        x = bp(rng.normal(size=n), lo, hi); e = bp(rng.normal(size=n), .15, 1.5); return x/x.std()*(1+.35*e/e.std())
    def bird(k):
        L = []
        if k == 0:
            for j in range(rng.integers(3, 7)): t = tt(.09); f = 3300+rng.uniform(-300, 700)+900*np.sin(np.pi*t/.09)*rng.choice([-1, 1]); L += [np.sin(2*np.pi*np.cumsum(f)/SR)*np.sin(np.pi*t/.09)**2, np.zeros(int(.05*SR))]
        elif k == 1: t = tt(.7); f = 2500+350*np.sin(2*np.pi*17*t)+300*t; L = [np.sin(2*np.pi*np.cumsum(f)/SR)*np.sin(np.pi*t/.7)**1.5]
        else:
            for f0 in (2900, 2300): t = tt(.24); L += [np.sin(2*np.pi*np.cumsum(f0-250*t/.24)/SR)*np.sin(np.pi*t/.24)**1.2, np.zeros(int(.07*SR))]
        return np.concatenate(L)
    def day(y, n):
        for c in (0, 1): y[:, c] += water(n, 350, 2600)*.030+water(n, 90, 420)*.022
        for _ in range(34): add(y, bird(rng.integers(3))*rng.uniform(.04, .17), rng.uniform(0, 42), rng.uniform(-.8, .8))
    def night(y, n):
        for c in (0, 1): y[:, c] += water(n, 300, 1900)*.026+water(n, 70, 300)*.03
        for p, f, r in ((-.6, 4300, 1.05), (.5, 3900, .8), (.1, 4700, 1.6)):
            for k in range(int(42/r)): t = tt(.32); add(y, np.sin(2*np.pi*f*t)*(np.sin(2*np.pi*14*t) > 0)*np.sin(np.pi*t/.32)*.035, k*r, p)
        for t0 in (7, 26): [add(y, np.sin(2*np.pi*(410-30*tt(d))*tt(d))*np.sin(np.pi*tt(d)/d)*.13, t0+o, .5) for o, d in ((0, .28), (.45, .6))]
    save('amb_day', loop(42, day), 2, .6); save('amb_night', loop(42, night), 2, .5)
for f in (sys.argv[3].split(',') if len(sys.argv) > 3 else 'menu village battle story ink stings effects ambience'.split()): globals()[f]()
