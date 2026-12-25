extends RefCounted
## Save objects are never deserialized. Only whitelisted state fields are restored.
const Campaign=preload("res://campaign.gd")
const VERSION=2
const FIELDS={
	"town":"people day hour gold food chronicle wood stone buildings projects stock businesses serial weather season departed unlimited",
	"heroes":"roster","realms":"realms land army last_day","court":"state","director":"mode event pending last_day",
	"quests":"quests last_day","combat":"enemy hp hero_index active log_line guard poison_turns burn_turns",
	"battle":"active fighters missiles kind enemy_realm result order time cooldown roll target marks morale terrain serial"}
var folder: String
var message := ""

func _init(base: String="user://"):
	folder=base

func path(slot: int) -> String:
	return folder.path_join("crown%d.sav"%slot)

func occupied(slot: int) -> bool:
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path(slot)+suffix):
			return true
	return false

func snapshot(c) -> Dictionary:
	var d:={"version":VERSION,"at":int(Time.get_unix_time_from_system()),"world":c.world,"player":c.player,
		"random":[c.town.rng.state,c.director.rng.state]}
	for group in FIELDS:
		d[group]={}
		for key in FIELDS[group].split(" "):
			d[group][key]=c.get(group).get(key)
	return d

func structure(d: Dictionary, defaults: Dictionary) -> bool:
	for k in defaults:
		if not d.has(k) or typeof(d[k])!=typeof(defaults[k]):
			return false
		if defaults[k] is Dictionary and not structure(d[k],defaults[k]):
			return false
	return true

func valid(d) -> bool:
	if not d is Dictionary or d.get("version")!=VERSION:
		return false
	var fresh=Campaign.new()
	if not structure(d,snapshot(fresh)) or d.random.size()!=2 or not d.random[0] is int or not d.random[1] is int:
		return false
	var t: Dictionary=d.town
	if (t.people.is_empty() and typeof(d.world.get("bare"))!=TYPE_BOOL) or t.people.size()>500 or t.day<0 or t.hour not in range(24):
		return false
	for p in t.people:
		if not p is Dictionary or not structure(p,fresh.town.people[0]) or p.friend<0 or p.friend>=t.people.size():
			return false
		for memory in p.memories:
			if not memory is String:
				return false
		for name in p.bonds:
			if not name is String or not p.bonds[name] is int:
				return false
		for key in ["partner","child"]:
			if p.has(key) and not p[key] is String:
				return false
	for key in t.stock:
		if not key is String or not t.stock[key] is int or t.stock[key]<0:
			return false
	for key in t.businesses:
		if key not in ["Mill","Forge","Bakery"] or not t.businesses[key] is Dictionary or not structure(t.businesses[key],{"cash":0,"profit":0,"workers":0,"status":""}):
			return false
	if mini(mini(t.gold,t.wood),mini(t.stone,t.food))<0 or d.realms.army<0 or d.realms.land<1 or d.player.level<1:
		return false
	if not d.player.pos.is_finite() or not d.player.dog.is_finite() or d.player.color not in range(4):
		return false
	for b in t.buildings:
		if not b in fresh.town.PLANS or not t.buildings[b] is int or t.buildings[b]<0 or t.buildings[b]>100:
			return false
	for project in t.projects:
		if not project is Dictionary or not structure(project,{"kind":"","remaining":0,"hours":0}) or not project.kind in fresh.town.PLANS or project.hours<=0:
			return false
	for line in t.chronicle:
		if not line is String:
			return false
	for h in d.heroes.roster:
		if not h is Dictionary or not structure(h,{"name":"","class":"","hp":0,"mana":0,"skills":[],"party":true,"wounds":0,"bond":0,"fate":"","bio":"","level":1,"xp":0,"weapon":"","points":0}) or h.level<1 or not h["class"] in fresh.heroes.CLASSES:
			return false
		for skill in h.skills:
			if not fresh.heroes.recognized(skill):
				return false
		if not h.get("trait","") is String or not h.get("tier",0) is int or not h.get("durability",100) is int:
			return false
	for q in d.quests.quests:
		if not q is Dictionary or not structure(q,{"title":"","resource":"","amount":0,"status":"","deadline":0,"reward":0}):
			return false
	for ancestor in d.court.state.line:
		if not ancestor is Dictionary or not structure(ancestor,{"name":"","spouse":"","day":0,"children":[],"house":""}):
			return false
	if d.world.has("dilemma"):
		var choice=d.world.dilemma
		if not choice is Dictionary or not structure(choice,{"name":"","offer":"","deny":"","detail":"","type":""}):
			return false
		if choice.type=="search" and not d.court.state.get("missing") is Dictionary:
			return false
		if choice.type=="claim" and not d.court.state.get("pretender") is String:
			return false
		if choice.type=="prophecy" and not choice.get("witness") is String:
			return false
	if d.world.has("pets") and not Campaign.Pets.valid(d.world.pets):
		return false
	if d.world.has("saga") and not Campaign.Saga.valid(d.world.saga): return false
	if d.world.has("loot") and not Campaign.Loot.valid(d.world.loot): return false
	if d.world.has("wonders") and not Campaign.Wonders.valid(d.world.wonders): return false
	if d.world.has("moments") and not Campaign.Moments.valid(d.world.moments): return false
	if d.world.has("kennel") and not Campaign.Kennel.valid(d.world.kennel): return false
	if d.world.has("tales") and not Campaign.Tales.valid(d.world.tales): return false
	if d.world.has("events_json"):
		if not d.world.events_json is String or fresh.director.parse_pack(d.world.events_json).is_empty(): return false
	if d.world.has("rules"):
		if not d.world.rules is Dictionary: return false
		for key in d.world.rules:
			if not d.world.rules[key] is bool: return false
	if d.world.has("trial") and not (d.world.trial is int and d.world.trial in [0,1,2]): return false
	for child in d.court.state.heirs+d.court.state.claims:
		if not child is Dictionary or not structure(child,{"name":"","age":0}):
			return false
	if d.realms.realms.size()!=3 or d.world.regions.size()!=20 or d.world.place not in range(20):
		return false
	fresh.realms.establish(fresh.town)
	for r in d.realms.realms:
		if not r is Dictionary or not structure(r,fresh.realms.realms[0]):
			return false
	for r in d.world.regions:
		if not r is Dictionary or not structure(r,{"title":"","biome":"","site":"","seen":true,"cleared":true,"x":0,"y":0,"depth":0,"enemy":0}) or not r.biome in fresh.BIOMES:
			return false
	if not d.world.mode in fresh.MODES or d.player.gear.size()!=2 or d.court.state.portrait not in [0,1]:
		return false
	for item in d.player.gear:
		if not item in fresh.GEAR:
			return false
	for unit in d.world.army:
		if unit not in fresh.UNITS or not d.world.army[unit] is int:
			return false
	if d.combat.active and (d.combat.hero_index not in range(d.heroes.roster.size()) or not d.combat.enemy in fresh.combat.MONSTERS):
		return false
	if d.battle.active and (d.battle.fighters.is_empty() or d.battle.enemy_realm>=3):
		return false
	fresh.battle.spawn(0,"",0,1,1,1,1,"")
	for f in d.battle.fighters:
		if not f is Dictionary or not structure(f,fresh.battle.fighters[0]) or f.side not in [0,1] or f.max<=0 or f.art not in range(48) or not f.at.is_finite():
			return false
		if f.has("rounds"):
			var turn=f.rounds
			if not turn is Dictionary or not structure(turn,{"number":1,"phase":"","auto":false,"speed":1,"action":"","target":-1}): return false
			if turn.number<1 or turn.phase not in ["Choose","Party","Enemy","Legacy"] or turn.speed not in [1,3]: return false
			if turn.has("pet_wait"):
				if not structure(turn,{"pet_wait":{},"ward":0.0,"sip":0.0}): return false
				if not is_finite(turn.ward) or not is_finite(turn.sip): return false
				for delay in turn.pet_wait.values():
					if not delay is float or not is_finite(delay): return false
		if (f.role=="hero" or (f.role=="ruler" and f.index>=0)) and f.index not in range(d.heroes.roster.size()):
			return false
	for mark in d.battle.marks:
		if not mark is Dictionary or not structure(mark,{"at":Vector2.ZERO,"amount":0,"life":0.0}):
			return false
	for m in d.battle.missiles:
		if not m is Dictionary or not structure(m,{"from":Vector2.ZERO,"to":0,"damage":0,"magic":true}):
			return false
	return true

func read(file: String) -> Dictionary:
	var f:=FileAccess.open(file,FileAccess.READ)
	if f==null or f.get_length()<37 or f.get_length()>8388608:
		return {}
	var digest:=f.get_buffer(32)
	var payload:=f.get_buffer(f.get_length()-32)
	var hash:=HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(payload)
	if hash.finish()!=digest:
		return {}
	var data=bytes_to_var(payload)
	return data if valid(data) else {}

func save(c, slot:int) -> bool:
	message="Save failed. Existing data was kept."
	if slot not in range(3) or ((c.protected or c.slot!=slot) and occupied(slot)):
		message="Protected slot. Save to a free slot."
		return false
	var dest:=path(slot)
	if (FileAccess.file_exists(dest) and read(dest).is_empty()) or (FileAccess.file_exists(dest+".bak") and read(dest+".bak").is_empty()):
		message="Unrecognized data. Save to a free slot."
		return false
	var temp:=dest+".tmp"
	if FileAccess.file_exists(temp):
		message="Unfinished save found. Use another slot."
		return false
	var payload:=var_to_bytes(snapshot(c))
	var digest:=HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(payload)
	var f:=FileAccess.open(temp,FileAccess.WRITE)
	if not f:
		return false
	f.store_buffer(digest.finish())
	f.store_buffer(payload)
	f.flush()
	f.close()
	if read(temp).is_empty():
		return false
	if FileAccess.file_exists(dest):
		if DirAccess.rename_absolute(dest,dest+".bak")!=OK:
			return false
	if DirAccess.rename_absolute(temp,dest)!=OK:
		return false
	c.slot=slot
	c.protected=false
	message="Saved to slot %d."%(slot+1)
	return true

func restore(slot:int, catch_up:=true):
	var file:=path(slot)
	for suffix in ["",".tmp",".bak"]:
		var d:=read(file+suffix)
		if d.is_empty():
			continue
		var c=Campaign.new()
		c.world=d.world
		if c.world.mode=="Sandbox" and c.world.get("events_json") is String:
			c.director.custom=c.director.parse_pack(c.world.events_json)
		c.player=d.player
		for group in FIELDS:
			for key in FIELDS[group].split(" "):
				var current=c.get(group).get(key)
				if current is Array:
					current.assign(d[group][key])
				else:
					c.get(group).set(key,d[group][key])
		c.town.bare=d.world.get("bare",false)==true
		c.town.farmstead=d.world.get("farmstead",false)==true and c.town.bare
		upgrade(c)
		c.town.rng.state=d.random[0]
		c.director.rng.state=d.random[1]
		c.slot=slot
		c.protected=suffix!="" or FileAccess.file_exists(file+".tmp") or (FileAccess.file_exists(file+".bak") and read(file+".bak").is_empty())
		var hours: int=c.offline(int(Time.get_unix_time_from_system())-d.at) if catch_up else 0
		message="Recovered copy. Save to a free slot." if c.protected else "Welcome back • %d hours passed"%hours
		return c
	message="Cannot read this save. Original files are untouched."
	return null

## Saves from before the town was seen from above.
func upgrade(c):
	c.combat.active=false          # the old turn-by-turn duels
	c.Pets.book(c)
	c.Estate.mend(c)
	c.town.walled=c.Wonders.done(c,"Great wall")
	for kind in c.Estate.st(c).wear:
		if c.Estate.wear(c,kind)>=97: c.town.shut[kind]=true
	if c.world.get("overhead",false):
		return
	c.world["overhead"]=true
	if c.world.place==0:
		c.player.pos=Vector2(1235,1010)
		c.player.dog=Vector2(1150,1030)
	c.rise()
	c.world.erase("risen")

func legacy_android() -> String:
	return ProjectSettings.globalize_path("user://").simplify_path().get_base_dir().path_join("shared_prefs/kingdom.xml")

func migrate_xml(file: String):
	var xml:=XMLParser.new()
	if xml.open(file)!=OK:
		return null
	var v:={}
	while true:
		var err:=xml.read()
		if err==ERR_FILE_EOF:
			break
		if err!=OK:
			return null
		if xml.get_node_type()==XMLParser.NODE_ELEMENT and xml.get_node_name() in ["long","int"]:
			var raw:=xml.get_named_attribute_value_safe("value")
			if not raw.is_valid_int() or raw.to_int()<0:
				return null
			v[xml.get_named_attribute_value_safe("name")]=raw.to_int()
	if not v.has_all(["gold","wood","food","stone","soldiers","territory","last"]) or v.territory<1:
		return null
	var c=Campaign.new()
	c.start(421,"Kingdom","Bram",0)
	c.town.buildings.clear()
	for i in 6:
		var level: int=v.get("level"+str(i),0)
		if level<1 or level>100:
			return null
		c.town.buildings[["Farm","Sawmill","Quarry","Mine","House","Castle"][i]]=level
	for k in ["gold","wood","stone","food"]:
		c.town.set(k,v[k])
	c.realms.army=v.soldiers
	c.world.army.Infantry=v.soldiers
	c.realms.land=v.territory
	c.town.record("Imported the old kingdom. The original ledger was preserved.")
	c.quests.quests.clear()
	c.quests.last_day=-1
	c.quests.advance(c.town,c.court)
	upgrade(c)
	return c

func migrate_v1():
	var c=Campaign.new()
	c.start(421,"Kingdom","Bram",0)
	c.town.buildings.clear()
	c.quests.quests.clear()
	c.quests.last_day=-1
	var d:=snapshot(c)
	for group in ["town","quests","heroes","realms","court","director"]:
		var file:=folder.path_join(group+"_v1.save")
		if not FileAccess.file_exists(file):
			if group=="town":
				return null
			continue
		var f:=FileAccess.open(file,FileAccess.READ)
		if not f or f.get_length()>1048576:
			return null
		var old=f.get_var(false)
		if group=="heroes" and old is Array:
			d.heroes.roster=old
		elif not old is Dictionary:
			return null
		elif group=="court":
			d.court.state.merge(old,true)
		else:
			for key in old:
				if key=="rng" and old[key] is int:
					d.random[int(group=="director")]=old[key]
				elif d[group].has(key):
					if typeof(d[group][key])!=typeof(old[key]):
						return null
					if old[key] is Dictionary:
						d[group][key].merge(old[key],true)
					else:
						d[group][key]=old[key]
	for p in d.town.people:
		if not p is Dictionary:
			return null
		c.town.settle(p)
	for h in d.heroes.roster:
		if not h is Dictionary:
			return null
		h.merge({"wounds":0,"fate":"Active","party":false,"bond":0,"bio":"Veteran of the old guard.","trait":"Loyal"})
	for p in d.town.projects:
		if not p is Dictionary or p.get("kind") not in c.town.PLANS:
			return null
		p["hours"]=c.town.PLANS[p.kind][3]
	for i in d.realms.realms.size():
		if i>=3 or not d.realms.realms[i] is Dictionary:
			return null
		d.realms.realms[i].merge(c.realms.realms[i])
	d.world.army.Infantry=d.realms.army
	if not valid(d):
		return null
	for group in FIELDS:
		for key in FIELDS[group].split(" "):
			var current=c.get(group).get(key)
			if current is Array:
				current.assign(d[group][key])
			else:
				c.get(group).set(key,d[group][key])
	c.town.rng.state=d.random[0]
	c.director.rng.state=d.random[1]
	upgrade(c)
	return c

func retire(slot:int) -> bool:
	var source:=path(slot)
	var dest:=folder.path_join("retired-%d-%d.sav"%[int(Time.get_unix_time_from_system()),slot])
	for suffix in ["",".tmp",".bak"]:
		if FileAccess.file_exists(dest+suffix):
			return false
	for suffix in [".tmp",".bak",""]:
		if FileAccess.file_exists(source+suffix) and DirAccess.rename_absolute(source+suffix,dest+suffix)!=OK:
			return false
	return true

func recover(file:String, slot:int) -> bool:
	if slot not in range(3) or occupied(slot) or not file.is_valid_filename():
		return false
	var source:=folder.path_join(file)
	for suffix in ["",".tmp",".bak"]:
		if not read(source+suffix).is_empty():
			return DirAccess.copy_absolute(source+suffix,path(slot))==OK
	return false

## Portable copies use the same bounded, checksummed format as the archive.
## Keep well below Android's clipboard transaction limit, including UTF-16.
const PREFIX="TK2-"
const MAX_COPY=300000

func copy_code(slot:int) -> String:
	if slot not in range(3): return ""
	for suffix in ["",".tmp",".bak"]:
		var source:String=path(slot)+suffix
		if read(source).is_empty(): continue
		var bytes:=FileAccess.get_file_as_bytes(source)
		if bytes.size()>MAX_COPY: return ""
		return PREFIX+Marshalls.raw_to_base64(bytes)
	return ""

func paste_code(code:String, slot:int) -> bool:
	if slot not in range(3) or occupied(slot): return false
	code=code.strip_edges()
	if not code.begins_with(PREFIX) or code.length()>400004: return false
	var bytes:=Marshalls.base64_to_raw(code.substr(PREFIX.length()))
	if bytes.size()<37 or bytes.size()>MAX_COPY: return false
	var temp:=path(slot)+".import"
	if FileAccess.file_exists(temp): return false
	var handle:=FileAccess.open(temp,FileAccess.WRITE)
	if not handle: return false
	handle.store_buffer(bytes)
	handle.close()
	if not read(temp).is_empty() and not occupied(slot):
		if DirAccess.rename_absolute(temp,path(slot))==OK: return true
	DirAccess.remove_absolute(temp)
	return false
