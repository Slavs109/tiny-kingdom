extends RefCounted
## Companions are found small, grow by fighting beside you, and learn from the bond you build.
## Everything is kept in world.pets, which older saves simply do not have yet.
const STAGES=["Baby","Young","Grown","Legend"]
const SCALE=[0.66,0.82,1.0,1.2]
## Height of a grown one beside a grown villager.
const BESIDE={"Dante":0.66,"Marmalade":0.42,"Bramble":1.30,"Ash":0.98,"Sky":1.45,"Cinder":1.60}
const GROWN_AT=[1,3,6,10]
# art, voice, where it is found, passive, abilities: [name, bond needed, effect, power, what it does]
const KINDS={
	"Dante":{"art":2,"kind":"Corgi","home":"","gift":"Digs up gems while you gather",
		"skills":[["Bark",20,"stun",2,"Startles every foe for a moment"],["Leap",45,"guard",6,"Takes the blows meant for you"],["Howl",75,"heal",30,"Heals you and lifts the company"]]},
	"Marmalade":{"art":3,"kind":"Cat","home":"Comes to the door once a village stands","gift":"+1 food whenever you gather",
		"skills":[["Scratch",20,"strike",26,"Three quick claws"],["Purr",45,"heal",24,"A warm lap heals"],["Pounce",75,"strike",60,"Out of the shadows"]]},
	"Bramble":{"art":29,"kind":"Bear cub","home":"Forests and swamps","gift":"+2 wood whenever you gather",
		"skills":[["Swipe",20,"wave",14,"Hits everyone close by"],["Roar",45,"stun",3,"Foes forget what they were doing"],["Thick hide",75,"guard",9,"A bear is a very good wall"]]},
	"Ash":{"art":16,"kind":"Wolf pup","home":"Snowlands and the blight","gift":"+2 attack for you",
		"skills":[["Bite",20,"burn",12,"A wound that keeps hurting"],["Pack call",45,"morale",25,"The company takes heart"],["Moon fang",75,"strike",66,"One terrible bite"]]},
	"Sky":{"art":47,"kind":"Griffin chick","home":"Mountains and islands","gift":"+2 stone whenever you gather",
		"skills":[["Gust",20,"push",10,"Blows foes back"],["Dive",45,"strike",44,"Straight down"],["Storm wings",75,"wave",34,"Everyone feels it"]]},
	"Cinder":{"art":19,"kind":"Dragon hatchling","home":"Volcanoes and deserts","gift":"Starfall costs 4 less mana",
		"skills":[["Ember",20,"burn",14,"A small, angry flame"],["Fire breath",45,"wave",28,"A line of fire"],["Inferno",75,"wave",58,"Nothing small about it now"]]}}
const FOUND={"Forest":"Bramble","Swamp":"Bramble","Snowlands":"Ash","Blight":"Ash","Mountains":"Sky","Islands":"Sky","Volcano":"Cinder","Desert":"Cinder"}

static func book(c) -> Dictionary:
	if not c.world.get("pets") is Dictionary:
		c.world["pets"]={"Dante":{"xp":0,"bond":0,"pick":0}}
	return c.world.pets

static func has(c, name:String) -> bool:
	return book(c).has(name)

static func bond(c, name:String) -> int:
	return c.player.bond if name=="Dante" else int(book(c)[name].bond)

static func befriend(c, name:String, amount:int):
	if name=="Dante":
		c.player.bond=clampi(c.player.bond+amount,0,100)
	else:
		book(c)[name].bond=clampi(int(book(c)[name].bond)+amount,0,100)

static func level(c, name:String) -> int:
	var xp:=int(book(c)[name].xp)
	var n:=1
	while n<20 and xp>=n*30:
		xp-=n*30
		n+=1
	return n

## [xp into this level, xp the level needs]
static func progress(c, name:String) -> Array:
	var xp:=int(book(c)[name].xp)
	var n:=1
	while n<20 and xp>=n*30:
		xp-=n*30
		n+=1
	return [xp,n*30]

static func stage(c, name:String) -> int:
	var n:=level(c,name)
	var out:=0
	for i in 4:
		if n>=GROWN_AT[i]:
			out=i
	return out

static func meet(c, name:String) -> bool:
	if not KINDS.has(name) or has(c,name):
		return false
	book(c)[name]={"xp":0,"bond":15,"pick":0}
	if c.world.get("friend","")=="":
		c.world["friend"]=name
	c.town.record("%s, a %s, followed you home."%[name,KINDS[name].kind.to_lower()])
	return true

## Dante always comes. One other friend walks with you too.
static func party(c) -> Array:
	var out:=["Dante"]
	var other: String=c.world.get("friend","")
	if other!="" and has(c,other):
		out.append(other)
	return out

static func learned(c, name:String) -> Array:
	return KINDS[name].skills.filter(func(s):return bond(c,name)>=s[1])

static func ability(c, name:String) -> Array:
	var known:=learned(c,name)
	if known.is_empty():
		return []
	return known[clampi(int(book(c)[name].get("pick",0)),0,known.size()-1)]

## Returns true when the pet grew into its next stage.
static func train(c, name:String, xp:int) -> bool:
	var before:=stage(c,name)
	book(c)[name].xp=int(book(c)[name].xp)+xp
	if stage(c,name)>before:
		c.town.record("%s has grown. %s now."%[name,STAGES[stage(c,name)]])
		return true
	return false

static func fighter(c, name:String) -> Array:
	var n:=level(c,name)
	var s: float=SCALE[stage(c,name)]
	return [roundi(34+n*9+bond(c,name)*0.2+c.Estate.pet_stat(c,name,"guard")*7),roundi((3+n*1.6+bond(c,name)*0.06)*(0.7+0.3*s)+c.Estate.pet_stat(c,name,"might")*1.5)]

static func play(c, name:String) -> bool:
	if name=="Dante":
		return c.tend(true)
	var hour: int=c.town.day*24+c.town.hour
	if int(book(c)[name].get("played",-1))==hour:
		return false
	book(c)[name]["played"]=hour
	befriend(c,name,5)
	return true

static func feed(c, name:String) -> bool:
	if name=="Dante":
		return c.tend(false)
	if c.town.food<2:
		return false
	c.town.food-=2
	befriend(c,name,5)
	return true

static func valid(d) -> bool:
	if not d is Dictionary or not d.has("Dante"):
		return false
	for name in d:
		if not KINDS.has(name) or not d[name] is Dictionary or not d[name].get("xp") is int or not d[name].get("bond") is int or d[name].xp<0:
			return false
	return true
