extends RefCounted
## Who looks like what. Every citizen has genes, kept with the person: [woman, skin, hair, head, cloth]. Children take after
## their parents. Clothes follow the trade, hair greys with age, and marionette.gd dresses a figure of the rig library accordingly.
const Library=preload("res://addons/sprite_rigs/library.gd")
const WOMEN:=["Mara","Ada","Iris","Una","Lark","Tove","Fern","Linn","Elin"]
const MEN:=["Osric","Bram","Silas","Fenn","Nico","Rowan"]
const HAIR_FOR:=[[0,1,2,3],[0,1,2],[2,3],[2,3]]
## Which figure somebody wears, women first. Everybody comes from the owner's paper-craft pack.
const TRADE={"Baker":[["market_woman"],["villager","farmer"]],"Innkeeper":[["market_woman","queen"],["villager","merchant"]],"Smith":[["market_woman","adventurer"],["blacksmith"]],"Healer":[["healer"],["adventurer","archer"]],
	"Merchant":[["queen","market_woman"],["merchant"]],"Scholar":[["queen","healer"],["archer","adventurer"]],"Farmer":[["market_woman"],["farmer","villager"]],"Lumberjack":[["archer","market_woman"],["archer","blacksmith"]],
	"Miner":[["market_woman","villager"],["blacksmith"]],"Builder":[["villager","market_woman"],["blacksmith","villager"]],"Knight":[["knight"],["knight"]],"Wizard":[["archer","queen"],["wizard","archer","adventurer"]],
	"Settler":[["market_woman","queen","archer","adventurer"],["villager","adventurer","archer","farmer","blacksmith"]],"Child":[["market_woman","queen","adventurer"],["villager","adventurer"]]}
const OLD:=[["market_woman","queen","healer"],["farmer","elder","villager"]]
## Heads go on other shoulders, with their own hat, hair and beard. "!" leaves the hat at home.
const HEADS_OF:=[["market_woman","queen!","market_woman","queen!","archer","market_woman"],["villager","adventurer","blacksmith","merchant","archer","adventurer","villager!","farmer","blacksmith!"]]
const YOUNG:=[["market_woman","queen!","market_woman!","queen!"],["villager","adventurer","villager!","adventurer"]]
## These keep the head they were drawn with.
const SET:=["healer","merchant","elder","wizard","knight"]
const BEARDED:=["merchant","blacksmith","farmer","elder","wizard"]
const TOOL_OF:={"Knight":"gear.sword","Wizard":"gear.magic_staff"}
const EXTRA:={"Smith":{"apron":"gear.apron"},"Baker":{"apron":"gear.apron"},"Builder":{"belt":"gear.tool_belt"},"Lumberjack":{"belt":"gear.belt_leather"},"Miner":{"back":"gear.backpack"}}
## The four skins and the four hair colors, in the order the genes count them. The first skin is the one in the paintings.
const SKINS:=[null,Color8(232,170,120),Color8(172,112,76),Color8(130,84,60)]
const HAIRS:=[Color8(222,168,78),Color8(178,84,38),Color8(112,68,42),Color8(52,40,46)]
const CLOTHS:=[null,Color8(190,54,50),Color8(48,116,130),Color8(84,130,64),Color8(222,156,56),Color8(116,76,142),Color8(62,92,166),Color8(200,106,70),Color8(150,60,96)]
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

## An even draw out of n, always the same for one person; "what for" keeps the hat from following the coat.
static func pick(p:Dictionary, what:String, n:int) -> int:
	return absi(hash("%s|%d|%d|%s"%[p.name,p.genes[3],p.genes[4],what]))/7%n

static func woman(p:Dictionary) -> bool:
	return genes(p)[0]==1

## A key that changes only when the look does: growing up, a new trade, grey hair.
static func key(p:Dictionary) -> String:
	return "%s|%s|%d|%s"%[p.name,p.job if p.age>=16 else "Child",0 if p.age<16 else (1 if p.age<58 else 2),str(p.get("festive",false))]

static func of(p:Dictionary) -> Dictionary:
	var k:=key(p)
	if made.has(k): return made[k]
	if made.size()>700: made.clear()
	var g:=genes(p)
	var side:=0 if g[0]==1 else 1
	var young: bool=p.age<16
	var old: bool=p.age>=58
	var wear: Array=TRADE.get("Child" if young else p.job,TRADE.Settler)[side]
	if old and (side==0 or p.job in ["Farmer","Settler","Scholar","Wizard","Healer"]): wear=OLD[side]
	if old and side==1 and p.job in ["Scholar","Wizard"]: wear=["wizard","elder"] if p.job=="Wizard" else ["elder"]
	var body: String=wear[pick(p,"clothes",wear.size())]
	var heads: Array=(YOUNG if young else HEADS_OF)[side]
	var head: String=body if body in SET or body=="farmer" and old else heads[pick(p,"head",heads.size())]
	if p.job=="Miner" and side==1 and not young: head="blacksmith"
	made[k]=build(p,body,head,g,young,old,absi(hash(k)))
	return made[k]

## One person for marionette.gd: a figure, what it wears besides, its colors and its age.
static func build(p:Dictionary, body:String, head:String, g:Array, young:bool, old:bool, id:int) -> Dictionary:
	Library.open()
	var bare:=head.ends_with("!")
	head=head.trim_suffix("!")
	var wear:={}
	if head!=body:
		var theirs: Dictionary=Library.data.humans.figures[head].slots
		for slot in ["face","eyes","hat","beard","hairback"]: wear[slot]=theirs.get(slot)
	if bare or (body=="queen" and head=="queen"):          # crowns are for queens
		wear["hat"]=null
		if head!="queen":
			wear["face"]="queen.face" if g[0]==1 else "adventurer.face"
			wear["eyes"]="queen.eyes" if g[0]==1 else "adventurer.eyes"
			wear["hairback"]="queen.hairback" if g[0]==1 else null
	if young or g[0]==1: wear["beard"]=null
	if not young:
		wear.merge(EXTRA.get(p.job,{}))
		if body=="blacksmith" and p.job!="Smith": wear["back"]=EXTRA.get(p.job,{}).get("back")
	var paint:={"hair":HAIRS[g[2]]}
	if SKINS[g[1]]!=null: paint["skin"]=SKINS[g[1]]
	var cloth=CLOTHS[pick(p,"cloth",CLOTHS.size())]
	if cloth!=null and not body in ["knight","wizard"]: paint["cloth"]=cloth
	var brim=CLOTHS[pick(p,"hat",CLOTHS.size())]
	if brim!=null and not body in ["knight","wizard","healer"] and head!="archer": paint["hat"]={"hat":brim.lerp(Color8(255,246,228),0.38)}
	var tool=TOOL_OF.get(p.job) if not young else null
	if body=="elder" and p.job!="Wizard": tool=null
	return {"own":true,"key":key(p),"id":100000+id%8000000,"body":body,"face":head,"wear":wear,"paint":paint,"tool":tool,"age":"child" if p.age<13 else ("teen" if young else ("elder" if old else "adult")),
		"size":0.95+0.11*((id/13)%10)/9.0,"pace":0.86+0.28*((id/131)%10)/9.0}
