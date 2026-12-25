"""The pen that treasure.py draws with: shapes with an ink line, soft shade and grain. The townspeople themselves come from citizens.py."""
import math,random,sys,os
import numpy as np
from PIL import Image
try: import cairocffi as cairo
except ImportError: import cairo
HERE=os.path.dirname(os.path.abspath(__file__)); R=os.path.join(HERE,'../../godot/'); A=R+'art/'
S=3; UP=36; BIG=1.14; INK=(58,30,34)
SKINS=[(252,212,176),(226,168,122),(168,112,76),(136,90,64)]
HAIRS=[(222,172,84),(168,78,38),(98,58,36),(48,36,42),(206,204,206)]
CLOTH=[(190,58,52),(46,110,124),(84,130,64),(218,152,54),(112,74,136),(64,88,156),(196,106,72),(150,60,96)]
CREAM=(248,234,206); LEATHER=(134,84,50); DARK=(84,58,54); GOLD=(232,180,70); WHITE=(250,246,236)

def mix(a,b,k): return tuple(a[i]*(1-k)+b[i]*k for i in range(3))
def dark(c,k=.3): return mix(c,(56,20,58),k)
def lite(c,k=.3): return mix(c,(255,246,214),k)

class Pen:
    def __init__(s):
        s.im=cairo.ImageSurface(cairo.FORMAT_ARGB32,256*S,256*S); s.c=cairo.Context(s.im); s.c.scale(S,S); s.c.set_line_join(cairo.LINE_JOIN_ROUND); s.c.set_line_cap(cairo.LINE_CAP_ROUND)
    def ink(s,c,a=1.): s.c.set_source_rgba(c[0]/255,c[1]/255,c[2]/255,a)
    def curve(s,pts,closed=True,t=.5):
        """a smooth line through the points; a point (x,y,1) is a corner"""
        c=s.c; n=len(pts); P=lambda i:pts[i%n] if closed else pts[max(0,min(n-1,i))]
        c.move_to(*pts[0][:2])
        for i in range(n if closed else n-1):
            a,b,d,e=P(i-1),P(i),P(i+1),P(i+2); k=t/3*2
            u=(0,0) if len(b)>2 else ((d[0]-a[0])*k/2,(d[1]-a[1])*k/2); v=(0,0) if len(d)>2 else ((e[0]-b[0])*k/2,(e[1]-b[1])*k/2)
            c.curve_to(b[0]+u[0],b[1]+u[1],d[0]-v[0],d[1]-v[1],d[0],d[1])
        if closed: c.close_path()
    def oval(s,x,y,rx,ry,a=0):
        c=s.c; c.save(); c.translate(x,y); c.rotate(a); c.scale(rx,ry); c.new_sub_path(); c.arc(0,0,1,0,math.tau); c.close_path(); c.restore()
    def body(s,make,col,line=3.1,inside=None,soft=.30,edge=5,ink=None):
        """one solid thing: colour, shade below right, light above left, whatever is painted on it, then the ink line"""
        c=s.c; make(); x0,y0,x1,y1=c.path_extents(); c.save(); c.clip()
        s.ink(col); c.paint()
        g=cairo.LinearGradient(x0,y0,x0+(x1-x0)*.45,y1); d=dark(col,.55); l=lite(col,.55)
        g.add_color_stop_rgba(0,*[v/255 for v in l],soft*.8); g.add_color_stop_rgba(.42,*[v/255 for v in l],0); g.add_color_stop_rgba(.55,*[v/255 for v in d],0); g.add_color_stop_rgba(1,*[v/255 for v in d],soft)
        c.set_source(g); c.paint()
        if inside: inside()
        for dx,dy,q,a in ((-edge,-edge*.8,dark(col,.5),.34),(edge*.55,edge*.6,lite(col,.6),.32)):
            c.new_path(); c.rectangle(x0-30,y0-30,x1-x0+60,y1-y0+60); c.save(); c.translate(dx,dy); make(); c.restore(); c.set_fill_rule(cairo.FILL_RULE_EVEN_ODD); s.ink(q,a); c.fill(); c.set_fill_rule(cairo.FILL_RULE_WINDING)
        c.restore(); c.new_path()
        if line: make(); s.ink(ink or INK); c.set_line_width(line); c.stroke()
    def stroke(s,pts,col,w=2.,a=1.): s.curve(pts,False); s.ink(col,a); s.c.set_line_width(w); s.c.stroke()
    def fill(s,make,col,a=1.): make(); s.ink(col,a); s.c.fill()
    def out(s):
        a=np.ndarray((256*S,256*S,4),np.uint8,bytes(s.im.get_data())).astype(np.float32); a=a.reshape(256,S,256,S,4).mean((1,3))
        al=a[...,3:]; rgb=np.where(al>0,a[...,2::-1]*255/np.maximum(al,1e-3),0); rgb*=GRAIN[...,None]
        # colour runs on under the clear edge, so nothing shines at the rim
        rgb=np.where(al>0,rgb,np.array(INK)); return np.dstack([np.clip(rgb,0,255),al]).round().astype(np.uint8)
rng=np.random.default_rng(4)
def grain():
    g=np.zeros((256,256),np.float32)
    for n,k in ((16,.030),(48,.022),(128,.018)):
        q=Image.fromarray((rng.random((n,n))*255).astype(np.uint8)).resize((256,256),Image.BICUBIC); g+=(np.asarray(q,np.float32)/255-.5)*2*k
    return 1+g
GRAIN=grain()

# ---------------------------------------------------------------- heads
