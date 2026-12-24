"""Renders every figure and packs it into the same cell, at the same size and foot line, as the drawing it replaces.
Old drawings are read from git (commit 88fa0cb), so this can be run again safely. Usage: python3 bake.py [sheet ...]"""
import sys,io,subprocess,time; from cast import *; from beasts import *; from places import *
from PIL import Image
def old(n): return Image.open(io.BytesIO(subprocess.run(['git','-C',ROOT,'show','88fa0cb:godot/art/'+n],capture_output=True,check=True).stdout)).convert('RGBA')
def bbox(i): return i.getchannel('A').point(lambda v:255 if v>40 else 0).getbbox()
def place(sheet,cell,name,fn,origin,inner,elev=18,fill=None,grow=1.0,mid=False):
    x,y=origin; was=cell.crop((x,y,x+inner,y+inner)); bb=bbox(was) or (12,12,inner-12,inner-12)
    clear(); studio(); fn(); shoot(name,elev,px=448,samples=24); new=Image.open(OUT+name+'.png').convert('RGBA'); new=new.crop(bbox(new)); w,h=bb[2]-bb[0],bb[3]-bb[1]
    k=min(w*1.12/new.width,h/new.height)*grow; k=min(k,(inner-4)/new.width,(inner-3)/new.height); new=new.resize((max(1,round(new.width*k)),max(1,round(new.height*k))),Image.LANCZOS)
    cx=(bb[0]+bb[2])/2; px=round(min(max(cx-new.width/2,2),inner-2-new.width)); py=round((bb[1]+bb[3]-new.height)/2) if mid else bb[3]-new.height; py=min(max(py,1),inner-new.height)
    sheet.paste(Image.new('RGBA',(inner,inner)),(x,y)); sheet.paste(new,(x+px,y+py))
def grid(n,items,cols=4,step=256,off=1,inner=254,elev=18,mid=False,extra=()):
    was=old(n); some=os.environ.get('CELLS'); out=Image.open(ART+n).convert('RGBA') if some else Image.new('RGBA',was.size)
    if some: items={int(k):items[int(k)] for k in some.split(',')}
    for i,fn in items.items(): place(out,was,'b_%s_%d'%(n[:-5],i),fn,(i%cols*step+off,i//cols*step+off),inner,elev,mid=mid)
    out.save(ART+n,quality=92,method=6,exact=False); print('BAKED',n,round(time.time()-T0),flush=True)
def solo(n,fn,elev=18):
    was=old(n); s=max(was.size); sq=Image.new('RGBA',(s,s)); sq.paste(was,((s-was.width)//2,s-was.height)); out=Image.new('RGBA',(s,s)); place(out,sq,'s_'+n[:-5],fn,(0,0),s,elev); out.crop(((s-was.width)//2,s-was.height,(s-was.width)//2+was.width,s)).save(ART+n,quality=92,method=6)
T0=time.time()
def logpile(): 
    with T(-24): logs(0,0,2,1.1,.24)
ITEMS[2]=logpile
JOBS=dict(cast=lambda:grid('cast.webp',{**CAST,**CASTB}),folk=lambda:grid('folk.webp',{**{k-32:v for k,v in FOLK.items()},15:griffin}),wild=lambda:grid('wild.webp',{k-16:v for k,v in WILD.items()}),
    wear=lambda:grid('wear.webp',WEAR),dante=lambda:grid('dante.webp',dict(enumerate(DANTE))),homes=lambda:grid('homes.webp',{k-64:v for k,v in HOMES.items()},elev=24),trees=lambda:grid('trees.webp',dict(enumerate(TREES))),
    items=lambda:grid('items.webp',dict(enumerate(ITEMS)),mid=True),hand=lambda:grid('hand.webp',dict(enumerate(HAND)),5,204,0,200,elev=4),dungeon=lambda:grid('dungeon.webp',dict(enumerate(PIECES)),8,elev=14),
    solo=lambda:([solo(k+'.webp',f,24) for k,f in SOLO.items()],print('BAKED solo',flush=True)))
if __name__=='__main__':
    for k in sys.argv[1:] or JOBS: JOBS[k]()
