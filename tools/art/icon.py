"""Launcher icon from the rendered castle.  usage: icon.py <res dir>"""
import os, sys, cv2, numpy as np
S = os.environ.get('ART_OUT', '/home/claude/art_out'); R = sys.argv[1]
c = cv2.imread(S+'/sprites/castle2.png', -1); c[..., 3] = np.where(c[..., 3] < 215, 0, c[..., 3])
N = 432; y, x = np.mgrid[0:N, 0:N].astype(np.float32)/N; r = np.hypot(x-.5, y-.62)[..., None]
bg = np.clip(np.array([214, 226, 255.])*(1-np.clip(r*1.5, 0, 1))+np.array([214, 150, 66.])*np.clip(r*1.5, 0, 1), 0, 255); a = np.arctan2(y-.62, x-.5); bg = bg*(1+.07*np.sign(np.sin(a*12)))[..., None]
hill = (y > .66+.10*((x-.5)*2)**2)[..., None]; bg = np.where(hill, np.array([62, 150, 104.])*(1.15-.5*(y[..., None]-.6)), bg); bg = np.clip(bg, 0, 255).astype(np.uint8)
k = 262/max(c.shape[:2]); t = cv2.resize(c, None, fx=k, fy=k, interpolation=cv2.INTER_AREA); fg = np.zeros((N, N, 4), np.uint8); h, w = t.shape[:2]; oy, ox = (N-h)//2-4, (N-w)//2; fg[oy:oy+h, ox:ox+w] = t
def out(d, n, im): os.makedirs(f'{R}/{d}', exist_ok=True); from PIL import Image; Image.fromarray(cv2.cvtColor(im, cv2.COLOR_BGRA2RGBA if im.shape[2] == 4 else cv2.COLOR_BGR2RGB)).save(f'{R}/{d}/{n}.webp', quality=95)
for d, s in (('mdpi', 108), ('hdpi', 162), ('xhdpi', 216), ('xxhdpi', 324), ('xxxhdpi', 432)):
    q = lambda im: cv2.resize(im, (s, s), interpolation=cv2.INTER_AREA); out('mipmap-'+d, 'ic_launcher_foreground', q(fg)); out('mipmap-'+d, 'ic_launcher_background', q(bg))
    al = fg[..., 3:]/255.; full = np.dstack([(fg[..., :3]*al+bg*(1-al)), np.full((N, N), 255.)]).astype(np.uint8)[60:372, 60:372]; m = np.zeros(full.shape[:2], np.uint8); cv2.circle(m, (156, 156), 154, 255, -1, cv2.LINE_AA); full[..., 3] = m; z = s*48//108; out('mipmap-'+d, 'ic_launcher', cv2.resize(full, (z, z), interpolation=cv2.INTER_AREA))
