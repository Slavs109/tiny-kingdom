extends RefCounted
## The long story: a watchman, a toll-taker who learns, three embers, and a queen who was somebody else once.
## Everything it knows sits in world.saga, which older saves do not have. Scenes are shown by the book; nothing here draws.
const FOE="Corvin Vale"
const FULL={"day":-1,"done":[],"kind":0,"truth":0,"fights":0,"won":0,"lost":0,"scars":[],"learned":[],"fate":"","tries":0,"ending":"","after":"","queue":""}
const CHAPTERS=[["A crown of fire","Something burned beyond the eastern pass last night."],["The toll","A man in a red scarf is asking for things that are not his."],["Three embers","She gave her fire to wardens in the deep places. Bring three embers back."],
	["What the fire remembers","The embers show you things. None of them are lies."],["The road east","She is waiting at Ember Pass. Do not go alone."],["The morning after","The story is told. The kingdom is still yours."]]
## who: [name, picture]
const WHO={"hob":["Hob, the last watchman","f11"],"corvin":[FOE,"f45"],"queen":["The Cinder Queen","f19"],"maren":["Maren","f33"],"old":["Maren","f35"],"dante":["Dante","f2"],"":["",""]}
## What Corvin picks up from the way you fight: [what he says, what it means]
const LESSONS={"stars":["Stars again? I brought a wet cloak.","Shrugs off half of every star"],"combo":["One, two, spin. Everybody knows the spin.","Often catches the third blow"],
	"guard":["You raise that shield like a man swatting flies.","Waits before he strikes"],"dodge":["Roll all you like. I can walk faster than you roll.","Strikes twice"]}

const Tales=preload("res://tales.gd")
static func called(c, who:String) -> String:
	return Tales.called(c,who) if Tales.WHO.has(who) else WHO[who][0]
static func face(who:String) -> int:
	return int((Tales.WHO[who] if Tales.WHO.has(who) else WHO[who])[1].substr(1))

static func st(c) -> Dictionary:
	if not c.world.get("saga") is Dictionary: c.world["saga"]={}
	var s: Dictionary=c.world.saga
	for k in FULL:
		if not s.has(k) or typeof(s[k])!=typeof(FULL[k]): s[k]=FULL[k].duplicate() if FULL[k] is Array else FULL[k]
	return s

static func embers(c) -> int:
	var n:=0
	for i in range(1,20):
		if c.world.regions[i].cleared: n+=1
	return mini(3,n)

static func has(c, scene:String) -> bool:
	return scene in st(c).done

static func chapter(c) -> int:
	var s:=st(c)
	if s.ending!="": return 5
	if has(c,"corvin3"): return 4
	if has(c,"ember3"): return 3
	if has(c,"fight1"): return 2
	return 1 if has(c,"watchman") else 0

## What the road east asks for. Two of the four will do.
static func strength(c) -> Array:
	return [["f40","20 soldiers",c.realms.army,20],["f43","3 heroes",c.heroes.roster.filter(func(h):return h.fate=="Active").size(),3],
		["mheart","1 ally",c.realms.realms.filter(func(r):return r.pact=="Alliance").size(),1],["mstar","Level 8",c.player.level,8]]

static func ready(c) -> bool:
	return chapter(c)==4 and strength(c).filter(func(q):return q[2]>=q[3]).size()>=2

## The scene that wants to be told now, or "". The old story goes first; the neighbors fill the quiet days.
static func due(c) -> String:
	if c.town.bare or c.world.mode=="Observer" or c.battle.active: return ""
	if Tales.st(c).after!="": return Tales.due(c)
	var id:=main(c)
	return id if id!="" else Tales.due(c)

static func main(c) -> String:
	if c.town.bare or c.world.mode=="Observer" or c.battle.active or c.combat.active: return ""
	var s:=st(c)
	if s.after!="": return s.after
	if s.ending!="": return "" if has(c,"epilogue") else "epilogue"
	var rest: int=c.town.day-s.day
	var home: bool=c.world.place==0
	var day: bool=c.town.hour>=7 and c.town.hour<20
	var hearts:=embers(c)
	if not has(c,"watchman"): return "watchman" if home and day else ""
	if rest<1: return ""
	if not has(c,"toll"): return "toll" if home and day and rest>=2 else ""
	if not has(c,"fight1"): return "dog" if home and day and rest>=3 and c.player.hp>=80 else ""
	if hearts>=1 and not has(c,"ember1"): return "ember1"
	if has(c,"ember1") and not has(c,"fight2"): return "again" if home and day and rest>=3 and c.player.hp>=80 else ""
	if hearts>=2 and not has(c,"ember2"): return "ember2"
	if hearts>=3 and has(c,"ember2") and not has(c,"ember3"): return "ember3"
	if has(c,"ember3") and not has(c,"corvin3"): return "last" if home and day and rest>=2 and c.player.hp>=80 else ""
	return ""

## What the card at the top of the screen says about the story.
static func goal(c) -> String:
	if c.town.bare or c.world.mode=="Observer": return ""
	var s:=st(c)
	if s.ending!="" or not has(c,"fight1"): return Tales.goal(c)
	if ready(c): return "Walk to Ember Pass"
	if chapter(c)==4: return "Gather strength for the pass"
	if embers(c)<3: return "Find an ember   %d/3"%embers(c)
	return ""

static func boast(s:Dictionary) -> String:
	if s.learned.is_empty(): return "I have been practicing. You have been farming."
	return LESSONS[s.learned.back()][0]

## land, who stands there [who, where 0..1, how tall, which way], what is said [who, words], answers [label, what it does, reply who, reply]
static func scene(c, id:String) -> Dictionary:
	if id.begins_with("t_"): return Tales.scene(c,id)
	var s:=st(c)
	var me: String=c.court.state.name
	var town: String="Clover Hollow"
	var scar: String=s.scars.back() if s.scars else ""
	match id:
		"watchman": return {"land":"Grasslands","night":true,"fx":"ember","cast":[["me",0.34,0.62,1],["dante",0.23,0.34,1],["hob",0.64,0.62,-1]],
			"say":[["hob","You the one who put up that house? Good. Somebody should sleep in this valley."],["hob","I am Hob. I watched the eastern pass for the old kings. Then there were no old kings. Nobody told me to stop."],
				["hob","Last night I saw her again. A crown made of fire, going over the snow with nobody under it."],["me","The Cinder Queen."],["hob","She comes for crowns, %s. You have not got one yet. But people have started bowing at you, and that is how it begins."%me],["dante","(Dante is looking east. He is not growling. He is wagging.)"]],
			"answers":[["\"What does she want with crowns?\"",{"kind":1},"hob","Huh. Sixty years, and you are the first to ask what she wants. The others only asked how tall she was."],["\"Let her come.\"",{"morale":10},"hob","That is what the last one said. Nice fellow. Good hat."]]}
		"toll": return {"land":"Grasslands","cast":[["me",0.30,0.62,1],["dante",0.20,0.34,1],["corvin",0.68,0.66,-1]],
			"say":[["corvin","Lovely little place. Smells of bread. I do hate this part."],["corvin","%s. I collect for the Queen. Every roof between the sea and the snow pays for the fire."%FOE],["me","What fire?"],["corvin","The one that would like twenty gold."]],
			"answers":[["Pay him   •   20 gold",{"gold":-20,"kind":1},"corvin","Paid in full, and politely. I will have to sit down."],["Offer him supper   •   6 food",{"food":-6,"kind":2},"corvin","...Nobody has ever. Is that cornbread? This changes nothing. Pass the butter."],["\"Not one coin.\"",{"morale":8},"corvin","I will write down \"no\". She underlines those herself."]]}
		"dog": return {"land":"Grasslands","fx":"ember","cast":[["me",0.32,0.62,1],["dante",0.22,0.34,1],["corvin",0.66,0.66,-1]],
			"say":[["corvin","Me again. No coins today. She asked for one thing, and I have never heard her ask before."],["corvin","She wants the dog back."],["me","Back?"],["corvin","That was the word. I noticed it too."],["dante","(Dante sits down on your foot, very firmly.)"]],
			"answers":[["\"He stays with me.\"",{"fight":true},"corvin","I hoped you would say yes. I did not think you would. Mind the scarf."],["\"What do you mean, back?\"",{"fight":true,"kind":1},"corvin","I do not ask her questions. Perhaps you should. First, though, I have a job to do."]]}
		"won1": return {"land":"Grasslands","cast":[["me",0.32,0.62,1],["dante",0.23,0.34,1],["corvin",0.70,0.60,-1]],
			"say":[["corvin","Ow. All right. Ow."],["corvin","You fight like a person with a bakery to protect. I will remember that. I remember everything, it is a curse."],["hob","She has split her fire between three wardens, down in the deep places. While they hold it, nothing you do will reach her."],["hob","Clear a dungeon to its last chamber, and there will be an ember in it. Bring me three."]],"answers":[]}
		"lost1": return {"land":"Grasslands","cast":[["me",0.36,0.56,1],["dante",0.48,0.36,1],["corvin",0.72,0.68,-1]],
			"say":[["corvin","Stay down. Please. Now, dog, if you would just...  AH. He BIT me."],["dante","(Dante has a piece of red scarf. He is not giving it back.)"],["corvin","I will tell her he was not home. And I am taking some gold, or she will ask."],["hob","You are up? Good. She has split her fire between three wardens, in the deep places. Clear a dungeon to its last chamber and bring back the ember. We need three."]],"answers":[]}
		"ember1": return {"land":"Grasslands","fx":"ember","warm":true,"cast":[["maren",0.40,0.60,1],["dante",0.52,0.32,-1]],
			"say":[["","The ember is warm, like a hand. When you close your eyes, it shows you something."],["","A girl walks into an empty valley with a patched coat and a good stick. A puppy follows her. He has decided she is his."],["maren","Well, nobody lives here. We could. What do you think, Dante?"],["me","...Dante?"],["","She puts up one house. By spring there are nine. She calls the place %s."%town]],
			"answers":[["Tell Dante you saw her",{"bond":10},"dante","(He puts his head on your knee, and sighs like a very old dog.)"],["Say nothing yet",{},"dante","(He knows anyway. He always knows.)"]]}
		"again": return {"land":"Grasslands","cast":[["me",0.30,0.62,1],["dante",0.20,0.34,1],["corvin",0.68,0.68,-1]],
			"say":[["corvin","You took one of her fires. It snowed at the pass this morning. In %s."%c.town.season.to_lower()],["corvin",("You like my %s? People ask. I say I fell off a kingdom."%scar) if scar else "I thought about you all week. Mostly about how you lost."],["corvin",boast(s)]],
			"answers":[["\"What happens if the fire goes out?\"",{"fight":true,"kind":1},"corvin","You really do not know. ...No. Fight first. It is easier to talk with a split lip."],["Raise your weapon",{"fight":true},"corvin","No small talk! I respect it."]]}
		"won2": return {"land":"Grasslands","cast":[["me",0.32,0.62,1],["corvin",0.66,0.56,-1]],
			"say":[["corvin","Twice. That is a habit now."],["corvin","She found me in the snow when I was five. Did you know that? She is made of fire, and she carried me at arm's length for two days so I would not burn."],["corvin","Go on, hate her. But do it knowing that."]],"answers":[]}
		"lost2": return {"land":"Grasslands","cast":[["me",0.36,0.54,1],["corvin",0.68,0.68,-1]],
			"say":[["corvin","There. Stay out of the deep places. I am asking nicely, with a sword."],["corvin","She found me in the snow when I was five. She is made of fire, and she carried me at arm's length for two days so I would not burn. I will not let you put her out."]],"answers":[]}
		"ember2": return {"land":"Snowlands","fx":"snow","night":true,"cast":[["maren",0.44,0.62,1],["dante",0.32,0.34,1]],
			"say":[["","The second ember is hotter. It does not want to show you this."],["","The Long Winter. It came over the pass and did not stop. It walked. It ate the road, then the fields, then the names on the doors."],["maren","A fire that never goes out needs something that never should be burned. The old book says a crown will do."],["","She was the queen of nine houses. She took off her crown, and put it in the fire. And the winter stood still."],["maren","Oh. It is hungry already."]],"answers":[]}
		"ember3": return {"land":"Volcano","fx":"ember","warm":true,"cast":[["queen",0.62,0.86,-1],["dante",0.28,0.34,1]],
			"say":[["","The third ember does not show you anything at first. It only says a name, over and over. It is your dog's."],["","Sixty years. Every crown there was, one by one, into the fire, so that the winter would stay asleep behind the pass. The fire got into her a little more each time."],["queen","I set him down on the road, so that something of the valley would stay a puppy. I told him: wait for someone good. Then you may grow up."],["me","That is why he never grew. Until now."],["hob","So she is not coming to take the world. She is what has been holding the door shut. ...What do we tell people?"]],
			"answers":[["Tell the whole town the truth",{"truth":1,"kind":1},"hob","They went quiet. Then the baker asked what sort of bread she likes. I do love this place."],["Keep it between us",{"legitimacy":8},"hob","As you like. Secrets keep well in the cold. Nothing else does."]]}
		"last": return {"land":"Snowlands","fx":"snow","cast":[["me",0.32,0.62,1],["corvin",0.66,0.70,-1]],
			"say":[["corvin","Three. You have all three. Do you know what she is using to hold the pass now? Herself."],["corvin","I cannot let you walk up there and finish her. You understand that? It is not the toll this time."],["corvin",boast(s)]],
			"answers":[["\"Then come with me, and see what I do.\"",{"fight":true,"kind":1},"corvin","...Win, and I might."],["\"Out of my way, Corvin.\"",{"fight":true},"corvin","You used my name. That is worse, somehow."]]}
		"won3": return {"land":"Snowlands","fx":"snow","cast":[["me",0.36,0.62,1],["corvin",0.60,0.50,-1],["dante",0.48,0.34,1]],
			"say":[["corvin","That is it, then. I have nothing left to teach me."],["dante","(Dante walks over, and gives Corvin back his piece of scarf.)" if s.lost else "(Dante walks over and leans on him. Corvin does not know what to do with his hands.)"],["corvin","What happens now?"]],
			"answers":[["\"Stand up. You are with us now.\"",{"fate":"friend","kind":2},"corvin","Is there cornbread? ...I am only asking."],["\"Go home, Corvin.\"",{"fate":"free","kind":1},"corvin","I have not got one. But I will walk about a bit and look."],["\"Lock him up.\"",{"fate":"cell","legitimacy":10},"corvin","Fair. Is it a warm cell? I am asking for a queen."]]}
		"lost3": return {"land":"Snowlands","fx":"snow","cast":[["me",0.36,0.54,1],["corvin",0.66,0.68,-1]],
			"say":[["corvin","No. Not today. Go home and eat something."],["corvin","(He is out of breath. He is holding his side. He will not last much longer, and he knows it.)"]],"answers":[]}
		"pass": return {"land":"Blight","fx":"snow","night":true,"cast":[["me",0.26,0.52,1],["dante",0.17,0.30,1],["queen",0.70,0.98,-1]]+([["corvin",0.35,0.52,1]] if s.fate=="friend" else []),
			"say":[["queen","You carried my embers all this way. In your pockets? How brave. How stupid."],["queen","Do you hear it? Behind me. It has been walking on the spot for sixty years."]]+([["corvin","My lady. This one asked what you wanted. Nobody ever did."]] if s.fate=="friend" else [])+[["dante","(Dante takes one step forward. For the first time in his life, he is afraid of a person.)"],["queen","I have no face left to be sorry with. If you want to take my place, small king, show me you can stand in a fire."]],
			"answers":[["\"Then let us see.\"",{"queen":true},"queen","Good. Do not hold back. I cannot."]]}
		"queen_lost": return {"land":"Blight","fx":"snow","night":true,"cast":[["me",0.32,0.48,1],["queen",0.70,0.94,-1]],
			"say":[["queen","Not yet. Go down. Rest. I will hold it one more night."],["hob","She let you go. And her fire is lower than it was. Next time, watch the ground."]],"answers":[]}
		"queen_won":
			var share: bool=s.truth==1 and s.kind>=4
			return {"land":"Blight","fx":"both","night":true,"cast":[["me",0.30,0.56,1],["dante",0.50,0.36,1],["old",0.62,0.56,-1]]+([["corvin",0.76,0.56,-1]] if s.fate=="friend" else []),
			"say":[["","The fire goes out of her like a breath. There is a small old woman sitting in the snow, holding a crown."],["old","Dante? ...Look at you. You grew."],["dante","(He makes a sound you have never heard him make.)"],["old","You were good to him. Then you will have to choose, I am afraid. It is still behind me, and the crown is still hungry."]],
			"answers":[["Break the crown, and face the winter",{"ending":"break"},"old","All of us? With shovels? ...Oh, I should have thought of shovels."],["Put it on yourself",{"ending":"wear"},"old","It does not hurt at first. Take the dog off the road, dear. He has waited enough."],
				["Give every house a piece of the fire" if share else "There might be a third way...",{"ending":"share"} if share else {"locked":true},"old","In every hearth. A little each. It would never be hungry again. How long did it take you to think of that? No, do not tell me."]]}
		"epilogue": return epilogue(c)
	return {}

static func epilogue(c) -> Dictionary:
	var s:=st(c)
	var me: String=c.court.state.name
	var n: int=c.town.people.size()
	var say: Array=[]
	match s.ending:
		"break": say=[["","The Long Winter came down into the valley, as it always would have. It found %d people waiting, with shovels, soup, and every candle in the kingdom."%n],["","It stayed eleven days. Then, for the first time anybody knew of, it got tired."]]
		"wear": say=[["","There is a light at Ember Pass that does not go out. Travelers say it waves."],["","%s rules from there on most nights, and comes down for festivals. The snow does not follow. The chair is a little scorched."%me]]
		"share": say=[["","They carried it down in lanterns, in pots, in one very careful boot. Every hearth in Clover Hollow took a little."],["","No fire has gone out there since. The winter comes to the edge of the light each year, and looks in, and goes away again."]]
	say.append(["hob",{"friend":"Corvin still collects. Mostly recipes. He sleeps by the oven and denies it.","free":"A postcard came from Corvin. It says \"found one\". There is a drawing of a very small house.","cell":"Corvin's door has been unlocked since spring. He says the light is good in there."}.get(s.fate,"Nobody has seen Corvin.")])
	var spouse: String=c.court.state.spouse
	say.append(["",("%s and %s grew used to being stared at. "%[me,spouse] if spouse!="" else "%s was asked, often, about marriage, and learned to say \"look, a goose\". "%me)+("There were %d small boots by the palace door."%(c.court.state.heirs.size()*2) if c.court.state.heirs else "The palace was quiet, apart from the dog.")])
	say.append(["old","I have a room over the bakery. The bread is terrible. I have never been so happy."] if s.ending!="wear" else ["old","I am told I may sit in the garden all day. I have been cold on one side for sixty years. It is lovely to be bored."])
	say.append(["","And Dante, who had been told to wait for somebody good, had stopped waiting a long time ago."])
	say.append(["","THE END.   And in the morning, somebody had to feed the chickens."])
	return {"land":"Grasslands","fx":"ember" if s.ending!="break" else "snow","cast":[["me",0.38,0.62,1],["dante",0.50,0.36,1],["old",0.62,0.56,-1],["hob",0.76,0.58,-1]]+([["corvin",0.24,0.60,1]] if s.fate=="friend" else []),"say":say,"answers":[]}

static func affords(c, what:Dictionary) -> bool:
	return not what.get("locked",false) and c.town.gold+what.get("gold",0)>=0 and c.town.food+what.get("food",0)>=0 and c.town.wood+what.get("wood",0)>=0

static func missing(c, id:="") -> String:
	if id.begins_with("t_"): return "He would have to be here, and to be sorry."
	var s:=st(c)
	return "The town never knew who she was." if s.truth==0 else "It would have taken a gentler road to think of it."

## The scene is over. Returns "fight" or "queen" when steel comes next.
static func close(c, id:String, answer:Dictionary={}) -> String:
	if id.begins_with("t_"): return Tales.close(c,id,answer)
	var s:=st(c)
	if s.after==id: s.after=""
	s.day=c.town.day
	if not id in s.done: s.done.append(id)
	for k in answer:
		match k:
			"gold","food": c.town.set(k,maxi(0,c.town.get(k)+answer[k]))
			"kind","truth": s[k]+=answer[k]
			"morale": c.world.morale=mini(100,c.world.morale+answer[k])
			"bond": c.player.bond=mini(100,c.player.bond+answer[k])
			"legitimacy": c.court.state.legitimacy=mini(100,c.court.state.legitimacy+answer[k])
			"fate": befriend(c,answer[k])
			"ending": finish(c,answer[k])
	match id:
		"dog": s.queue="fight1"
		"again": s.queue="fight2"
		"last": s.queue="corvin3"
		"won3": s.done.append("corvin3")
		"epilogue": c.town.record("The story of the Cinder Queen was read aloud, start to finish. Nobody coughed.")
	return "queen" if answer.has("queen") else ("fight" if answer.has("fight") else "")

static func befriend(c, fate:String):
	var s:=st(c)
	s.fate=fate
	if fate=="friend":
		var room: bool=c.heroes.roster.filter(func(h):return h.party and h.fate=="Active").size()<3
		var h: Dictionary={"name":FOE,"class":"Rogue","hp":100,"mana":50,"skills":["Stealth"],"party":room,"wounds":0,"bond":30,"fate":"Active","bio":"Collected tolls for a queen. Stayed for the cornbread.","trait":"Sarcastic","level":5,"xp":0,"weapon":"Forged blade","tier":2,"durability":100,"points":1}
		c.heroes.roster.append(h)
		c.town.record("Corvin Vale laid his sword on the table, and asked what was for supper.")
	else: c.town.record("Corvin Vale "+("walked away, and nobody stopped him." if fate=="free" else "was given the warmest cell in the keep."))

static func finish(c, how:String):
	var s:=st(c)
	s.ending=how
	c.gain(150)
	for p in c.town.people:
		p.happiness=mini(100,p.happiness+25)
		p.loyalty=mini(100,p.loyalty+20)
	c.court.state.legitimacy=mini(100,c.court.state.legitimacy+20)
	match how:
		"break":
			for r in c.realms.realms: r.relation=mini(100,r.relation+30)
		"wear": c.player.points+=2
	c.world.legends.append({"break":"%s broke the last crown, and a whole valley shoveled out the Long Winter.","wear":"%s wears the crown of fire, and keeps the pass.","share":"%s gave the fire to every hearth in the valley."}[how]%c.court.state.name)
	c.town.record(c.world.legends.back())

## ---- fights that belong to the story

## Corvin as he is by now.
static func challenger(c) -> Array:
	var s:=st(c)
	var n: int=s.fights
	return [roundi((320+105*n)*(1.0-0.10*mini(4,s.tries))),11+3*n]

static func fought(c, mission:String, won:bool, habit:Dictionary):
	var s:=st(c)
	if mission=="Ember":
		s.after="queen_won" if won else "queen_lost"
		if not won: s.tries+=1
		return
	var n: int=mini(2,s.fights)
	if won:
		s.won+=1
		s.scars.append(["scar over the eye","notch in my ear","broken tooth"][mini(2,s.scars.size())])
	else:
		s.lost+=1
		c.town.gold-=mini(60,c.town.gold/4)
	# He goes home and thinks about whatever you did most.
	var best:=""
	for k in habit:
		if LESSONS.has(k) and not k in s.learned and habit[k]>=2 and (best=="" or habit[k]>habit[best]): best=k
	if best!="": s.learned.append(best)
	if n==2 and not won:
		s.tries+=1
		s.done.erase("last")
	else:
		s.fights+=1
		if n==2: s.tries=0
		if s.queue!="" and s.queue!="corvin3": s.done.append(s.queue)
	s.queue=""
	s.after=("won%d" if won else "lost%d")%(n+1)

## The far corner of the map becomes the place it always was.
static func open_pass(c):
	var r: Dictionary=c.world.regions[19]
	r.title="Ember Pass"
	r.biome="Blight"
	r.seen=true
	c.world.place=19
	c.player.pos=Vector2(330,540)
	c.player.dog=Vector2(260,556)
	c.player.hp=120

static func valid(s) -> bool:
	if not s is Dictionary: return false
	for k in s:
		if not FULL.has(k) or typeof(s[k])!=typeof(FULL[k]): return false
		if s[k] is Array and s[k].any(func(q):return not q is String): return false
	for l in s.get("learned",[]):
		if not LESSONS.has(l): return false
	return true

## Start a separate timeline. Never share live state with the finished save.
static func next_reign(old, fresh, heir:int, weapon:String, trial:int) -> bool:
	if st(old).ending not in ["break","share","wear"] or old.battle.active or old.combat.active: return false
	if fresh==old or fresh.slot!=-1 or trial not in range(3): return false
	var house:Dictionary=old.court.state
	if heir< -1 or heir>=house.heirs.size(): return false
	if weapon!="" and (not weapon in old.player.items or not weapon in preload("res://loot.gd").WEAPONS): return false
	var ruler:Dictionary=house if heir==-1 else house.heirs[heir]
	fresh.start(int(old.world.seed)+1,"Kingdom",ruler.name,ruler.portrait)
	fresh.world["trial"]=trial
	fresh.court.state.house=house.house
	fresh.court.state.trait=ruler.trait
	fresh.court.state.generation=house.generation+1
	fresh.world["legacy"]={"from":house.name,"ending":st(old).ending,"weapon":weapon}
	if weapon!="":
		fresh.player.items.append(weapon)
		fresh.player.gear[0]=weapon
		fresh.town.record("%s inherited %s from %s."%[ruler.name,weapon,house.name])
	return true
