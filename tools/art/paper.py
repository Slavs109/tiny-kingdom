"""Cut-paper drawing kit: flat card shapes with a crease of shade, an ink line and a white cut edge."""
import math, random
import numpy as np, cv2, cairocffi as cairo
PI = math.pi
INK = '#3b2b33'
def rgb(h): h = h.lstrip('#'); return tuple(int(h[i:i+2], 16)/255 for i in (0, 2, 4))
def shade(h, k): return tuple(min(1, max(0, c*k if k <= 1 else c+(1-c)*(k-1))) for c in rgb(h))

class Cut:
    """A drawing surface in local units. Origin is the joint the piece hangs from."""
    def __init__(s, w, h, ox, oy, scale=1.0, ink=2.0):
        s.W, s.H = int(math.ceil(w*scale)), int(math.ceil(h*scale)); s.ox, s.oy, s.k, s.ink = ox, oy, scale, ink
        s.sf = cairo.ImageSurface(cairo.FORMAT_ARGB32, s.W, s.H); c = s.c = cairo.Context(s.sf); c.scale(scale, scale); c.translate(ox, oy); c.set_line_join(cairo.LINE_JOIN_ROUND); c.set_line_cap(cairo.LINE_CAP_ROUND)
    # ---- paths
    def poly(s, *p, close=True): s.c.new_path(); [s.c.line_to(*q) for q in p]; close and s.c.close_path(); return s
    def round(s, x, y, w, h, r):
        c = s.c; r = min(r, w/2, h/2); c.new_path(); c.arc(x+w-r, y+r, r, -PI/2, 0); c.arc(x+w-r, y+h-r, r, 0, PI/2); c.arc(x+r, y+h-r, r, PI/2, PI); c.arc(x+r, y+r, r, PI, 1.5*PI); c.close_path(); return s
    def oval(s, x, y, a, b=None, rot=0):
        b = b or a; c = s.c; c.new_path(); c.save(); c.translate(x, y); c.rotate(rot); c.scale(a, b); c.arc(0, 0, 1, 0, 2*PI); c.restore(); c.close_path(); return s
    def blob(s, pts, t=.5):
        """Smooth closed curve through points."""
        c = s.c; n = len(pts); c.new_path(); c.move_to(*pts[0])
        for i in range(n):
            a, b, d, e = pts[i-1], pts[i], pts[(i+1) % n], pts[(i+2) % n]
            c.curve_to(b[0]+(d[0]-a[0])*t/3, b[1]+(d[1]-a[1])*t/3, d[0]-(e[0]-b[0])*t/3, d[1]-(e[1]-b[1])*t/3, *d)
        c.close_path(); return s
    def star(s, x, y, r, q=.45, n=5, rot=-PI/2): return s.poly(*[(x+(r if i % 2 == 0 else r*q)*math.cos(rot+PI*i/n), y+(r if i % 2 == 0 else r*q)*math.sin(rot+PI*i/n)) for i in range(2*n)])
    # ---- paint
    def fill(s, col, line=True, crease=.86, dx=-2.5, dy=-3.5, lit=None):
        """Flat card: base colour, a hard-edged shaded lip on the lower right, then the ink line."""
        c = s.c; path = c.copy_path(); c.save(); c.clip(); c.set_source_rgb(*shade(col, crease)); c.paint()
        c.translate(dx, dy); c.new_path(); c.append_path(path); c.set_source_rgb(*rgb(col)); c.fill(); c.restore()
        c.new_path(); c.append_path(path)
        if line: c.set_source_rgb(*rgb(INK)); c.set_line_width(s.ink); c.stroke()
        else: c.new_path()
        return s
    def flat(s, col, a=1): s.c.set_source_rgba(*rgb(col), a); s.c.fill(); return s
    def stroke(s, col=INK, w=None): s.c.set_source_rgb(*rgb(col)); s.c.set_line_width(w or s.ink); s.c.stroke(); return s
    def line(s, x0, y0, x1, y1, col=INK, w=2): s.c.new_path(); s.c.move_to(x0, y0); s.c.line_to(x1, y1); return s.stroke(col, w)
    def bar(s, x0, y0, x1, y1, w, col): s.line(x0, y0, x1, y1, INK, w+s.ink*2); return s.line(x0, y0, x1, y1, col, w)
    # ---- output, straight-alpha BGRA
    def image(s):
        s.sf.flush(); a = np.ndarray((s.H, s.W, 4), np.uint8, bytes(s.sf.get_data()), strides=(s.sf.get_stride(),)+(1,) if 0 else (s.sf.get_stride(), 4, 1)).astype(np.float32).copy()
        al = a[..., 3:]/255; a[..., :3] = np.where(al > 0, a[..., :3]/np.maximum(al, 1e-3), 0); return grain(a.clip(0, 255).astype(np.uint8))

_g = None
def grain(im, k=.055):
    """Paper fibre: fine and faint, so colour stays flat."""
    global _g
    if _g is None:
        r = np.random.default_rng(1); a = r.normal(size=(1024, 1024)).astype(np.float32); f = cv2.GaussianBlur(a, (0, 0), .8); f /= f.std(); b = cv2.GaussianBlur(a[::-1], (0, 0), sigmaX=5, sigmaY=.9); b /= b.std(); c = cv2.GaussianBlur(a.T, (0, 0), sigmaX=.9, sigmaY=6); c /= c.std(); _g = np.clip((f*.4+b*.4+c*.4), -2.2, 2.2)
    h, w = im.shape[:2]; t = np.tile(_g, (h//1024+1, w//1024+1))[:h, :w, None]; o = im.copy(); o[..., :3] = np.clip(im[..., :3].astype(np.float32)*(1+k*t*.5), 0, 255).astype(np.uint8); return o
def pad(im, n): return cv2.copyMakeBorder(im, n, n, n, n, cv2.BORDER_CONSTANT, value=(0, 0, 0, 0))
def backing(im, r, col=(250, 252, 253)):
    """The white card edge left around a piece when it is cut out."""
    a = (im[..., 3] > 100).astype(np.uint8)*255; k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2*r+1, 2*r+1)); d = cv2.dilate(a, k); d = cv2.GaussianBlur(d, (0, 0), .8); o = np.zeros_like(im); o[..., 0], o[..., 1], o[..., 2] = col; o[..., 3] = d; return o
def over(a, b):
    """b on top of a, both straight alpha."""
    A, B = a[..., 3:].astype(np.float32)/255, b[..., 3:].astype(np.float32)/255; o = B+A*(1-B); c = (b[..., :3]*B+a[..., :3]*A*(1-B))/np.maximum(o, 1e-4); return np.dstack([c, o*255]).clip(0, 255).astype(np.uint8)
def shadow(im, dx, dy, blur, k=.34):
    a = im[..., 3].astype(np.float32); M = np.float32([[1, 0, dx], [0, 1, dy]]); s = cv2.GaussianBlur(cv2.warpAffine(a, M, a.shape[::-1]), (0, 0), blur)*k; o = np.zeros_like(im); o[..., 0], o[..., 1], o[..., 2] = 60, 32, 40; o[..., 3] = s.astype(np.uint8); return over(o, im)
def sticker(im, edge=5, sh=(3, 5, 3)):
    im = pad(im, edge+sh[1]+sh[2]*2); w = over(backing(im, edge), im); return shadow(w, *sh)
