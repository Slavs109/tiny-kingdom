extends RefCounted
## Local self-governing village AI. Bounded daily decisions, no random spending or network.
const Estate=preload("res://estate.gd")
const BASIC_JOBS=["Farmer","Lumberjack","Miner","Builder"]
const SPECIAL={"Bakery":"Baker","Tavern":"Innkeeper","Forge":"Smith","Hospital":"Healer","Market":"Merchant","Library":"Scholar","Barracks":"Knight","Mage tower":"Wizard"}

static func enabled(c) -> bool:
	return c.world.get("village_autonomy",c.world.mode=="Kingdom")==true and c.world.mode!="Observer"

static func note(c,words:String) -> void:
	c.world["village_decision"]=words
	c.town.record("Village council: "+words)

static func staffing(c) -> int:
	var t=c.town
	var count: Dictionary={}
	var adults: int=0
	for p in t.people:
		if p.age>=16 and p.age<64:
			adults+=1
			count[p.job]=int(count.get(p.job,0))+1
	var target: Dictionary={
		"Farmer":mini(maxi(1,ceili(adults/4.0)),maxi(1,ceili(t.people.size()/6.0)+(1 if t.food<t.people.size()*3 else 0))),
		"Lumberjack":1+int(t.wood<30 and adults>=10),
		"Miner":1+int(t.stone<25 and adults>=10),
		"Builder":1 if not t.projects.is_empty() or adults>=8 else 0}
	for kind in SPECIAL:
		if t.level(kind)>0: target[SPECIAL[kind]]=1
	var changed:=0
	# No more than two apprentices or workers reassigned each day, never take a ruler appointment.
	for step in 2:
		var best: Dictionary={}
		var best_job: String=""
		var best_score: int=-1
		for job in target:
			var deficit: int=int(target[job])-int(count.get(job,0))
			if deficit<=0: continue
			for p in t.people:
				if p.age<16 or p.age>=64 or p.health<35 or p.get("appointed",false) or p.job==job: continue
				# Preserve trained workers and do not steal the last worker in a required trade.
				if p.job not in ["Settler","Child"] and int(count.get(p.job,0))<=int(target.get(p.job,1)): continue
				var value: int=100+deficit*15-p.skill/3
				if p.job=="Settler": value+=90
				if job=="Farmer" and t.food<t.people.size()*3: value+=80
				if job=="Lumberjack" and t.wood<30: value+=40
				if job=="Miner" and t.stone<25: value+=40
				if p.ambition=="Join the guard" and job=="Knight": value+=25
				if p.trait=="Curious" and job in ["Scholar","Wizard","Healer"]: value+=20
				if p.trait=="Ambitious" and job=="Builder": value+=20
				value+=absi(hash(p.name+job))%9
				if value>best_score:
					best_score=value
					best=p
					best_job=job
		if best.is_empty(): break
		var old: String=best.job
		count[old]=maxi(0,int(count.get(old,0))-1)
		count[best_job]=int(count.get(best_job,0))+1
		best.job=best_job
		best.skill=maxi(1,best.skill/2)
		t.remember(best,"chose a new trade as "+best_job.to_lower()+" because the village needed it.")
		changed+=1
	return changed

static func affordable(t,kind:String) -> bool:
	var price: Array=t.price(kind)
	# Keep an emergency reserve and leave capacity for manual projects.
	return t.wood-price[0]>=15 and t.stone-price[1]>=10 and t.gold-price[2]>=20

static func building(c) -> String:
	var t=c.town
	if not t.projects.is_empty(): return "" # don't compete with a ruler's existing order
	var priorities: Array=[]
	var pop: int=t.people.size()
	if t.beds()-pop<=2 and t.beds()<500: priorities.append("House")
	if t.food<pop*4 and t.level("Farm")<maxi(2,ceili(pop/6.0)): priorities.append("Farm")
	if t.level("Sawmill")==0 or (t.wood<45 and t.level("Sawmill")<3): priorities.append("Sawmill")
	if t.level("Quarry")==0 or (t.stone<40 and t.level("Quarry")<3): priorities.append("Quarry")
	if t.level("Market")==0 or (t.gold<70 and t.level("Market")<3): priorities.append("Market")
	if t.people.any(func(p):return p.health<45) and t.level("Hospital")==0: priorities.append("Hospital")
	if pop>=10 and t.level("School")==0: priorities.append("School")
	if pop>=8 and t.level("Bakery")==0: priorities.append("Bakery")
	if pop>=12 and t.level("Warehouse")==0: priorities.append("Warehouse")
	if pop>=14 and t.level("Mine")==0: priorities.append("Mine")
	if pop>=16 and t.level("Forge")==0: priorities.append("Forge")
	if pop>=20 and t.level("Library")==0: priorities.append("Library")
	if pop>=24 and t.level("Barracks")==0: priorities.append("Barracks")
	for kind in priorities:
		if affordable(t,kind) and t.construct(kind): return kind
	return ""

static func daily(c) -> void:
	var t=c.town
	if not enabled(c) or t.bare or t.people.size()<6: return
	if int(c.world.get("village_last_day",-1))==t.day: return
	c.world["village_last_day"]=t.day
	var jobs:=staffing(c)
	var details: Array[String]=[]
	if jobs>0: details.append("%d residents took needed jobs"%jobs)
	# Relief food cannot empty the treasury.
	if t.food<t.people.size() and t.gold>=20+t.food_price()*5 and t.buy_food():
		details.append("bought emergency food")
	# Maintain one damaged workplace before commissioning expansion.
	var repaired: String=""
	for kind in t.buildings:
		if t.level(kind)==0 or Estate.wear(c,kind)<60: continue
		var cost:=Estate.repair_cost(c,kind)
		if t.wood-cost[0]>=15 and t.stone-cost[1]>=10 and Estate.repair(c,kind):
			repaired=kind
			details.append("repaired the "+kind.to_lower())
			break
	if repaired=="":
		var plan:=building(c)
		if plan!="": details.append("commissioned "+plan)
	if details.is_empty(): c.world["village_decision"]="The villagers are working and saving for their next improvement."
	else: note(c,"; ".join(details)+".")
