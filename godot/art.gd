extends RefCounted
const Paper=preload("res://papercraft.gd")

const CAST=preload("res://art/cast.webp")
const WILD=preload("res://art/wild.webp")
const FOLK=preload("res://art/folk.webp")
const ITEMS=preload("res://art/items.webp")
const HOMES=preload("res://art/homes.webp")
const UI=preload("res://art/ui.webp")
const PROPS=preload("res://art/props.webp")
const TITLE=preload("res://fonts/title.ttf")
const TEXT=preload("res://fonts/bold.ttf")
const BUILDINGS={"Castle":0,"House":1,"Farm":2,"Mill":3,"Sawmill":4,"Quarry":5,"Forge":6,"Market":7,
	"Tavern":8,"Church":9,"Mage tower":10,"Barracks":11,"Frame":12,"Mine":13,"Stables":14,"Town hall":15,
	"Bakery":16,"Gate":17,"School":18,"Library":19,"Wall":20,"Watchtower":21,"Port":22,"Hospital":23,"Warehouse":24,"Bridge":"bridge"}
const JOBS={"Baker":4,"Innkeeper":5,"Smith":6,"Healer":7,"Merchant":8,"Scholar":9,"Farmer":10,"Lumberjack":11,
	"Knight":12,"Wizard":14,"Child":34,"Miner":36,"Builder":37,"Settler":39}
const COLORS=[Color.WHITE,Color("ffd2cb"),Color("d7f5ff"),Color("edccff")]
const PARTS={"logo":[3,3,845,456],"panel":[1162,3,288,288],"ribbon":[3,1881,484,116],
	"cloud":[590,1677,381,134],"flag":[1475,1949,117,79],"oak":[295,923,288,270],"pine":[1601,576,245,276],
	"apple":[1390,923,259,248],"grass":[413,2041,124,71],"rocks":[3,2041,155,75],"arrow":[1491,2041,149,50],
	"autumn":[944,576,355,337],"moon":[587,923,265,267],"crane":[574,3,221,446],"fence":[163,1949,305,87],
	"fly":[541,2041,89,70],"wing":[634,2041,89,70],"boom":[1125,923,261,258],"puff":[1043,1949,94,81],
	"flowers":[3,1949,156,88],"bush":[591,1949,148,85],"snow":[895,1949,144,83]}
const WEAR=preload("res://art/wear.webp")
const HAND=preload("res://art/hand.webp")
const FURNITURE=preload("res://art/dungeon.webp")
const GLOW=preload("res://art/glow.png")
const TOOLS=["stick","oak","iron","sun","axe","pick","hammer","hoe","basket","ball","bone","staff","wheat","sack","rod","egg","crop0","crop1","crop2","star","broom","net"]
const PIECES=["pillar","broken","torch","brazier","bones","skull","web","crystal","ember","shroom","barrel","crate","coffin","statue","altar","gold","bars","chain","banner","door","urn","spikes","lily","throne","moss","rock","stal","campfire"]
const BLADES={"Walking stick":"stick","Oak blade":"oak","Iron blade":"iron","Sunbreaker":"sun","Briar club":"thorn","Long spear":"spear","Frostbite":"frost","Cinderfang":"flame","Moonblade":"moon","Twin axe":"waraxe","Thunder hammer":"storm","Oathkeeper":"royal"}
var cache:={}

func cut(key:String, texture:Texture2D, rect:Rect2):
	if not cache.has(key):
		var tile:=AtlasTexture.new()
		tile.atlas=texture
		tile.region=rect
		tile.filter_clip=true
		cache[key]=tile
	return cache[key]

func part(key:String):
	var other=Paper.pick(Paper.TREES,key)
	if other: return other
	var flora:=["oak","rocks","apple","autumn","grass","bush","flowers","snow","pine","pond","siege","anvil","chest","flag","cloud","fly"]
	if key in flora:
		var id:=flora.find(key)
		return cut(key,preload("res://art/trees.webp"),Rect2(id%4*256+1,id/4*256+1,254,254))
	var a: Array=PARTS[key]
	return cut(key,UI if key in ["logo","panel","ribbon"] else PROPS,Rect2(a[0],a[1],a[2],a[3]))

func frame(code:int):
	var other=Paper.figure(code)
	if other: return other
	var tile=cut(str(code),[CAST,WILD,FOLK,ITEMS,HOMES][code/16],Rect2(code%4*256+1,(code%16)/4*256+1,254,254))
	if code<48:
		tile.set_meta("rig",code)
		if code in [3,30,31]: tile.set_meta("hop",true)
	return tile

func house(kind:String):
	var other=Paper.house(kind)
	if other: return other
	var id=BUILDINGS[kind]
	if id is int and id>15:
		return cut(kind,preload("res://art/homes2.webp"),Rect2(id%4*256+1,(id-16)/4*256+1,254,254))
	if id is int:
		return frame(64+id)
	if not cache.has(kind):
		cache[kind]=load("res://art/"+id+".webp")
	return cache[kind]

const Move=preload("res://homes_move.gd")
## The same building without its moving parts, for the town, where they are drawn moving.
func still(kind:String):
	var other=Paper.house(kind)
	if other: return other
	var id: int=Move.STILL.find(kind)
	if id<0: return house(kind)
	return cut("s"+kind,preload("res://art/homes3.webp"),Rect2(id%4*256+1,id/4*256+1,254,254))

## 0 humble, 1 as painted, 2 grand.
static func rank_of(level:int) -> int:
	return 0 if level<=1 else (1 if level<5 else 2)

func stage_of(kind:String, level:int):
	var id: int=Move.TIERS.find(kind)
	var rank:=rank_of(level)
	if id<0 or rank==1 or Paper.house(kind): return still(kind)
	var n:=id*2+(0 if rank==0 else 1)
	return cut("t%d"%n,preload("res://art/homes_tiers.webp"),Rect2(n%8*256+1,n/8*256+1,254,254))

func icon(id:int):
	var other=Paper.pick(Paper.ICONS,id)
	return other if other else frame(48+id)

## The man with the cart. He shares his painting with a duke, so he is asked for by name.
func trader():
	return Paper.tile("merchant") if Paper.on else frame(8)

func backdrop(biome:String):
	if biome=="Grasslands":
		return preload("res://art/valley.png")
	var code: int={"Forest":0,"Mountains":1,"Snowlands":1,"Volcano":2,"Desert":3,
		"Magic woods":4,"Islands":5,"Swamp":6,"Blight":7}[biome]
	var source=preload("res://art/lands.png") if code<4 else preload("res://art/dream.png")
	var w: int=source.get_width()/2
	var h: int=source.get_height()/2
	return cut(biome,source,Rect2(code%2*w+2,code%4/2*h+2,w-4,h-4))

func dog(pose:String, elapsed:float):
	# Two paintings do everything, because their legs, tail and head move: standing and sitting.
	var id:=9
	match pose:
		"Running","Walking","Playing","Celebrating": id=5
		"Sleeping": id=12
		"Eating": id=9
		_: id=14 if fmod(elapsed,11.0)<0.7 else 9
	var tile=cut("dog%d"%id,preload("res://art/dante.webp"),Rect2(id%4*256+1,id/4*256+1,254,254))
	tile.set_meta("rig",64+id)
	return tile

const LOOT=["frost","flame","storm","waraxe","moon","spear","royal","thorn","leaf","sun","eye","heart","tooth","drop","ring","bell","heal","fury","stone","swift","fire","luck","chest","open"]
const FAIR=["maypole","table","target","lantern","stall","snowpile","tent","siegeflag"]
func fair(key:String):
	if key=="tent" and Paper.on: return Paper.tile("war_tent")
	var id:=FAIR.find(key)
	return cut("y"+key,preload("res://art/fair.webp"),Rect2(id%4*320,id/4*320,316,316))
const HATS=["straw","crown","wizard","party","helm","wreath","bow","medal","bell2","cape"]
func hat(key:String):
	var id:=HATS.find(key)
	return cut("q"+key,preload("res://art/hats.webp"),Rect2(id%5*128,id/5*128,124,124))

func loot(key:String):
	var other=Paper.pick(Paper.LOOT,key)
	if other: return other
	var id:=LOOT.find(key)
	return cut("v"+key,preload("res://art/loot.webp"),Rect2(id%8*204,id/8*204,200,200))

func wonder(kind:String, stage:int):
	var id:=["Cathedral","Lighthouse harbor","Great wall","Observatory","Colossus"].find(kind)
	return cut("o%d%d"%[id,stage],preload("res://art/wonders.webp"),Rect2(id*516,(stage-1)*516,512,512))

func tool(key:String):
	var other=Paper.pick(Paper.TOOLS,key)
	if other: return other
	if key in LOOT and not key in TOOLS: return loot(key)
	var id:=TOOLS.find(key)
	return cut("t"+key,HAND,Rect2(id%5*204,id/5*204,200,200))

## What people carry about, in the order of art/goods.webp.
const GOODS=["bread","mug","purse","book","flowers","apples","lantern","ring"]
func good(key:String):
	return cut("g"+key,preload("res://art/goods.webp"),Rect2(GOODS.find(key)*128+1,1,126,126))

const Signs=preload("res://signs.gd")
## A small picture that says something without words. Coins, food, wood and stone keep their old faces.
func mark(key:String):
	if key in ["gold","food","wood","stone"]: return icon(["gold","food","wood","stone"].find(key))
	var id:=Signs.SIGNS.find(key)
	if id<0: return good(key) if key in GOODS else icon(6)
	return cut("i"+key,preload("res://art/estate.webp"),Rect2(id%10*128+1,id/10*128+1,126,126))

func station(key:String):
	var id:=Signs.STATIONS.find(key)
	return cut("w"+key,preload("res://art/stations.webp"),Rect2(id%8*256+1,id/8*256+1,254,254))

func shell(key:String):
	if not cache.has("shell"+key):
		cache["shell"+key]=load("res://art/shell_%s.webp"%key)
	return cache["shell"+key]

func plant(crop:String, stage:int):
	var id:=stage if stage<2 else 2+["wheat","turnip","corn","pumpkin","berries","grapes","flax","sunflower"].find(crop)
	return cut("plant%d"%id,preload("res://art/plants.webp"),Rect2(id%5*128+1,id/5*128+1,126,126))

func beast(code:int):
	if code<48: return frame(code)
	var tile=cut("goat",preload("res://art/goat.webp"),Rect2(1,1,254,254))
	tile.set_meta("rig",80)
	return tile

func piece(key:String):
	var other=Paper.pick(Paper.PIECES,key)
	if other: return other
	var id:=PIECES.find(key)
	return cut("p"+key,FURNITURE,Rect2(id%8*256+1,id/8*256+1,254,254))

## The ruler as dressed right now.
func ruler(c):
	return outfit(c.court.state.portrait,c.player.gear[1])

func outfit(portrait:int, armor:String):
	var id: int=["Patched shirt","Wool cloak","Mail","Plate","Dragon coat","Founder's mantle","Royal robes"].find(armor)+portrait*8
	var tile=cut("w%d"%id,WEAR,Rect2(id%4*256+1,id/4*256+1,254,254))
	tile.set_meta("rig",48+id)
	return tile

func room(kind:String):
	if not cache.has("room"+kind):
		cache["room"+kind]=load("res://art/room_%s.webp"%kind)
	return cache["room"+kind]
