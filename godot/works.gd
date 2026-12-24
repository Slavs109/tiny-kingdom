extends RefCounted
## What each building really does at a level, in words, taken from the same numbers the town runs on.
const HANDS={"Farm":["Farmer"],"Sawmill":["Lumberjack","Builder"],"Quarry":["Miner","Builder"],"Mine":["Miner"],"Bakery":["Baker"],"Mill":["Baker","Farmer"],"Forge":["Smith"],"Tavern":["Innkeeper"],
	"Market":["Merchant"],"Hospital":["Healer"],"Library":["Scholar"],"School":["Scholar","Child"],"Barracks":["Knight"],"Mage tower":["Wizard"],"Warehouse":["Merchant","Miner"],"Church":["Healer"],"Town hall":["Merchant","Scholar"],"Castle":["Knight"],"Stables":["Farmer"],"Port":["Merchant"],"Watchtower":["Knight"]}
const TALE={"Farm":"Turnips, mostly. Nobody admits to planting the turnips.","Sawmill":"The saw sings one note. Everyone here hums it without noticing.","Quarry":"Every stone in town started here, complaining.","Market":"If it isn't here, it isn't worth having. That's their motto. They wrote it.",
	"Mill":"The sails creak on windy nights. Children call it the big owl.","Bakery":"The smell reaches the gate by six and the whole town by seven.","Forge":"The fire hasn't gone out since it was lit. The smith checks.","House":"Four walls, warm hearth, one argument about the good chair.",
	"Castle":"Somewhere to be a ruler in. The draughts are historical.","Town hall":"Where questions go to become paperwork.","Barracks":"Boots in rows, swords in rows, soldiers in roughly rows.","Tavern":"Nobody remembers who painted the sign. Everybody claims it.",
	"Church":"The bell rings at dawn, noon and dusk, and whenever a pigeon sits on it.","Hospital":"Herbs in every window. It smells of mint and good advice.","School":"Letters before lunch, sums after, mud at all times.","Library":"Quiet, except for the pages.",
	"Mine":"The lantern at the mouth has never been out. Miners tap it for luck.","Stables":"Two horses, one opinion between them.","Warehouse":"Everything the town might need, behind everything it won't.","Mage tower":"The top room is bigger than it should be.",
	"Wall":"It has stopped every army so far, and most of the goats.","Gate":"Open by day. Knock at night.","Watchtower":"On a clear day you can see trouble coming.","Bridge":"Arched, so the river can keep its hat on.","Port":"Fish go out, silver comes in. Sometimes the other way."}
const GAINS={2:"Tidier roof and a garden bush",3:"Lamps for the evenings",4:"A paved yard",5:"Gilded roof and banners",6:"More flowers",7:"A small fountain",8:"A brazier by the door",9:"Bunting across the front"}

const SPANS={2:"Lamps at both ends",3:"Flower beds on the banks",5:"Banners"}
static func does(kind:String, n:int, t) -> Array:
	match kind:
		"Farm":
			var h:=n*(1 if t.season=="Winter" or t.weather=="Thunder" else 2)
			return ["%d food an hour"%h+(" (slowed by the weather)" if h==n else ""),"%d grain an hour"%(n*2),"Drinks %d water every 6 hours"%n]
		"Sawmill": return ["%d wood an hour"%(n*2)]
		"Quarry": return ["%d stone an hour"%(n*2),"%d ore an hour"%n]
		"Market": return ["%d gold an hour, 8:00 to 18:00"%(n*2),"Townsfolk spend here every morning"]
		"Mill": return ["Up to %d batches a day"%n,"4 grain makes 3 flour"]
		"Bakery": return ["Up to %d batches a day"%n,"3 flour makes 6 food"]
		"Forge": return ["Up to %d batches a day: 4 ore makes 2 metal"%n,"Smelts iron and coal every 4 hours"]
		"House": return ["Beds for %d people"%(6+n*6),"Room for %d soldiers"%(5+n*5)]
		"Castle": return ["+%d legitimacy a day"%n,"Room for %d more soldiers"%(n*5)]
		"Town hall": return ["%d gold in taxes a day"%(n*3)]
		"Barracks": return ["Room for %d more soldiers"%(n*10),"Training lifts morale by %d"%(5+n)]
		"Tavern": return ["+%d happiness a day for everyone"%n,"%d leather a day"%n]
		"Church": return ["+%d happiness a day for everyone"%n]
		"Hospital": return ["Heals everyone by %d an hour"%(1+n),"%d herbs a day"%n]
		"School": return ["Skills grow %d times as fast"%(1+n)]
		"Library": return ["%d stardust a day"%n]
		"Mine": return ["%d iron and %d coal every 4 hours"%[n,n],"%d gems a day"%n]
		"Stables": return ["A horse for you to ride"]
		"Warehouse": return ["%d water a day"%(n*4),"%d tools a day"%n]
		"Mage tower": return ["%d mana a day"%(n*10)]
		"Wall": return ["Softens enemy blows by %d when you defend"%n]
		"Gate": return ["Raiders steal %d less food"%mini(5,n*2)]
		"Watchtower": return ["Archers help when the town is attacked"]
		"Bridge": return ["A way over the river","Travel costs 2 food instead of 4"]
		"Port": return ["%d gold in trade a day"%(n*4)]
	return []

## The people who belong here: those who work here, or live here.
static func staff(kind:String, t) -> Array:
	var out:=[]
	for i in t.people.size():
		var p: Dictionary=t.people[i]
		if kind=="House" or (p.job if p.age>=16 else (p.get("trade","Child") if p.age>=12 else "Child")) in HANDS.get(kind,[]): out.append(i)
	return out

static func news(kind:String, t) -> String:
	if t.businesses.has(kind):
		var b: Dictionary=t.businesses[kind]
		return {"Open":"Open for business. %d gold made yesterday, %d in the till."%[b.profit,b.cash],"Shortage":"Standing still. It has nothing to work with.","Insolvent":"Out of money. Trade at the market will help."}.get(b.status,"")
	if kind=="House": return "%d of %d beds are taken."%[t.people.size(),t.beds()]
	if kind=="Farm" and t.stock.water<=0: return "The well is dry, so the harvest is halved."
	return TALE.get(kind,"")
