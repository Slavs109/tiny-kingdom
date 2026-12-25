"""A small band made of arithmetic: plucked strings, flute, fiddle, bells, bass and drums, played into looping tunes; and the noises of the kingdom.
No samples, no network. usage: band.py [name ...]"""
import subprocess,sys
from pathlib import Path
import numpy as np
SR=32000; OUT=Path(__file__).resolve().parents[1]/'godot'/'audio'; R=np.random.default_rng(77)
def save(name,x,peak=.8,q=3):
    x=np.asarray(x); x=x if x.ndim==2 else np.stack([x,x],1); x=x*peak/max(1e-9,np.abs(x).max())
    subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','2','-i','-','-c:a','libvorbis','-q:a',str(q),str(OUT/(name+'.ogg'))],input=x.astype('<f4').tobytes(),check=True)
def hz(p): return 440*2**((p-69)/12)
def T(s): return np.arange(int(SR*s))/SR
def lp(x,f):
    X=np.fft.rfft(x); w=np.fft.rfftfreq(len(x),1/SR); return np.fft.irfft(X/(1+(w/f)**4)**.5,len(x))
def hp(x,f):
    X=np.fft.rfft(x); w=np.fft.rfftfreq(len(x),1/SR); return np.fft.irfft(X*(w/f)**2/(1+(w/f)**4)**.5,len(x))
def bp(x,a,b): return hp(lp(x,b),a)
def noise(n): return R.normal(size=n)
# ---- instruments: (pitch, seconds) -> wave
def lute(p,d):
    f=hz(p); n=int(SR*min(3.2,d+1.4)); t=np.arange(n)/SR; o=np.zeros(n)
    for k in range(1,13):
        if f*k*1.0>SR*.45: break
        o+=np.sin(2*np.pi*f*k*(1+.00012*k*k)*t+R.random()*6)*np.exp(-t*(1.3+.75*k*(f/220)**.45))*abs(np.sin(np.pi*k*.21))/k**.95
    return (o+lp(noise(n),2600)*np.exp(-t*160)*.35)*np.minimum(1,t*500)
def harp(p,d):
    f=hz(p); n=int(SR*3); t=np.arange(n)/SR; return sum(np.sin(2*np.pi*f*k*t)*np.exp(-t*(1.0+.9*k))/k**1.5 for k in range(1,7))*np.minimum(1,t*260)
def bell(p,d):
    f=hz(p); n=int(SR*2.6); t=np.arange(n)/SR; return sum(a*np.sin(2*np.pi*f*r*t)*np.exp(-t*q) for r,a,q in ((1,1,2),(2.76,.5,4),(5.4,.25,7),(8.9,.12,11)))*np.minimum(1,t*900)
def flute(p,d):
    n=int(SR*(d+.12)); t=np.arange(n)/SR; f=hz(p); vib=.0045*np.minimum(1,np.maximum(0,t-.18)*4)*np.sin(2*np.pi*5.1*t); ph=2*np.pi*np.cumsum(f*(1+vib))/SR
    e=np.minimum(1,t*16)*np.clip((d+.12-t)*12,0,1); return (np.sin(ph)+.28*np.sin(2*ph)+.10*np.sin(3*ph)+bp(noise(n),f*.8,f*3.2)*.10)*e*(1+.06*np.sin(2*np.pi*5.1*t))
def fiddle(p,d):
    n=int(SR*(d+.2)); t=np.arange(n)/SR; f=hz(p); o=np.zeros(n); vib=.004*np.minimum(1,np.maximum(0,t-.12)*5)*np.sin(2*np.pi*5.7*t)
    for det in (-.0022,.0019): ph=2*np.pi*np.cumsum(f*(1+det+vib))/SR; o+=sum(np.sin(k*ph)/k*(1.25 if k in(2,3,5) else .8) for k in range(1,int(min(16,SR*.4/f))))
    return o*np.minimum(1,t*13)*np.clip((d+.2-t)*8,0,1)*.42
def pad(p,d):
    n=int(SR*(d+1.0)); t=np.arange(n)/SR; f=hz(p); o=np.zeros(n)
    for det in (-.004,-.0012,.0016,.0045): ph=2*np.pi*f*(1+det)*t+R.random()*6; o+=sum(np.sin(k*ph)/k**1.7 for k in range(1,7))
    return o*.3*np.minimum(1,t/.7)*np.clip((d+1-t)/.9,0,1)
def reed(p,d):
    n=int(SR*(d+.08)); t=np.arange(n)/SR; f=hz(p); o=np.zeros(n)
    for det in (0,.006): ph=2*np.pi*f*(1+det)*t; o+=sum(np.sin(k*ph)/k**1.1 for k in range(1,int(min(14,SR*.4/f)),1 if det else 2))
    return o*.42*np.minimum(1,t*40)*np.clip((d+.08-t)*22,0,1)
def bass(p,d):
    n=int(SR*(d+.3)); t=np.arange(n)/SR; f=hz(p); return (np.sin(2*np.pi*f*t)+.35*np.sin(4*np.pi*f*t)+.12*np.sin(6*np.pi*f*t))*np.exp(-t*1.7)*np.minimum(1,t*120)*np.clip((d+.3-t)*8,0,1)
def drum(p,d):
    t=T(.5); return np.sin(2*np.pi*(p*t-p*.32*t*t*2))*np.exp(-t*10)+lp(noise(len(t)),1800)*np.exp(-t*42)*.35
def tap_(p,d): t=T(.14); return bp(noise(len(t)),900,5200)*np.exp(-t*55)
def shake(p,d): t=T(.12); return hp(noise(len(t)),5200)*np.exp(-((t-.02)/.022)**2)
def jingle(p,d): t=T(.4); return sum(np.sin(2*np.pi*f*t+f)*np.exp(-t*13) for f in (4100,5230,6480,7350))*.3
MODES={'major':[0,2,4,5,7,9,11],'minor':[0,2,3,5,7,8,10],'dorian':[0,2,3,5,7,9,10],'mixo':[0,2,4,5,7,9,10],'lydian':[0,2,4,6,7,9,11],'phryg':[0,1,3,5,7,8,10]}
class Song:
    def __init__(s,bpm,beats,key,mode): s.b=60/bpm; s.n=int(SR*s.b*beats); s.w=np.zeros((s.n,2)); s.wet=np.zeros((s.n,2)); s.key=key; s.m=MODES[mode]; s.beats=beats
    def deg(s,d,o=0): d=int(d); return s.key+12*(o+(d-1)//7)+s.m[(d-1)%7]
    def put(s,ins,when,p,d,g,pan=0.,wet=.3):
        x=ins(p,d*s.b)*g; i=(int((when%s.beats)*s.b*SR)+np.arange(len(x)))%s.n; l,r=np.cos((pan+1)*np.pi/4),np.sin((pan+1)*np.pi/4)
        np.add.at(s.w,(i,0),x*l); np.add.at(s.w,(i,1),x*r); np.add.at(s.wet,(i,0),x*wet*l); np.add.at(s.wet,(i,1),x*wet*r)
    def tune(s,ins,start,text,o=0,g=.3,pan=0.,wet=.35,loose=.012):
        """'5 6. 1+2 -1' : degree, + or - for octaves, then _ per extra half length unit; '.' is a rest. Each word is one half beat."""
        t=start; words=text.split(); i=0
        while i<len(words):
            w=words[i]; n=1
            while i+n<len(words) and words[i+n]=='-': n+=1
            if w!='.':
                up=w.count('+')-w.count(','); s.put(ins,t+R.normal()*loose,s.deg(w.strip('+,'),o+up),n*.5*.94,g*(1+R.normal()*.07),pan,wet)
            t+=n*.5; i+=n
        return t
    def done(s,room=1.6,amount=.5):
        n=int(SR*room); t=np.arange(n)/SR; out=s.w.copy()
        for c in (0,1):
            ir=lp(noise(n),5200)*np.exp(-t*5.2/room)*np.minimum(1,t*90); ir/=np.sqrt((ir**2).sum()); k=np.zeros(s.n); k[:min(n,s.n)]=ir[:s.n]
            out[:,c]+=np.fft.irfft(np.fft.rfft(s.wet[:,c])*np.fft.rfft(k),s.n)*amount
        return np.tanh(out*1.1)
def chords(s,prog,every,fn):
    for i,c in enumerate(prog): fn(i*every,c)
def song_spring():
    s=Song(104,96,62,'major'); A='5 - 6 5 3 - | 1+ - 7 6 5 - | 6 - 5 3 2 - | 3 - - - . .'; B='1+ - 1+ 2+ 3+ - | 2+ - 1+ 7 6 - | 5 - 6 7 1+ - | 5 - - - . .'
    C='3 - 5 - 6 - | 5 - 3 - 2 - | 1 - 2 - 3 - | 2 - - - . .'; D='3 - 5 - 6 - | 1+ - 7 - 6 - | 5 - 3 - 2 - | 1 - - - . .'; J=lambda x:x.replace('|','')
    P=[1,1,4,5]*2+[1,4,5,1]+[1,6,4,5]+[4,1,2,5]+[4,1,5,1]
    def bar(t,c):
        s.put(bass,t,s.deg(c,-2),2.6,.55,0,.1); 
        for k,(o,d) in enumerate(((0,1),(1,3),(1,5),(0,5),(1,3),(1,5))): s.put(lute,t+k*.5,s.deg(c+d-1,o-1),1,.20,-.35,.3)
        for k in (0,1,2): s.put(shake,t+k,0,0,.10 if k else .16,.5,.1)
    chords(s,(P+P[:8])[:32],3,bar); t=0
    for part,ins,o,g in ((A,flute,1,.26),(B,flute,1,.26),(C,harp,1,.34),(D,harp,1,.34),(A,fiddle,0,.17),(B,fiddle,0,.17),(C,flute,1,.24),(D,flute,1,.26)): s.tune(ins,t,J(part),o,g,.2 if ins is not fiddle else -.1); t+=12
    for t in range(48,96,12): s.tune(pad,t,'1 - - - - - 4 - - - - - 5 - - - - - 1 - - - - -',0,.10,-.3,.6)
    return s.done(1.5,.45)
def song_summer():
    s=Song(118,128,67,'mixo'); A='1 - 3 5 5 - 6 5 | 4 - 3 4 5 - - - | 1 - 3 5 6 - 5 3 | 2 - 1 2 3 - - -'; B='1+ - 7 6 5 - 6 7 | 6 - 5 4 5 - - - | 4 - 5 6 5 - 3 1 | 2 - 7, - 1 - - -'
    C='5 . 5 6 5 . 3 . | 4 . 4 5 4 . 2 . | 3 . 3 4 3 . 1 . | 2 - 3 2 1 - - -'; J=lambda x:x.replace('|','')
    def bar(t,c):
        for k in (0,2): s.put(bass,t+k,s.deg(c if k==0 else c+4,-3),1.2,.6,0,.08); s.put(drum,t+k,92,0,.34,.0,.15)
        for k in (1,3): s.put(tap_,t+k,0,0,.24,.3,.2)
        for k in range(8): s.put(shake,t+k*.5,0,0,.09 if k%2 else .05,-.5,.1)
        for k,d in enumerate((1,5,3,5,1,5,3,5)): s.put(lute,t+k*.5,s.deg(c+d-1,-1),.6,.20,-.4,.25)
    P=([1,4,1,5]+[1,4,4,1]+[1,4,1,5]+[4,4,1,1])*2; chords(s,P,4,bar); t=0
    for part,ins,o,g in ((A,reed,0,.15),(B,reed,0,.15),(A,flute,1,.22),(B,flute,1,.22),(C,fiddle,0,.15),(C,flute,1,.2),(A,fiddle,0,.16),(B,flute,1,.24)): s.tune(ins,t,J(part),o,g,.15); t+=16
    return s.done(1.1,.35)
def song_autumn():
    s=Song(84,96,57,'dorian'); A='1 - - 3 5 - | 4 - 3 - 2 - | 3 - - 5 7 - | 6 - 5 - - -'; B='1+ - - 7 6 - | 5 - 3 - 4 - | 3 - 2 - 7, - | 1 - - - - -'; J=lambda x:x.replace('|','')
    def bar(t,c):
        s.put(bass,t,s.deg(c,-1),2.8,.5,0,.1)
        for k,(d,o) in enumerate(((1,0),(5,0),(3,1),(5,1),(3,1),(5,0))): s.put(harp,t+k*.5,s.deg(c+d-1,o),1,.20,.35-.1*k,.45)
        s.put(pad,t,s.deg(c,0),3,.10,-.4,.6); s.put(pad,t,s.deg(c+4,0),3,.08,.4,.6)
    chords(s,([1,4,3,5]+[6,3,7,1]+[4,1,7,1]+[1,7,4,1])*2,3,bar); t=0
    for part,ins,o,g in ((A,fiddle,1,.15),(B,fiddle,1,.15),(A,flute,1,.18),(B,flute,1,.2),(B,lute,1,.34),(A,lute,1,.34),(A,fiddle,1,.15),(B,flute,2,.13)): s.tune(ins,t,J(part),o,g,-.15,.5); t+=12
    return s.done(2.2,.6)
def song_night():
    s=Song(62,64,60,'lydian'); 
    def bar(t,c):
        for d,p in ((1,-.5),(5,.1),(3,.5)): s.put(pad,t,s.deg(c+d-1,0 if d!=3 else 1),4,.13,p,.7)
        for k,d in enumerate((1,5,9,10)): s.put(harp,t+k,s.deg(c+d-1,-1),2,.20,-.3+.2*k,.6)
    chords(s,[1,5,6,4,1,3,4,2,6,4,1,5,2,4,5,1],4,bar)
    s.tune(bell,0,'. . . . 5 - - - 3 - - - . . . . 6 - - - 5 - 3 - - - . . 2 - - -',1,.13,.3,.8); s.tune(bell,32,'3 - - - . . 5 - - - 7 - 6 - - - . . 5 - 3 - 2 - - - . . 1 - - -',1,.13,-.3,.8)
    s.tune(flute,16,'5 - - 6 3 - - - 2 - - 3 5 - - - 1+ - - 7 5 - - - 6 - 5 - 3 - - -',1,.11,0,.7); s.tune(flute,48,'3 - - 5 6 - - - 5 - - 3 2 - - - 2 - 3 - 5 - - - 1 - - - - - - -',1,.11,0,.7)
    return s.done(3.2,.8)
def song_feast():
    s=Song(148,128,62,'mixo'); A='1 3 5 3 6 5 3 1 | 2 4 6 4 5 4 3 2 | 1 3 5 3 6 5 3 5 | 1+ 7 6 5 4 - 2 -'; B='1+ - 1+ 7 6 5 6 7 | 6 - 6 5 4 3 4 5 | 5 6 5 3 4 5 4 2 | 3 1 2 7, 1 - 1 -'
    C='5 5 6 5 3 5 3 1 | 4 4 5 4 2 4 2 7, | 1 2 3 4 5 6 7 1+ | 7 5 6 4 5 - 5 -'; J=lambda x:x.replace('|','')
    def bar(t,c):
        for k in (0,2): s.put(bass,t+k,s.deg(c if k==0 else c+4,-2),.8,.62,0,.05); s.put(drum,t+k,84,0,.5,0,.12)
        for k in (1,3): s.put(tap_,t+k,0,0,.4,.3,.2); s.put(reed,t+k,s.deg(c,-1),.35,.09,-.35,.15); s.put(reed,t+k,s.deg(c+2,-1),.35,.08,-.35,.15); s.put(reed,t+k,s.deg(c+4,-1),.35,.08,-.35,.15)
        for k in range(8): s.put(jingle,t+k*.5,0,0,.10 if k%2 else .05,.55,.15)
    chords(s,([1,5,1,5]+[1,4,1,1]+[1,5,1,5]+[1,4,1,1])*2,4,bar); t=0
    for part,ins,o,g in ((A,fiddle,1,.17),(B,fiddle,1,.17),(A,flute,1,.25),(B,flute,1,.25),(C,fiddle,1,.17),(C,reed,1,.13),(A,fiddle,1,.18),(B,fiddle,1,.18)):
        s.tune(ins,t,J(part),o,g,.12,.25,.006); 
        if t>=96: s.tune(flute,t,J(part),o+1,.12,-.2,.3,.006)
        t+=16
    return s.done(.9,.3)
def song_storm():
    s=Song(76,64,50,'phryg'); 
    def bar(t,c):
        for d in (1,5): s.put(fiddle,t,s.deg(c+d-1,0),4,.12,-.4+.2*d/5,.6)
        s.put(pad,t,s.deg(c,-1),4,.24,0,.5)
        for k in (0,1.5,2,3.5): s.put(drum,t+k,58,0,.5 if k in(0,2) else .26,0,.35)
    chords(s,[1,2,1,7,1,2,4,1,6,7,1,2,4,2,7,1],4,bar)
    s.tune(flute,8,'5 - - - 4 - 3 - 2 - - - . . . . 5 - - - 6 - 5 - 3 - - - . . . .',2,.10,.3,.8); s.tune(fiddle,32,'1 - - 2 3 - 2 - 5 - - - 4 - 3 - 2 - - - 3 - 2 - 1 - - - - - . .',1,.13,-.2,.6)
    return s.done(3,.8)
def song_cozy():
    s=Song(92,96,65,'major'); A='3 - 5 3 6 - | 5 - 3 - - - | 2 - 4 2 5 - | 3 - - - - -'; B='1+ - 7 6 5 - | 6 - 4 - - - | 5 - 4 2 3 - | 1 - - - - -'; J=lambda x:x.replace('|','')
    def bar(t,c):
        s.put(bass,t,s.deg(c,-2),2.6,.45,0,.1)
        for k,ds in ((1,(1,3,5)),(2,(1,3,5))):
            for d in ds: s.put(lute,t+k+R.random()*.02,s.deg(c+d-1,-1),1,.15,-.3,.3)
    chords(s,([1,1,5,1]+[6,4,5,1]+[1,6,2,5]+[4,1,5,1])*2,3,bar); t=0
    for part,ins,o,g in ((A,lute,0,.42),(B,lute,0,.42),(A,flute,0,.22),(B,flute,0,.22),(A,harp,1,.32),(B,harp,1,.32),(A,lute,0,.42),(B,flute,0,.22)): s.tune(ins,t,J(part),o,g,.2,.35); t+=12
    return s.done(1.0,.35)
def song_deep():
    s=Song(70,64,45,'phryg')
    def bar(t,c):
        s.put(pad,t,s.deg(c,0),4,.26,0,.7); s.put(pad,t,s.deg(c+4,0),4,.12,.4,.7); s.put(drum,t,52,0,.42,0,.5); s.put(drum,t+2.5,52,0,.2,0,.5)
        for k,d in enumerate((1,3,5,8)): s.put(harp,t+k+.5,s.deg(c+d-1,1),1,.11,-.5+.3*k,.9)
    chords(s,[1,1,2,1,6,7,1,1,4,3,2,1,6,2,7,1],4,bar)
    for t in (3,11,18.5,27,35,43.5,52,59): s.put(bell,t,s.deg(int(R.choice([1,2,5,6])),2),2,.10,R.uniform(-.7,.7),1.)
    s.tune(fiddle,16,'5 - - - - - 6 - 5 - - - 3 - 2 - 1 - - - - - - - . . . . . . . .',1,.09,.2,.9); s.tune(flute,40,'1 - - 2 3 - - - 2 - - - 7, - - - 1 - - - - - - - . . . . . . . .',2,.08,-.2,.9)
    return s.done(4,.9)
def song_wild():
    s=Song(96,128,55,'dorian'); A='1 - 5 - 4 3 4 5 | 3 - 1 - - - - - | 1 - 5 - 7 6 5 6 | 5 - - - - - - -'; B='1+ - 7 5 6 - 5 4 | 5 - 3 - - - - - | 4 - 3 2 3 - 1 7, | 1 - - - - - - -'; J=lambda x:x.replace('|','')
    def bar(t,c):
        s.put(bass,t,s.deg(c,-1),1.6,.5,0,.1); s.put(bass,t+2.5,s.deg(c+4,-1),1,.36,0,.1)
        for k,g in ((0,.42),(1.5,.24),(2,.32),(3,.24),(3.5,.18)): s.put(drum,t+k,78 if k in(0,2) else 104,0,g,.1,.25)
        for k,d in enumerate((1,5,8,10,8,5,8,5)): s.put(lute,t+k*.5,s.deg(c+d-1,0),.8,.15,-.4,.35)
    chords(s,([1,1,7,5]+[6,3,4,1]+[1,7,4,5]+[6,7,1,1])*2,4,bar); t=0
    for part,ins,o,g in ((A,flute,1,.24),(B,flute,1,.24),(A,fiddle,1,.15),(B,fiddle,1,.15),(B,lute,1,.36),(A,flute,2,.15),(A,fiddle,1,.16),(B,flute,1,.26)): s.tune(ins,t,J(part),o,g,.2,.45); t+=16
    return s.done(2,.55)
# ---- noises
def env(t,a,d): return np.minimum(1,t/a)*np.exp(-np.maximum(0,t-a)*d)
def ring(t,fs,d): return sum(np.sin(2*np.pi*f*t+i)*np.exp(-t*d*(1+.3*i))/(1+.4*i) for i,f in enumerate(fs))
def crowd(n,people,lo=300,hi=2600):
    o=np.zeros((n,2)); t=np.arange(n)/SR
    for i in range(people):
        f=R.uniform(150,420); v=2*np.pi*np.cumsum(f*(1+.10*np.sin(2*np.pi*R.uniform(.5,1.6)*t+R.random()*6)+.012*np.sin(2*np.pi*R.uniform(4,7)*t)))/SR
        x=sum(np.sin(k*v)/k for k in range(1,7)); x=bp(x+.4*noise(n),R.uniform(lo,700),R.uniform(1300,hi)); s=R.uniform(0,.35); e=np.clip((t-s)*6,0,1)*np.exp(-np.maximum(0,t-s-.5)*R.uniform(1.2,2.6)); p=R.uniform(0,1); o[:,0]+=x*e*p; o[:,1]+=x*e*(1-p)
    return o
def fx():
    t=T(.34); n=len(t); yield 'sfx_hit',np.tanh(3*(np.sin(2*np.pi*(150*t-170*t*t))*np.exp(-t*20)+bp(noise(n),500,3800)*np.exp(-t*48)*.9)),.8
    t=T(.62); n=len(t); yield 'sfx_hitbig',np.tanh(3.4*(np.sin(2*np.pi*(96*t-60*t*t))*np.exp(-t*8)+lp(noise(n),2400)*np.exp(-t*26)+.4*bp(noise(n),2200,7000)*np.exp(-t*60)+.5*lp(noise(n),300)*np.exp(-t*7))),.92
    t=T(.26); n=len(t); yield 'sfx_swish',bp(noise(n),900,5200)*np.exp(-((t-.09)/.045)**2)*(1+.6*np.sin(2*np.pi*7*t)),.5
    t=T(.5); n=len(t); yield 'sfx_block',ring(t,(612,1370,2210,3390),13)*.7+np.sin(2*np.pi*(130*t-90*t*t))*np.exp(-t*18)+bp(noise(n),1500,6000)*np.exp(-t*50)*.8,.75
    t=T(1.1); n=len(t); yield 'sfx_parry',ring(t,(1244,2489,3729,5588,7458),4.2)+hp(noise(n),4000)*np.exp(-t*50)*1.3+.4*np.sin(2*np.pi*200*t)*np.exp(-t*24),.7
    t=T(.9); n=len(t); yield 'sfx_fire',lp(noise(n),900)*env(t,.06,4)*2.2+hp(noise(n),2500)*env(t,.02,6)*.4*(R.random(n)>.6),.7
    t=T(.9); n=len(t); yield 'sfx_frost',sum(np.sin(2*np.pi*f*(1+.02*t)*t)*np.exp(-np.maximum(0,t-d)*9)*(t>d) for f,d in ((2093,0),(2637,.05),(3136,.09),(3951,.15),(4699,.2)))+hp(noise(n),6000)*env(t,.03,9)*.8,.55
    t=T(1.6); n=len(t); yield 'sfx_bolt',hp(noise(n),1200)*np.exp(-t*30)*2.6+lp(noise(n),260)*np.exp(-t*2.4)*5+lp(noise(n),1500)*np.exp(-t*8)*1.2,.95
    t=T(1.2); yield 'sfx_heal',sum(np.sin(2*np.pi*f*t)*np.exp(-np.maximum(0,t-d)*4.5)*np.clip((t-d)*60,0,1) for f,d in ((523,0),(659,.09),(784,.18),(1046,.27),(1318,.36))),.5
    t=T(1.5); n=len(t); yield 'sfx_chest',sum(np.sin(2*np.pi*(f+30*np.sin(2*np.pi*11*t))*t)*np.exp(-((t-.16)/.11)**2) for f in (210,317))*.7+np.sin(2*np.pi*80*t)*np.exp(-np.maximum(0,t-.36)*20)*(t>.36)*1.4+sum(np.sin(2*np.pi*f*t)*np.exp(-np.maximum(0,t-d)*5)*(t>d) for f,d in ((1046,.42),(1318,.5),(1568,.58),(2093,.68),(2637,.78)))*.5,.65
    t=T(4.2); yield 'sfx_bell',ring(t,(220,440,524,660,880,1175,1760),.75)*np.minimum(1,t*400),.6
    t=T(2.0); yield 'sfx_chime',sum(bell(p,1)[:len(t)]*(1 if i==0 else .8) if False else np.pad(bell(p,1),(int(SR*.13*i),0))[:len(t)] for i,p in enumerate((79,83,86,91))),.45
    x=crowd(int(SR*2.4),26); t=np.arange(len(x))/SR; cl=np.zeros(len(x))
    for _ in range(150): i=int(R.uniform(.05,1.9)*SR); k=T(.03); cl[i:i+len(k)]+=(bp(noise(len(k)),900,3600)*np.exp(-k*130)*R.uniform(.4,1))[:len(cl)-i]
    x[:,0]+=cl*6; x[:,1]+=np.roll(cl,320)*6; yield 'sfx_cheer',x*np.clip((2.4-t)*2,0,1)[:,None],.7
    t=T(.8); n=len(t); yield 'sfx_splash',bp(noise(n),400,3000)*env(t,.02,8)+sum(np.sin(2*np.pi*(f+900*(t-d))*t)*np.exp(-np.maximum(0,t-d)*26)*(t>d) for f,d in ((420,.12),(560,.22),(390,.33),(640,.45)))*.4,.6
    t=T(.36); n=len(t); yield 'sfx_shovel',bp(noise(n),700,4600)*np.exp(-((t-.1)/.07)**2)+lp(noise(n),500)*np.exp(-np.maximum(0,t-.2)*30)*(t>.2)*1.5,.6
    t=T(.5); yield 'sfx_horn',sum(np.sin(2*np.pi*196*k*t+.3*np.sin(2*np.pi*5*t))/k for k in range(1,8))*np.minimum(1,t*30)*np.clip((.5-t)*8,0,1),.5
    t=T(2.2); f=np.where(t<.7,196,np.where(t<.95,196,294)); ph=2*np.pi*np.cumsum(f)/SR; yield 'sfx_warhorn',sum(np.sin(ph*k)/k**.9 for k in range(1,10))*np.minimum(1,t*12)*np.clip((2.2-t)*2.4,0,1)*np.where((t>.7)&(t<.8),.12,1),.6
def bed(name,sec,make):
    n=int(SR*sec); m=int(SR*1.5); x=make(n+m); f=np.linspace(0,1,m)[:,None]; x[:m]=x[:m]*f+x[n:n+m]*(1-f); return name,x[:n]
def beds():
    def town(n):
        t=np.arange(n)/SR; o=np.zeros((n,2))
        for i in range(9):
            a=np.interp(t,np.arange(0,n/SR+1,.23),np.clip(R.normal(.1,.55,int(n/SR/.23)+6)[:len(np.arange(0,n/SR+1,.23))],0,1)); f=R.uniform(110,240); x=bp(sum(np.sin(2*np.pi*f*k*t*(1+.02*np.sin(t*R.uniform(.5,2))))/k for k in range(1,6))+.3*noise(n),300,1500)*a; p=R.random(); o[:,0]+=x*p*.5; o[:,1]+=x*(1-p)*.5
        for _ in range(int(n/SR*1.1)):
            i=int(R.uniform(0,n-SR)); f=R.uniform(2300,4600); k=T(R.uniform(.07,.2)); c=np.sin(2*np.pi*(f*k+R.uniform(-2500,2500)*k*k))*np.sin(np.pi*k/k[-1]); p=R.random(); o[i:i+len(k),0]+=c*p*.5; o[i:i+len(k),1]+=c*(1-p)*.5
        for _ in range(int(n/SR/7)): 
            i=int(R.uniform(0,n-3*SR)); k=T(.25)
            for j in range(int(R.integers(3,6))): h=ring(k,(1180,2650,3900),16)*.10; o[i+j*int(SR*.42):i+j*int(SR*.42)+len(k),1]+=h; o[i+j*int(SR*.42):i+j*int(SR*.42)+len(k),0]+=h*.4
        g=lp(noise(n),500)*.25; o+=np.stack([g,np.roll(g,900)],1); return o
    def storm(n):
        t=np.arange(n)/SR; o=[]
        for c in (0,1): a=.55+.45*np.sin(2*np.pi*t/7.3+c)*np.sin(2*np.pi*t/4.1); w=bp(noise(n),180,900)*a+bp(noise(n),620+c*50,980)*np.clip(np.sin(2*np.pi*t/6.1+c*.7),0,1)**2*1.3; o.append(w)
        return np.stack(o,1)
    def hearth(n):
        o=np.stack([lp(noise(n),240)*.7,lp(noise(n),240)*.7],1)
        for _ in range(int(n/SR*9)): i=int(R.uniform(0,n-2000)); k=T(R.uniform(.004,.02)); c=hp(noise(len(k)),1500)*np.exp(-k*300)*R.uniform(.2,1.6); p=R.random(); o[i:i+len(k),0]+=c*p; o[i:i+len(k),1]+=c*(1-p)
        return o
    def cave(n):
        o=np.stack([lp(noise(n),160),lp(noise(n),160)],1)*.5
        for _ in range(int(n/SR*.9)):
            i=int(R.uniform(0,n-int(1.3*SR))); k=T(1.2); f=R.uniform(700,1500); c=sum(np.sin(2*np.pi*(f+500*np.maximum(0,k-d))*k)*np.exp(-np.maximum(0,k-d)*38)*(k>d)*g for d,g in ((0,1),(.19,.35),(.38,.14),(.57,.06))); p=R.random(); o[i:i+len(k),0]+=c*p*.6; o[i:i+len(k),1]+=c*(1-p)*.6
        return o
    yield bed('amb_town',22,town); yield bed('amb_storm',16,storm); yield bed('amb_hearth',14,hearth); yield bed('amb_cave',18,cave)
if __name__=='__main__':
    want=sys.argv[1:]; ok=lambda n:not want or n in want
    for k,f in list(globals().items()):
        if k.startswith('song_') and ok(k[5:]): x=f(); save('music_'+k[5:],x,.78,3); print(k,round(len(x)/SR,1),'s')
    if ok('fx'):
        for n,x,p in fx(): save(n,x,p,3)
    if ok('beds'):
        for n,x in beds(): save(n,x,.85 if n in ('amb_hearth','amb_cave') else .5,2); print(n)
