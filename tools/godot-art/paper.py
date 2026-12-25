"""Brings the medieval paper-craft pack into the game: godot/art/paper.webp and godot/paper_table.gd.
usage: paper.py PACK      PACK is assets/medieval-paper-craft of a checkout of Slavs109/Sprite-studio
Nothing is redrawn here. Drawings are set into square cells with their feet where the game expects them.
Who moves (CAST) is drawn from the rig library instead: godot/addons/sprite_rigs, copied in by tools/rigs/to_game.sh there."""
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
    with open(os.path.join(GAME,'paper_table.gd'),'w',newline='\n') as f:
        f.write('extends RefCounted\n## Written by tools/godot-art/paper.py from the medieval paper-craft pack %s. Do not edit by hand.\n'%m['version'])
        f.write('const FIGURES=%s\nconst HOUSES=%s\n'%('{'+','.join('%d:"%s"'%q for q in FIGURES.items())+'}',json.dumps(HOUSES)))
        f.write('## name: where its picture is in paper.webp\nconst CELLS=%s\n'%json.dumps(cells))
        f.write('## Pictures of somebody who moves.\nconst CAST=%s\n'%json.dumps(sorted(set(FIGURES.values())|set(ALSO))))
main(sys.argv[1])
