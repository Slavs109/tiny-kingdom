extends RefCounted
## Courting, from a first shy word to a wedding and a family. Grown-ups only, on both sides. Everything is kept in the
## optional world.love: who, how far along, how many hearts with whom, and what has been found out about them.
const GIFTS={"flowers":["A bunch of wildflowers","gold",4],"bread":["A warm honey loaf","food",6],"book":["A book of stories","gold",14],"gems":["A polished gem","gem",1]}
const PLACES={"river":"Walk along the shore","fire":"Supper by the fire","stars":"Watch the stars","dance":"Dance at the tavern"}
const TONES={"Ambitious":"bold","Sarcastic":"playful","Generous":"sweet","Paranoid":"sweet","Greedy":"playful","Curious":"bold"}
const WORDS={"sweet":["The day's better when you're in it.","I saved you the good chair.","You make this valley feel like home."],"playful":["Dante likes you more than me. I understand him.","Careful, I might build you a bridge.","You've got flour on your nose. Don't you dare fix it."],
	"bold":["I came the long way round, just to pass your door.","I'd rather lose the crown than miss this.","Dance with me. No music. Now."]}
const LIKED={"sweet":["Oh. Oh, that's gone straight to my knees.","Say that again when I'm sitting down."],"playful":["Ha! You're trouble. Stay a while.","I'm laughing. I'm also blushing. It's a mess."],"bold":["Well. I had a clever answer a moment ago.","You don't waste time, do you? Don't start now."]}
const MILD=["That's kind of you.","You say that to all the bakers.","Hm. I'll think about that later, when you can't see my face."]
const FLAT=["I never know what to do with words like that.","That wasn't your best one. Try me tomorrow."]
const TALK={"river":["The water never says the same thing twice.",["Neither do you.","playful"],["I could listen to it all night. With you.","sweet"],["Race you to the last palm. Loser gets kissed.","bold"]],
	"fire":["When I was small I thought sparks turned into stars.",["I still think so.","sweet"],["That explains the hole in my sleeve.","playful"],["One of them landed right here, next to me.","bold"]],
	"stars":["That one's crooked. I like it best.",["Then it's yours. I'm the ruler, I can do that.","bold"],["It suits you.","playful"],["I'll remember which one.","sweet"]],
	"dance":["I should warn you, I only know one dance.",["Then we'll do it all night.","sweet"],["Is it the one with the falling over?","playful"],["Closer. That's how it goes.","bold"]]}
const DAYS_TO_WED:=2

static func fresh(gen:int) -> Dictionary:
	return {"gen":gen,"with":"","stage":"","since":0,"hearts":{},"seen":{},"kiss":-1,"day":-1}

static func valid(d) -> bool:
	if not d is Dictionary: return false
	var f:=fresh(1)
	for k in f:
		if not d.has(k) or typeof(d[k])!=typeof(f[k]): return false
	for n in d.hearts:
		if not n is String or not d.hearts[n] is int: return false
	for n in d.seen:
		if not n is String or not d.seen[n] is Dictionary: return false
	return d.stage in ["","sweetheart","betrothed","married"]

## The state of the ruler's heart. A new ruler starts afresh.
static func st(c) -> Dictionary:
	var gen: int=c.court.state.generation
	if not valid(c.world.get("love")) or c.world.love.gen!=gen:
		for p in c.town.people: p.erase("courting")
		c.world["love"]=fresh(gen)
	return c.world.love

static func taste(p:Dictionary) -> Dictionary:
	var h:=absi(hash(str(p.name)+"heart"))
	return {"gift":GIFTS.keys()[h%4],"place":PLACES.keys()[(h/7)%4],"tone":TONES.get(p.trait,"sweet")}

static func note(p:Dictionary, c) -> Dictionary:
	var s:=st(c)
	if not s.seen.has(p.name): s.seen[p.name]={}
	return s.seen[p.name]

static func hearts(p:Dictionary, c) -> int:
	return st(c).hearts.get(p.name,0)

static func with_me(p:Dictionary, c) -> bool:
	return st(c).with==p.name

## Why not, or nothing if there is no reason. Children and minors never reach the first question.
static func bar(p:Dictionary, c) -> String:
	if p.age<18 or c.court.state.age<18 or c.world.mode=="Observer": return "never"
	if with_me(p,c): return ""
	if p.has("partner"): return "taken"
	if absi(int(p.age)-int(c.court.state.age))>18: return "years"
	if c.court.state.spouse!="" or st(c).stage in ["betrothed","married"]: return "promised"
	if st(c).seen.get(p.name,{}).get("friend",false): return "friend"
	return ""

static func shy(p:Dictionary) -> bool:       # some people only ever want a friend, and that is that
	return absi(hash(str(p.name)+"friend"))%7==0

static func can_court(p:Dictionary, c) -> bool:
	return bar(p,c)=="" and (p.trust>=45 or with_me(p,c))

static func stir(p:Dictionary, c, by:int) -> int:
	var s:=st(c)
	var before: int=s.hearts.get(p.name,0)
	s.hearts[p.name]=clampi(before+by,0,100)
	s.seen[p.name]=note(p,c)
	s.seen[p.name]["met"]=c.town.day
	if by>0: p.happiness=mini(100,p.happiness+2)
	# Word gets around.
	if by>0 and s.with!="" and s.with!=p.name:
		s.hearts[s.with]=maxi(0,s.hearts.get(s.with,0)-12)
		c.town.record(s.with+" heard who you were talking to, and slammed a door.")
	return s.hearts[p.name]-before

static func once(p:Dictionary, c, what:String) -> bool:
	return note(p,c).get(what,-1)!=c.town.day

static func stage_name(p:Dictionary, c) -> String:
	if with_me(p,c): return {"sweetheart":"Your sweetheart","betrothed":"Your betrothed","married":"Your spouse"}.get(st(c).stage,"")
	var h:=hearts(p,c)
	return "" if h==0 else ("A spark" if h<25 else ("Fond of you" if h<50 else "In love"))

## What can be said tonight: [words, id, tone].
static func options(p:Dictionary, c) -> Array:
	var s:=st(c)
	var h:=hearts(p,c)
	var mine:=with_me(p,c)
	var out:=[]
	if mine and s.stage!="sweetheart" and s.stage!="": 
		if once(p,c,"kiss"): out.append(["Give a kiss","love:kiss","kind"])
	elif once(p,c,"flirt"):
		for tone in ["sweet","playful","bold"]:
			out.append([WORDS[tone][(c.town.day+absi(hash(p.name)))%3],"love:say:"+tone,{"sweet":"kind","playful":"joke","bold":"firm"}[tone]])
	if once(p,c,"gift"): out.append(["Give a present","love:gifts",""])
	if h>=20 and once(p,c,"date"): out.append(["Ask them out","love:places",""])
	if not mine and h>=50 and s.with=="": out.append(["Will you be my sweetheart?","love:ask","kind"])
	if mine and s.stage=="sweetheart" and h>=75 and c.town.day-s.since>=DAYS_TO_WED: out.append(["Will you marry me? (ring: 1 gem, 30 gold)","love:ring","kind"])
	if mine and s.stage=="betrothed": out.append(["Let's hold the wedding. (20 food)","love:wed","kind"])
	if mine and s.stage=="married" and h>=60 and c.town.day-s.since>=3 and c.court.state.heirs.size()<4 and once(p,c,"child"): out.append(["Shall we have a child?","love:child","kind"])
	if mine and s.stage!="married": out.append(["I think we should be friends.","love:end","firm"])
	return out

static func gifts(p:Dictionary, c) -> Array:
	var out:=[]
	for g in GIFTS:
		var d: Array=GIFTS[g]
		out.append(["%s (%d %s)%s"%[d[0],d[2],d[1],"  ♥" if note(p,c).get("likes_gift",false) and taste(p).gift==g else ""],"love:gift:"+g,"kind"])
	return out

static func places(p:Dictionary, c) -> Array:
	var out:=[]
	for g in PLACES:
		if g=="dance" and c.town.level("Tavern")==0: continue
		out.append([PLACES[g]+("  ♥" if note(p,c).get("likes_place",false) and taste(p).place==g else ""),"love:date:"+g,"kind"])
	return out

static func greeting(p:Dictionary, c) -> String:
	if not with_me(p,c): return ""
	var day: int=c.town.day
	match st(c).stage:
		"married": return ["There you are. Dante told me you'd be late.","I kept your supper warm. I ate the crust.","Come here. You've got a leaf in your hair."][day%3]
		"betrothed": return ["I've told everyone. Twice.","I keep looking at the ring and walking into things."][day%2]
	return ["I was hoping it was you.","Say something nice. I've had a day.","I saw a cloud shaped like you. It was a very handsome cloud."][day%3]

## Does what was chosen. Returns {say, hearts, scene}.
static func does(id:String, p:Dictionary, c) -> Dictionary:
	var s:=st(c)
	var part:=id.split(":")
	var n:=note(p,c)
	var like:=taste(p)
	var turn: int=c.town.day+absi(hash(p.name))
	match part[1]:
		"say":
			if not once(p,c,"flirt"): return {"say":MILD[turn%3]}
			n["flirt"]=c.town.day
			if shy(p) and not with_me(p,c):
				n["friend"]=true
				p.trust=mini(100,p.trust+6)
				return {"say":"I like you. Not like that, but I do. Friends? Friends. Good. Stay for supper."}
			var tone:=part[2]
			if tone==like.tone: return {"say":LIKED[tone][turn%2],"hearts":stir(p,c,9)}
			var flat:=(turn+tone.length())%3==0
			return {"say":FLAT[turn%2] if flat else MILD[turn%3],"hearts":stir(p,c,2 if flat else 5)}
		"gift":
			var g: Array=GIFTS[part[2]]
			if not pay(c,g[1],g[2]): return {"say":"You were going to give me something, weren't you? It's all right. I saw you count your coins."}
			n["gift"]=c.town.day
			c.town.remember(p,"was given "+g[0].to_lower()+" by you.")
			if part[2]==like.gift:
				n["likes_gift"]=true
				return {"say":{"flowers":"Wildflowers! Nobody ever picks the wild ones.","bread":"Honey loaf? You asked my mother, didn't you.","book":"A whole book. I'm going to need you to leave. I'm reading.","gems":"It's like holding a bit of evening."}[part[2]],"hearts":stir(p,c,14),"item":part[2]}
			return {"say":"For me? That's very sweet of you.","hearts":stir(p,c,6),"item":part[2]}
		"date":
			n["date"]=c.town.day
			return {"scene":part[2]}
		"ask":
			if s.with!="": return {"say":"Aren't you spoken for?"}
			s.with=p.name
			s.stage="sweetheart"
			s.since=c.town.day
			p["courting"]=true
			c.town.record("You and %s are walking out together."%p.name)
			return {"say":"Yes. I thought you'd never ask. I nearly asked you. I had a speech.","hearts":stir(p,c,8),"cheer":"Sweethearts!"}
		"ring":
			if c.town.stock.gems<1 or c.town.gold<30: return {"say":"Ask me again when you've got both knees and a ring. I'm not going anywhere."}
			c.town.stock.gems-=1
			c.town.gold-=30
			s.stage="betrothed"
			s.since=c.town.day
			c.town.record("%s said yes."%p.name)
			stir(p,c,10)
			return {"scene":"proposal"}
		"wed":
			if c.town.food<20: return {"say":"We can't feed the guests on love. Twenty food, and I'll wear the good shoes."}
			c.town.food-=20
			s.stage="married"
			s.since=c.town.day
			c.court.state.spouse=p.name
			c.court.state.legitimacy=mini(100,c.court.state.legitimacy+6)
			for q in c.town.people:
				q.happiness=mini(100,q.happiness+15)
				q.loyalty=mini(100,q.loyalty+4)
			c.town.record("The whole valley danced at the wedding of %s and %s."%[c.court.state.name,p.name])
			stir(p,c,20)
			return {"scene":"wedding"}
		"kiss":
			n["kiss"]=c.town.day
			c.player.hp=mini(120,c.player.hp+30)
			return {"say":"Mm. Go on, the valley won't run itself.","hearts":stir(p,c,4),"embrace":true}
		"child":
			n["child"]=c.town.day
			c.town.gold+=20
			if not c.court.act("Welcome heir",c.town): 
				c.town.gold-=20
				return {"say":"One day. Let's get the roof right first."}
			stir(p,c,6)
			return {"say":"Look at that. Ten fingers, and already bossing the dog about.","cheer":"Welcome, "+c.court.state.heirs[-1].name+"!","embrace":true}
		"end":
			var line: String="We tried. I'm glad we did. Give me a while, and then come and make me laugh."
			s.hearts[p.name]=mini(20,s.hearts.get(p.name,0))
			s.with=""
			s.stage=""
			p.erase("courting")
			p.happiness=maxi(0,p.happiness-20)
			c.town.record("You and %s parted as friends."%p.name)
			return {"say":line}
	return {"say":""}

static func pay(c, what:String, n:int) -> bool:
	if what=="gem":
		if c.town.stock.gems<n: return false
		c.town.stock.gems-=n
	else:
		if c.town.get(what)<n: return false
		c.town.set(what,c.town.get(what)-n)
	return true

## How an evening out went, from the place and the answer given.
static func evening(p:Dictionary, c, place:String, tone:String) -> Dictionary:
	var like:=taste(p)
	var gain:=9
	if place==like.place:
		gain+=9
		note(p,c)["likes_place"]=true
	var well: bool=tone==like.tone
	gain+=7 if well else 2
	c.town.remember(p,"had a lovely evening with you.")
	return {"say":LIKED[tone][c.town.day%2] if well else "You're a strange one. Don't ever stop.","hearts":stir(p,c,gain)}

## Once a day: breakfast from somebody who loves you, hearts that cool when left alone, and grief.
static func dawn(c):
	if not c.world.has("love"): return
	var s:=st(c)
	if s.day==c.town.day: return
	s.day=c.town.day
	if s.with!="":
		var who: Array=c.town.people.filter(func(q):return q.name==s.with)
		if who.is_empty():
			c.town.record("%s is gone. The house is very quiet."%s.with)
			if c.court.state.spouse==s.with: c.court.state.spouse=""
			s.hearts.erase(s.with)
			s.with=""
			s.stage=""
			return
		who[0]["courting"]=true
		if s.stage=="married" and s.hearts.get(s.with,0)>=40: c.town.food+=4
	for n in s.hearts.keys():
		if c.town.day-int(s.seen.get(n,{}).get("met",c.town.day))>3: s.hearts[n]=maxi(0,s.hearts[n]-2)
