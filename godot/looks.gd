extends RefCounted
## Who looks like what. Every citizen has genes, kept with the person: [woman, skin, hair, head, cloth]. Children take after
## their parents. Clothes follow the trade, hair greys with age, and the parts are put together here for the puppet.
const Folk=preload("res://folk.gd")
const HEADS_TEX=preload("res://art/folk_heads.webp")
const BODIES_TEX=preload("res://art/folk_bodies.webp")
const WOMEN:=["Mara","Ada","Iris","Una","Lark","Tove","Fern","Linn","Elin"]
const MEN:=["Osric","Bram","Silas","Fenn","Nico","Rowan"]
const HERS:=["scarf","straw","hood","long","curls","braid","bob","pony","flower"]
const HIS:=["curly","topknot","beret","shaggy","band","messy","feather","kerchief","fullbeard","cap"]
const SMALL:=[["scarf","long","curls","straw","braid","pony","flower"],["kerchief","messy","curly","cap","band"]]
const OLD:=[["granny","granny","scarf","bob","hood"],["bald","bald","fullbeard","shaggy","beret","cap"]]
const HAIR_FOR:=[[0,1,2,3],[0,1,2],[2,3],[2,3]]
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

## The pieces of one person: a body, a head, arms and legs, and whatever hangs behind.
static func build(body:String, cloth:int, head:String, skin:int, hair:int, id:int) -> Dictionary:
	var b: Dictionary=Folk.BODIES[body]
	var h: Dictionary=Folk.HEADS[head]
	var fits: Array=b.v.filter(func(v):return v[0]==skin)
	var v: Array=fits[cloth%fits.size()]
	var tone:="%d%d"%[skin,hair]
	if not h.has(tone): tone="%d%d"%[skin,2+hair%2]          # people from older saves keep a hair color that suits them
	if not h.has(tone): tone="%d4"%skin
	var face: Array=h[tone]
	var rig:={"own":true,"id":100000+id%8000000,"tex":BODIES_TEX,"crown":HEADS_TEX,"cell":Rect2(v[1][4],v[1][5],v[1][2],v[1][3]),"from":Rect2(v[1][0],v[1][1],v[1][2],v[1][3]),
		"legs":[],"arm":[],"size":0.95+0.11*((id/13)%10)/9.0,"pace":0.86+0.28*((id/131)%10)/9.0,"swing":0.8+0.5*((id/1313)%10)/9.0}
	for l in b.legs: rig.legs.append(l.slice(0,9))
	rig["head"]=part(face[0],Vector2.ZERO,NECK)
	rig["lid"]=part(face[1],Vector2.ZERO,NECK)
	if face[2].size()>0: rig["mane"]=part(face[2],Vector2.ZERO,NECK)
	if v[4].size()>0: rig["cape"]=part(v[4],Vector2.ZERO,[130,118])
	rig["near"]=part(v[2],Vector2(1,-3),[101,133])+[94.0,183.0]
	rig.arm=part(v[3],Vector2(-6,-13),[165,133])+[-120.0,-25.0,6.0,171.0,183.0]
	return rig

const NECK:=[130,112]
static func part(e:Array, off:Vector2, joint:Array) -> Array:
	return [e[0],e[1],e[2],e[3],e[4]+off.x,e[5]+off.y,float(joint[0]),float(joint[1])]
