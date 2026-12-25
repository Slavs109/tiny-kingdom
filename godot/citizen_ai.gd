extends RefCounted
## Offline, deterministic utility AI. No network, model download, or additional save state.
## Conversations rank actual needs, knowledge, personality, relationships and remembered events.
const ROLES={
	"Baker":["How is the bakery?","flour","Bakery","The flour sacks are getting light; bread cannot bake itself.","Can the mill supply you?","Let's plan tomorrow's bread."],
	"Innkeeper":["News from the tavern?","leather","Tavern","Trade is slow today. A little bustle would do this place good.","Keep an ear out for travelers.","Make everyone feel welcome."],
	"Smith":["What are you forging?","ore","Forge","I need ore before I can put the hammer to work.","We'll look for more ore.","Keep the tools in good shape."],
	"Healer":["How are the patients?","herbs","Hospital","Herbs are running low. I ought to keep some in reserve.","Save herbs for the sick.","What can we do to help?"],
	"Merchant":["How is business?","gold","Market","Trade is quiet; a busy road beats an empty stall.","Look for better trading routes.","Watch the prices."],
	"Scholar":["Found anything interesting?","stardust","Library","I have ideas to investigate, but very little research material.","Share what you discover.","Keep notes for the next generation."],
	"Farmer":["How are the fields?","grain","Farm","The grain reserve is low. We need a good harvest.","Let's fill the granary.","Keep the crops healthy."],
	"Lumberjack":["How is the timber supply?","wood","Sawmill","The woodpile is looking thin.","We'll need timber for houses.","Leave the old trees standing."],
	"Miner":["What has the mine yielded?","iron","Mine","Our iron reserve is low. The next haul matters.","Bring back whatever is useful.","Don't take needless risks."],
	"Builder":["What needs building?","stone","House","We could use more building stone.","Let's prioritize safe homes.","Keep an eye on the foundations."],
	"Knight":["Are the defenses ready?","tools","Barracks","A guard needs more than a brave face. We are short on equipment.","Keep the villagers safe.","Stay ready for trouble."],
	"Wizard":["How is your research?","mana","Mage tower","Mana is running low. I should ration my spells.","Save your magic for emergencies.","Tell me what you learned."],
	"Settler":["Settling in all right?","food","House","I'm trying to find my place here.","Find a trade that suits you.","We have work worth doing."],
	"Child":["What are you learning?","food","School","I want to learn something new.","Show me what you know.","Keep practicing."]
}
const TRAIT_TOPICS={
	"Ambitious":["dream","work"],"Sarcastic":["gossip","work"],"Generous":["close","mood"],
	"Paranoid":["mood","gossip"],"Greedy":["work","favor"],"Curious":["work","dream"]
}
static func role(p:Dictionary) -> Array:
	return ROLES.get("Child" if p.age<16 else p.job,ROLES.Settler)

static func supplies(p:Dictionary,c) -> int:
	var key: String=role(p)[1]
	if key in ["wood","stone","food","gold"]: return int(c.town.get(key))
	return int(c.town.stock.get(key,0))

static func job_report(p:Dictionary,c) -> String:
	var r:=role(p)
	if p.age<16:
		if p.age<3: return "I like games. And naps!"
		if p.get("trade","")!="": return "I'm learning to be a %s. %s is teaching me."%[str(p.trade).to_lower(),str(p.get("master","my teacher")).split(" ")[0]]
		return "I'm %s today. I want to learn something new."%("studying" if c.town.level("School")>0 else "playing")
	if supplies(p,c)<5: return r[3]
	var activity: String=str(p.get("activity","Working")).to_lower()
	var place: String=r[2]
	if c.town.level(place)==0: return "I'm doing what I can without a %s. It would help to have one nearby."%place.to_lower()
	return "I'm %s today. Our %s has %d %s available, and my trade skill is %d."%[activity,place.to_lower(),supplies(p,c),r[1],p.skill]

static func work_question(p:Dictionary) -> String:
	return role(p)[0]

static func mood_question(p:Dictionary,key:String) -> String:
	match key:
		"hungry": return "Have you eaten today?"
		"sick": return "Are you feeling better?"
		"sad": return "What's weighing on you?"
		"happy": return "You look cheerful!"
		"tax": return "Are the taxes too high?"
		"war": return "Do you feel safe?"
		"feud": return "What happened with your neighbor?"
		"married": return "How is married life?"
	return "Are you enjoying the day?" if p.age<16 else ("You look tired. Need a rest?" if p.energy<35 else "How has your day been?")

## Only offer favors when a real need exists; otherwise leave the old direct action compatible.
static func request(p:Dictionary,c) -> Array:
	if p.age<16: return []
	if p.hunger>=55: return ["food",5,"I haven't had enough to eat. Could you spare five food?"]
	if p.wealth<6: return ["gold",8,"My savings are nearly gone. Eight gold would help me get back on my feet."]
	if p.job=="Builder" and c.town.stone<12: return ["stone",4,"We are short on building stone. Four stones would help with my work."]
	if p.job=="Lumberjack" and c.town.wood<12: return ["wood",6,"The woodpile is emptying. Could you spare six wood for my work?"]
	return []

static func add(out:Array,seen:Array,id:String,words:String,score:int) -> void:
	if not id in seen: out.append([score,words,id,""])

static func topics(p:Dictionary,c,seen:Array,mood:String,has_past:bool) -> Array:
	var out: Array=[]
	if has_past: out.append([200,"About what happened…","past",""])
	var urgent: bool=p.hunger>=55 or p.health<45 or p.happiness<35
	add(out,seen,"mood",mood_question(p,mood),160 if urgent else (72 if mood!="plain" else 28))
	add(out,seen,"work",work_question(p),94 if supplies(p,c)<5 else 70)
	if p.age<16:
		add(out,seen,"pet","Want to play with Dante?",76 if p.happiness<60 else 52)
	else:
		var f:=request(p,c)
		if not f.is_empty():
			add(out,seen,"favor","I heard you need "+str(f[0])+".",145 if p.hunger>=55 else 91)
		if p.trust>=45 and not p.memories.is_empty():
			add(out,seen,"memory","Do you remember what happened?",104)
		if p.trust>=50:
			var ambition: String=p.ambition
			var dream: String="What will you build next?"
			if ambition=="Join the guard": dream="Still hoping to join the guard?"
			elif ambition=="Build a family": dream="What do you want for your family?"
			add(out,seen,"dream",dream,66)
		if p.trust>=55 and (p.has("partner") or p.has("child") or not p.bonds.is_empty()):
			var name_: String=str(p.get("partner",p.get("child",""))).split(" ")[0]
			add(out,seen,"close","How is "+name_+"?" if name_!="" else "Who have you grown close to?",83)
		if c.town.people.size()>1:
			add(out,seen,"gossip","What have you heard at the tavern?" if p.job=="Innkeeper" else ("Any news from your customers?" if p.job=="Merchant" else "Anything unusual around town?"),78 if p.job in ["Innkeeper","Merchant","Knight"] else 35)
		if p.pet!="" and p.happiness<50: add(out,seen,"pet","Spend a minute with Dante?",58)
		var favored: Array=TRAIT_TOPICS.get(p.trait,[])
		for item in out:
			if item[2] in favored and item[0]<100: item[0]+=15
	out.sort_custom(func(a,b):return a[0]>b[0] or (a[0]==b[0] and str(a[2])<str(b[2])))
	var result: Array=[]
	for i in mini(out.size(),3):
		result.append([out[i][1],out[i][2],out[i][3]])
	return result

## Keep existing trade shifts; choose purposeful activities during available time.
static func leisure(p:Dictionary,t) -> String:
	if p.energy<36: return "Sleeping"
	if p.health<35: return "Recovering"
	if t.level("School")>0 and p.energy>=65 and p.skill<100 and (p.trait=="Curious" or p.ambition=="Master a trade") and (t.hour+absi(hash(p.name)))%3==0:
		return "Studying"
	return "Socializing"

## Choose a trade based on village need, ambition and stable individual preferences, not dice.
static func trade(p:Dictionary,t) -> String:
	if t.food<15: return "Farmer"
	var scores:= {"Farmer":maxi(0,45-t.food),"Miner":maxi(0,40-t.stone),"Lumberjack":maxi(0,50-t.wood),"Builder":t.projects.size()*12+maxi(0,t.people.size()-t.beds()+2)*8}
	if t.level("Barracks")>0 and p.ambition=="Join the guard": scores["Knight"]=40
	var best: String="Farmer"
	var best_score: int=-1
	for k in scores:
		var score: int=int(scores[k])+absi(hash(p.name+str(k)))%15
		if score>best_score:
			best_score=score
			best=k
	return best
