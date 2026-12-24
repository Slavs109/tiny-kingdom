extends RefCounted
## Who looks like what. Every citizen has genes, kept with the person: [woman, skin, hair, head, cloth]. Children take after
## their parents. Clothes follow the trade, hair greys with age, and the parts are put together here for the puppet.
const Folk=preload("res://folk.gd")
const HEADS_TEX=preload("res://art/folk_heads.webp")
const BODIES_TEX=preload("res://art/folk_bodies.webp")
const WOMEN:=["Mara","Ada","Iris","Una","Lark","Tove","Fern","Linn","Elin"]
const MEN:=["Osric","Bram","Silas","Fenn","Nico","Rowan"]
const HERS:=["scarf","straw","hood","long","curls","feather","messy"]
const HIS:=["curly","topknot","beret","shaggy","band","messy","feather","kerchief"]
const SMALL:=[["scarf","long","curls","straw"],["kerchief","messy","kerchief","messy"]]
const OLD:=[["granny","scarf","curls","hood"],["bald","curly","shaggy","beret"]]
const HAIR_FOR:=[[0,1,2,3],[0,1,2],[0,1],[0]]
const TRADE={"Baker":[["dress","apron"],["host","builder"]],"Innkeeper":[["apron","dress"],["host"]],"Smith":[["smith"],["smith"]],"Healer":[["cloak","robe"],["robe","cloak"]],
	"Merchant":[["trader","cloak"],["trader"]],"Scholar":[["robe"],["robe"]],"Farmer":[["apron","dress"],["vest","woods","builder"]],"Lumberjack":[["woods"],["woods"]],
	"Miner":[["smith","builder"],["builder","smith"]],"Builder":[["builder"],["builder"]],"Knight":[["tabard"],["tabard"]],"Wizard":[["robe"],["robe"]],
	"Settler":[["dress","apron","cloak"],["vest","doublet","woods"]],"Child":[["dress","apron"],["vest"]]}
static var made:={}

static func genes(p:Dictionary) -> Array:
	var g=p.get("genes")
	if g is Array and g.size()==5 and g.all(func(n):return n is int):
		return g
	var first: String=str(p.name).split(" ")[0]
	var h:=absi(hash(str(p.name)))
	var her:=1 if first in WOMEN else (0 if first in MEN else h%2)
	var skin: int=[0,0,1,1,2,3][(h/7)%6]
	p["genes"]=[her,skin,HAIR_FOR[skin][(h/53)%HAIR_FOR[skin].size()],(h/311)%97,(h/2003)%89]
	return p.genes

## A child gets its skin and hair from one parent or the other, and the rest from luck.
static func inherit(p:Dictionary, mother:Dictionary, father:Dictionary):
	var own:=genes(p)
	var a:=genes(mother)
	var b:=genes(father)
	var h:=absi(hash(str(p.name)+str(p.parents)))
	var skin: int=[a[1],b[1],(int(a[1])+int(b[1]))/2][h%3]
	var hair: int=[a[2],b[2]][(h/3)%2]
	if not hair in HAIR_FOR[skin]: hair=HAIR_FOR[skin][0]
	p["genes"]=[own[0],skin,hair,own[3],own[4]]

static func woman(p:Dictionary) -> bool:
	return genes(p)[0]==1

## A key that changes only when the look does: growing up, a new trade, grey hair.
static func key(p:Dictionary) -> String:
	return "%s|%s|%d|%s"%[p.name,p.job if p.age>=16 else "Child",0 if p.age<16 else (1 if p.age<58 else 2),str(p.get("festive",false))]

static func of(p:Dictionary) -> Dictionary:
	var k:=key(p)
	if made.has(k):
		return made[k]
	if made.size()>700: made.clear()
	var g:=genes(p)
	var side:=0 if g[0]==1 else 1
	var young: bool=p.age<16
	var old: bool=p.age>=58
	var heads: Array=SMALL[side] if young else (OLD[side] if old else (HERS if side==0 else HIS))
	var head: String=heads[g[3]%heads.size()]
	var hair: int=4 if old else g[2]
	var wear: Array=TRADE.get("Child" if young else p.job,TRADE.Settler)[side]
	var body: String=wear[g[4]%wear.size()]
	if old and side==0 and p.job in ["Farmer","Settler","Baker"]: body="shawl"
	made[k]=build(body,g[4]/2,head,g[1],hair,absi(hash(k)))
	return made[k]

static func build(body:String, cloth:int, head:String, skin:int, hair:int, id:int) -> Dictionary:
	var b: Dictionary=Folk.BODIES[body]
	var h: Dictionary=Folk.HEADS[head]
	var fits: Array=b.v.filter(func(v):return v[0]==skin)
	if fits.is_empty(): fits=b.v
	var v: Array=fits[cloth%fits.size()]
	var tone:="%d%d"%[skin,hair]
	if not h.v.has(tone): tone="%d%d"%[skin,4 if hair==4 else 0]
	var face: Array=h.v[tone]
	var way:=Vector2(b.joint[0]-h.joint[0],b.joint[1]-h.joint[1])
	var rig:={"own":true,"id":100000+id%8000000,"tex":BODIES_TEX,"crown":HEADS_TEX,"cell":Rect2(v[1][4],v[1][5],v[1][2],v[1][3]),"from":Rect2(v[1][0],v[1][1],v[1][2],v[1][3]),
		"legs":[],"arm":[],"skin":[Color.WHITE,Color(0.90,0.80,0.70),Color(0.69,0.55,0.47),Color(0.50,0.38,0.34)][skin] if body=="vest" else Color.WHITE,
		"size":0.95+0.11*((id/13)%10)/9.0,"pace":0.86+0.28*((id/131)%10)/9.0,"swing":0.8+0.5*((id/1313)%10)/9.0}
	for l in b.legs: rig.legs.append(l.slice(0,9))
	rig["head"]=part(face[0],way,b.joint)
	if face[1].size()>0: rig["lid"]=part(face[1],way,b.joint)
	if b.near.size()>0 and v[2].size()>0:
		var gap:=Vector2(b.near[0]-100,b.near[1]-136)
		rig["near"]=part(v[2],gap,b.near)+[93.0+gap.x,186.0+gap.y]
	var off:=Vector2(b.far[0]-171,b.far[1]-146)
	rig.arm=part(v[3],off,b.far)+[-120.0,-25.0,6.0,181.0+off.x,184.0+off.y]
	return rig

static func part(e:Array, off:Vector2, joint:Array) -> Array:
	return [e[0],e[1],e[2],e[3],e[4]+off.x,e[5]+off.y,float(joint[0]),float(joint[1])]
