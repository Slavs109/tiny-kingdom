"""Brings the medieval paper-craft pack into the game: godot/art/paper.webp, godot/art/paper_*.webp and godot/paper_table.gd.
usage: paper.py PACK      PACK is assets/medieval-paper-craft of a checkout of Slavs109/Sprite-studio
Nothing is redrawn here. Drawings are set into square cells with their feet where the game expects them, and the frames
of the animation sheets are trimmed and packed closely, because whole sheets would take 7.5 MB of graphics memory each."""
import hashlib,json,os,sys
import numpy as np
from PIL import Image
HERE=os.path.dirname(os.path.abspath(__file__)); GAME=os.path.join(HERE,'..','..','godot')
# who moves, in the game's own numbering (art.frame)
FIGURES={3:'cat',4:'market_woman',6:'blacksmith',7:'healer',9:'elder',10:'farmer',34:'villager',36:'blacksmith',37:'villager',12:'knight',13:'archer',14:'wizard',16:'wolf',17:'skeleton',19:'dragon',20:'goblin',21:'orc',24:'horse',25:'cow',26:'sheep',27:'hen',38:'healer',40:'adventurer'}
ALSO=['merchant']                       # asked for by name
HOUSES={'Castle':'castle','House':'house','Mill':'windmill','Forge':'forge','Tavern':'tavern','Barracks':'barracks','Hospital':'clinic','Mine':'mine'}
THINGS=['oak','pine','cherry_tree','rocks','statue','fountain','war_tent','crystals','gold_bars','logs','crossed_swords','shield','potion_red','potion_blue','potion_green',
        'fire_slash','water_slash','magic_orb','holy_cross','explosion','ice_burst','lightning','leaves','sparkles','smoke']
TOOLS={'axe':7,'pickaxe':40}            # held in a hand: turned upright, the grip near the bottom
CELL,GAP,FOOT=256,2,0.945
def load(p): return np.array(Image.open(p).convert('RGBA'))
def main(pack):
    m=json.load(open(os.path.join(pack,'manifest.json'))); by={a['name']:a for a in m['assets']}
    for a in m['assets']:
        for f in (a,a.get('animation')):
            if f: assert hashlib.sha256(open(os.path.join(pack,f['file']),'rb').read()).hexdigest()==f['sha256'],f['file']
    names=sorted(set(FIGURES.values())|set(ALSO)|set(HOUSES.values())|set(THINGS))+sorted(TOOLS)
    cols=8; rows=(len(names)+cols-1)//cols; page=Image.new('RGBA',(cols*CELL,rows*CELL)); cells={}; sides={}
    for i,n in enumerate(names):
        a=by[n]; im=Image.open(os.path.join(pack,a['file'])).convert('RGBA'); x,y,w,h=a['hitbox']
        if n in TOOLS:
            big=Image.new('RGBA',(200,200)); big.paste(im,(100-im.width//2,100-im.height//2)); im=big.rotate(TOOLS[n],Image.BICUBIC); b=im.getchannel('A').getbbox(); im=im.crop(b)
            side=round(im.height/0.92); at=(side//2-im.width//2,round(side*0.96)-im.height)
            # the grip is where the handle meets the bottom of the picture
            foot=np.nonzero(np.array(im)[-14:,:,3].max(0)>128)[0].mean(); at=(round(side/2-foot),at[1]); side=max(side,at[0]+im.width+2)
        else:
            flat=a['kind'] in ('equipment','effect'); middle=x+w/2 if a['kind']=='animal' else a['pivot_px'][0]
            reach=max(middle-x,x+w-middle)*2; side=int(np.ceil(max(reach/0.97,h/(0.94 if flat else 0.92)))); side+=side%2
            top=side/2-a['pivot_px'][1] if flat else side*FOOT-a['pivot_px'][1]
            at=(round(side/2-middle),round(top))
        assert side<=CELL-2,(n,side)
        cell=Image.new('RGBA',(side,side)); cell.paste(im,at); px,py=i%cols*CELL+1,i//cols*CELL+1; page.paste(cell,(px,py)); cells[n]=[px,py,side,side]; sides[n]=side
    page.save(os.path.join(GAME,'art','paper.webp'),lossless=True,quality=100,exact=True)
    acts={}
    for n in sorted(set(FIGURES.values())|set(ALSO)):
        a=by[n]['animation']; sheet=load(os.path.join(pack,a['file'])); cw,ch=a['cell']; fx,fy=a['pivot_px']; cut=[]
        for clip in ('idle','walk','action'):
            c=a['clips'][clip]
            for i in range(c['frames']):
                f=sheet[c['row']*ch:(c['row']+1)*ch,i*cw:(i+1)*cw]; ys,xs=np.nonzero(f[...,3]); x0,y0,x1,y1=xs.min(),ys.min(),xs.max()+1,ys.max()+1
                cut.append((clip,i,f[y0:y1,x0:x1],int(x0-fx),int(y0-fy),c['marks'][i]))
        width=1024; x=y=GAP; shelf=0; where={}
        for k in sorted(range(len(cut)),key=lambda k:(-cut[k][2].shape[0],k)):
            h,w=cut[k][2].shape[:2]
            if x+w+GAP>width: x=GAP; y+=shelf+GAP; shelf=0
            where[k]=(x,y); x+=w+GAP; shelf=max(shelf,h)
        tall=(y+shelf+GAP+3)//4*4; page=np.zeros((tall,width,4),np.uint8); lists={'idle':[],'walk':[],'action':[]}
        for k,(clip,i,f,ox,oy,mark) in enumerate(cut):
            x,y=where[k]; h,w=f.shape[:2]; page[y:y+h,x:x+w]=f; head=mark['head']
            lists[clip].append([x,y,w,h,ox,oy,round(head[0]-fx),round(head[1]-fy)])
        Image.fromarray(page).save(os.path.join(GAME,'art','paper_%s.webp'%n),lossless=True,quality=100,exact=True); acts[n]=dict(lists,hit=a['clips']['action'].get('hit_frame',4)); print(n,page.shape)
    with open(os.path.join(GAME,'paper_table.gd'),'w',newline='\n') as f:
        f.write('extends RefCounted\n## Written by tools/godot-art/paper.py from the medieval paper-craft pack %s. Do not edit by hand.\n'%m['version'])
        f.write('const FIGURES=%s\nconst HOUSES=%s\n'%('{'+','.join('%d:"%s"'%q for q in FIGURES.items())+'}',json.dumps(HOUSES)))
        f.write('## name: where its picture is in paper.webp\nconst CELLS=%s\n'%json.dumps(cells))
        f.write('## Frames: [x, y, wide, tall, left of the foot, above the foot, crown of the head x, y]\nconst MOVES={\n')
        for n,a in acts.items(): f.write('\t"%s":%s,\n'%(n,json.dumps(a,separators=(',',':'))))
        f.write('}\n')
main(sys.argv[1])
