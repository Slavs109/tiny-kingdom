extends RefCounted
## The storyteller. It looks at the kingdom, then picks something that could really happen to it.
const NARRATORS={
	"Gardener":[0.15,"Quiet seasons. Mostly good news, and small troubles.",{"calm":5,"funny":2}],
	"Chronicler":[0.35,"A balanced tale, with a little of everything.",{"calm":2,"funny":2,"hard":2,"court":2,"dark":1}],
	"Jester":[0.5,"Absurd problems and very poor timing.",{"funny":7,"court":1,"calm":1}],
	"Tyrant":[0.55,"Ambitious lords, hungry neighbors, hard choices.",{"court":5,"hard":4}],
	"Old Gods":[0.45,"Something is awake under the hill.",{"dark":7,"hard":1}],
	"Mad God":[0.75,"Anything, at any time. Good luck.",{"calm":1,"funny":3,"hard":3,"court":3,"dark":3}]}
## kind, what happened, needs, what it does at once, [answer, effect, how it ends] twice
const CARDS=[
	["hard","Food shortage: hungry citizens petition the crown.",{"short":true},{"crimes":2},["Relief",{"gold":-15,"food":15,"Workers":8,"legitimacy":3},"Carts of grain reached the square."],["Ignore",{"Workers":-8,"happiness":-4},"The crowd went home, and remembered."]],
	["hard","Flood damaged the farms.",{"built":"Farm"},{"food":-20},["Relief",{"gold":-15,"Workers":8,"legitimacy":3},"Everybody dug until the water left."],["Ignore",{"Workers":-8},"The fields dried by themselves, in time."]],
	["hard","A fire destroyed timber stores.",{},{"wood":-15},["Relief",{"gold":-15,"Workers":8,"legitimacy":3},"A bucket line was paid, and praised."],["Ignore",{"Workers":-8},"It burned itself out. So did some goodwill."]],
	["hard","A coughing sickness has come down the river.",{"people":6},{"health":-25},["Pay the healers",{"gold":-15,"health":30,"herbs":-1,"Clergy":4},"The healers worked through the night."],["Close the doors",{"happiness":-8,"health":5},"Every house kept to itself for a week."]],
	["hard","No rain for weeks. The wells are low.",{"season":"Summer"},{"water":-15,"food":-8},["Dig a new well",{"gold":-15,"water":30,"Workers":5},"Sweet water, at nineteen feet."],["Pray for rain",{"Clergy":6,"food":-5},"It rained at last, on the wedding."]],
	["dark","Travelers report a mysterious forest spirit.",{},{},["Leave an offering",{"gold":-15,"mana":20,"herbs":3},"In the morning the offering was gone, and the herbs were in flower."],["Ignore",{"happiness":-3},"The lights moved closer that night, then stopped."]],
	["dark","The old stone by the ford is warm, and humming.",{},{},["Let the scholars study it",{"gold":-15,"stardust":2,"Clergy":-6},"They wrote down the tune. Nobody will sing it."],["Bury it",{"Workers":-3,"Clergy":6},"By morning it was back, and slightly larger."]],
	["dark","Somebody has been laying a place at table for the dead.",{"people":6},{},["Join the supper",{"food":-6,"Clergy":-4,"happiness":8},"It was a kind evening. One chair moved."],["Forbid it",{"Clergy":8,"happiness":-6},"The plates stopped. The knocking began."]],
	["dark","A black fox walks the walls each night, and nothing will hunt it.",{},{},["Follow it",{"gems":2,"happiness":-2},"It led to a hollow tree, and a very old purse."],["Bar the gates",{"loyalty":3},"It sat outside, and waited, and left in spring."]],
	["court","A noble cousin claims the best pew, the best field and your chair.",{},{},["Give him a title",{"gold":-15,"Nobles":10,"Workers":-5},"He is now Keeper of the Lesser Gate. There is no lesser gate."],["Laugh",{"Nobles":-10,"happiness":5},"The laugh was heard three villages away."]],
	["court","The tax collector has a new hat, a new horse and a new house.",{"people":6},{"gold":-10},["Open the books",{"legitimacy":6,"Nobles":-5,"gold":25},"The hat was auctioned. The horse gave evidence."],["Look away",{"crimes":1,"Merchants":5},"Others began to look at hats."]],
	["court","Two guilds each say the bridge toll is theirs.",{"people":6},{},["The crown keeps it",{"gold":20,"Merchants":-8},"Now both guilds agree about something."],["Split it",{"Merchants":8,"gold":-5},"They have started arguing about halves."]],
	["court","A letter of yours has been read aloud at a rival court.",{},{},["Find the spy",{"gold":-15,"legitimacy":5,"loyalty":-2},"It was the under-butler. It is always the under-butler."],["Write a ruder one",{"happiness":6,"legitimacy":-3},"The second letter was even more popular."]],
	["funny","A goose has taken the bridge, and will not discuss it.",{},{},["Pay the toll",{"food":-5,"happiness":4},"The goose is now, legally, an officer of the crown."],["Send the guard",{"happiness":7,"loyalty":-1},"The guard has asked not to talk about it."]],
	["funny","An apprentice tried to warm his beer by magic. It is still burning.",{},{"wood":-6},["Hire a wizard",{"gold":-15,"mana":10},"The fire is out. The beer is a frog."],["Charge admission",{"gold":12,"crimes":1},"People came from three valleys to toast bread on it."]],
	["funny","A tavern keeper says her son is the rightful king. He is four.",{"people":6},{},["Hold an audience",{"happiness":8,"legitimacy":2},"He abdicated in exchange for a biscuit."],["Make him a knight",{"loyalty":4,"Nobles":-4},"Sir Pudding guards the pantry. It is empty."]],
	["funny","All the left boots in the village are missing.",{"people":6},{},["Buy new ones",{"gold":-15,"happiness":6},"The next night, all the right ones went."],["Ask Dante",{"bond":6,"happiness":4},"He knows nothing. He has a very lumpy bed."]],
	["calm","A traveling player wants to put on a play about you.",{},{},["Fund it",{"gold":-15,"happiness":12,"legitimacy":3},"You were played by a tall man. Everybody was kind about it."],["Let him sing for supper",{"food":-3,"happiness":5},"He sang. They fed him so that he would stop."]],
	["calm","Swans have come back to the lake, for the first time in years.",{},{"happiness":4},["Declare a holiday",{"food":-5,"happiness":10,"Workers":5},"Nobody worked. The swans took no notice."],["Watch a while",{"happiness":3},"It was enough."]],
	["calm","A family at the road's end asks for shelter for the night.",{"people":4},{},["Take them in",{"food":-6,"loyalty":5,"legitimacy":2},"They left at dawn, and left the porch mended."],["Point them on",{"happiness":-3},"The porch light stayed on, a little late."]],
	["funny","A cow has been elected to the village council. The vote was close.",{"people":6},{},["Swear her in",{"happiness":9,"Nobles":-4},"She has attended every meeting, and ruined none of them."],["Ask for a recount",{"legitimacy":3,"happiness":-2},"The recount took a week. The cow won by more."]],
	["calm","An old mapmaker offers to trade her maps for a warm bed.",{"people":4},{},["Give her the good room",{"food":-6,"legitimacy":4,"gems":1},"The maps show your valley, drawn sixty years ago, with nine houses in it."],["Buy just the maps",{"gold":-15,"stardust":1},"Someone has drawn a small dog in the corner of every page."]],
	["hard","Crows have found the seed store.",{"built":"Farm"},{"food":-8},["Hire the children",{"gold":-10,"happiness":8,"Workers":4},"They are paid by the crow. The crows look frightened."],["Build a scarecrow",{"wood":-6,"happiness":2},"The crows sit on it. They seem to like the hat."]],
	["dark","A book in the library has begun to answer back.",{"built":"Library"},{},["Ask it something",{"stardust":2,"happiness":-3},"It knew the answer. It also knew who was asking."],["Close it",{"Clergy":5},"It is still muttering. The shelf has been moved to the cellar."]],
	["funny","The cat has been signing royal decrees.",{},{},["Honor them",{"happiness":8,"food":-4},"Fish is now legal tender on Fridays."],["Hide the ink",{"legitimacy":4},"The cat has hired a lawyer. It is also a cat."]],
	["court","A merchant wants to put your face on a cheese.",{"built":"Market"},{},["Allow it",{"gold":22,"Nobles":-5},"It is a strong cheese. People say there is a likeness."],["Never",{"legitimacy":4,"Merchants":-4},"He sells it anyway, as \"Portrait of Nobody\"."]],
	["dark","A door has appeared in the hill. It is locked from the other side.",{"people":6},{},["Knock",{"mana":15,"loyalty":-2},"Something knocked back, politely, and more times than you did."],["Leave it alone",{"happiness":2,"loyalty":2},"In the morning there was only grass, and a welcome mat."]],
	["hard","The bridge guards want hazard pay. The hazard is a goose.",{"people":6},{},["Pay them",{"gold":-15,"loyalty":6},"Morale is high. The goose has asked for a share."],["Inspect the goose",{"happiness":6,"loyalty":-2},"You have been bitten. It is, officially, a hazard."]],
	["calm","A griffin feather fell on the square, as long as a boat.",{},{},["Hang it in the hall",{"legitimacy":5,"happiness":5},"It moves when there is no wind. The guests love it."],["Sell it",{"gold":24,"happiness":-3},"The buyer was very tall, and left by the window."]],
	["calm","The children have dug up a tin box with a child's drawing inside.",{"people":6},{},["Ask Dante",{"bond":6,"happiness":4},"He lay down next to the box all afternoon."],["Put it in the museum",{"legitimacy":4},"There is no museum. There is now a shelf."]]]
const TOLD={"crimes":"crime","bond":"bond with Dante","health":"health","loyalty":"loyalty","happiness":"joy","legitimacy":"legitimacy"}
var mode := "Chronicler"
var event := "No active crisis."
var pending := false
var last_day := -1
var rng := RandomNumberGenerator.new()
func _init():
	rng.seed=827

## The full story behind the current event. Saves keep only its first line.
func card() -> Array:
	for q in CARDS+custom:
		if q[1]==event:
			return q
	return CARDS[0]

func fits(q:Array, town) -> bool:
	var need: Dictionary=q[2]
	return not (need.has("short") and town.food>=20) and not (need.has("built") and town.level(need.built)==0) and not (need.has("season") and town.season!=need.season) and town.people.size()>=need.get("people",1)

func choose(town) -> Array:
	if town.food<20:
		return CARDS[0]
	var weights: Dictionary=NARRATORS.get(mode,NARRATORS.Chronicler)[2]
	var pool: Array=[]
	for q in CARDS+custom:
		if weights.has(q[0]) and fits(q,town) and not q[2].has("short") and q[1]!=event:
			for i in weights[q[0]]:
				pool.append(q)
	return pool[rng.randi_range(0,pool.size()-1)] if pool else CARDS[2]

func advance(town,court,player=null):
	if town.day==last_day:
		return
	last_day=town.day
	if pending:
		court.state.legitimacy=maxi(0,court.state.legitimacy-1)
	elif rng.randf()<NARRATORS.get(mode,NARRATORS.Chronicler)[0]:
		var q:=choose(town)
		event=q[1]
		apply(q[3],town,court,player)
		pending=true
		town.record(event)

func apply(effect:Dictionary,town,court,player=null):
	for k in effect:
		var n: int=effect[k]
		match k:
			"food","wood","stone","gold": town.set(k,maxi(0,town.get(k)+n))
			"crimes": court.state.crimes=maxi(0,court.state.crimes+n)
			"legitimacy": court.state.legitimacy=clampi(court.state.legitimacy+n,0,100)
			"happiness","loyalty","health":
				for p in town.people:
					p[k]=clampi(p[k]+n,1 if k!="happiness" else 0,100)
			"bond":
				if player: player.bond=mini(100,player.bond+n)
			_:
				if court.state.factions.has(k): court.state.factions[k]=clampi(court.state.factions[k]+n,0,100)
				elif town.stock.has(k): town.stock[k]=maxi(0,town.stock[k]+n)

## "15 gold, 5 food" for what an answer costs; empty when it is free.
func price(i:int) -> String:
	var out: Array=[]
	var effect: Dictionary=card()[4+i][1]
	for k in effect:
		if effect[k]<0 and k in ["gold","food","wood","stone","herbs"]:
			out.append("%d %s"%[-effect[k],k])
	return ", ".join(out)

## Action is "Relief" for the first answer and "Ignore" for the second.
func resolve(action: String,town,court,player=null) -> bool:
	if not pending or not action in ["Relief","Ignore"]:
		return false
	var answer: Array=card()[4 if action=="Relief" else 5]
	for k in answer[1]:
		if answer[1][k]<0 and k in ["gold","food","wood","stone","herbs"] and (town.stock.herbs if k=="herbs" else town.get(k))< -answer[1][k]:
			return false
	apply(answer[1],town,court,player)
	town.record(answer[2])
	pending=false
	event="No active crisis."
	return true

## Sandbox packs contain plain text and bounded resource changes only.
var custom:Array=[]

func parse_pack(source:String) -> Array:
	if source.length()>32768: return []
	var data=JSON.parse_string(source)
	if not data is Dictionary or data.get("version")!=1 or not data.get("events") is Array: return []
	if data.events.size()>24: return []
	var used:={}
	for q in CARDS: used[q[1]]=true
	var result:=[]
	for entry in data.events:
		if not entry is Dictionary or entry.get("tone") not in ["hard","dark","court","calm","funny"]: return []
		if not clean(entry.get("story"),140) or used.has(entry.story): return []
		used[entry.story]=true
		if not entry.get("choices") is Array or entry.choices.size()!=2: return []
		var card_data:=[entry.tone,entry.story,{},{}]
		var free:=false
		for option in entry.choices:
			if not option is Dictionary or not clean(option.get("label"),24) or not clean(option.get("result"),120): return []
			if not option.get("effects") is Dictionary or option.effects.size()>4: return []
			var changes:={}
			var costs:=false
			for key in option.effects:
				if key not in ["gold","food","wood","stone","herbs","happiness","loyalty","health","legitimacy","bond"]: return []
				var n=option.effects[key]
				if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(n) or absf(n)>30 or int(n)!=n: return []
				if n<0 and key in ["gold","food","wood","stone","herbs"]: costs=true
				changes[key]=int(n)
			if not costs: free=true
			card_data.append([option.label,changes,option.result])
		if not free or card_data[4][0]==card_data[5][0]: return []
		result.append(card_data)
	return result

static func clean(value, limit:int) -> bool:
	if not value is String or value.strip_edges()=="" or value.length()>limit: return false
	for i in value.length():
		if value.unicode_at(i)<32 or value[i] in ["[","]"]: return false
	return true
