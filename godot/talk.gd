extends RefCounted
## Conversations. A node is {say, face, options}; an option is [words, next node, tone].
## What a person answers depends on who they are, how much they trust you and what has really happened to them.
const Voices=preload("res://voices.gd")
const AI=preload("res://citizen_ai.gd")
const TOPICS:=["mood","work","gossip","dream","favor","pet"]

## How each nature takes each tone: trust won or lost, and what they say.
const TAKES={
	"Ambitious":{"kind":[3,"Kind words. I'll put them on the shelf, next to the plan."],"joke":[0,"Funny. I shall laugh when I'm somebody."],"firm":[5,"Straight to it. Good. That's how things get built."]},
	"Sarcastic":{"kind":[1,"Careful. Keep that up and I'll start to believe you."],"joke":[7,"Ha! At last, somebody in charge with a sense of humor."],"firm":[-3,"Yes. Marvelous. I'll alert the turnips."]},
	"Generous":{"kind":[6,"Oh, you dear thing. Here, have half my lunch."],"joke":[3,"You are silly. I needed that."],"firm":[-1,"No need to be sharp. Everyone's doing their best."]},
	"Paranoid":{"kind":[1,"That's what they said last time. Who sent you?"],"joke":[-4,"Was that about me? It sounded like it was about me."],"firm":[4,"Plain talk. No smiling. I can work with that."]},
	"Greedy":{"kind":[1,"Lovely. Does it come in silver?"],"joke":[3,"Ha! That one's free. The next joke, we split."],"firm":[2,"Fair. Terms are terms."]},
	"Curious":{"kind":[4,"Nobody asks me that. Why did you ask me that? I love that you asked."],"joke":[4,"Wait, how does the joke work? No, don't tell me."],"firm":[1,"Noted. Literally. I've written it down."]}}
const CHILD_TAKES={"kind":[5,"You're nice. You can be in my gang. It's me and a snail."],"joke":[7,"AGAIN! Do it again!"],"firm":[-3,"You sound like my mum."]}

const MOOD={
	"hungry":["My stomach's talking louder than I am. There's not much on the table.",["We'll share what there is. Nobody eats last.","kind"],["Have you tried chewing slower?","joke"],["The field needs hands. Then we eat.","firm"]],
	"sick":["Truth is, I'm not well. The floor keeps leaning.",["Sit down. The work will wait for you.","kind"],["Blame the floor. I always do.","joke"],["Bed. Now. That isn't a suggestion.","firm"]],
	"sad":["I've had better weeks. I've had better years, if I'm honest.",["You don't have to carry it alone.","kind"],["Come and watch me try to milk a sheep.","joke"],["Keep going. It turns. It always turns.","firm"]],
	"happy":["Me? I'm wonderful! I sang at a goose. It sang back.",["It does me good to hear that.","kind"],["Was the goose any good?","joke"],["Then bottle it. Winter's coming.","firm"]],
	"tax":["I'd be better with my money still in my pocket, since you ask.",["You're right. I'll look at the taxes.","kind"],["It's not gone. It's just visiting me.","joke"],["Walls cost money. So does bread.","firm"]],
	"war":["I don't sleep much. Every cart sounds like soldiers.",["I'll stand at the gate myself if it comes to it.","kind"],["If they come, we'll release your cooking.","joke"],["Bar the door, keep a bucket full, and hold.","firm"]],
	"feud":["I'd be fine if %s moved to the moon.",["Would it help if I sat you both down?","kind"],["The moon has standards.","joke"],["End it. The valley's too small for this.","firm"]],
	"married":["%s and I are happy. Loud, but happy.",["Look after each other.","kind"],["Which of you is the loud one?","joke"],["Good. A home holds a town together.","firm"]],
	"plain":["Oh, you know. Up with the hens, down with the sun, complaining in between.",["I'm glad you're here.","kind"],["The hens speak highly of you.","joke"],["Steady is good. Steady builds towns.","firm"]]}
const WORK={
	"Baker":["The oven has moods. I've named her Agnes. Agnes hates Tuesdays.","If I had a mill closer by, I'd have flour before I have opinions."],
	"Innkeeper":["I pour, they talk, I forget. That's what they pay for.","The trick is to water the plants, not the ale. I mix them up."],
	"Smith":["Listen to the ring of it. A good blade sings. A bad one sulks.","Bring me iron and coal and I'll make you something to be afraid of."],
	"Healer":["Most of my trade is telling people to drink water and be nicer.","I walk the meadow at dawn. The herbs are easier to find before they wake up."],
	"Merchant":["I buy a thing for one and sell it for two. I live on that one per cent.","Roads, that's what I need. Roads and people who can't count."],
	"Scholar":["I'm writing the history of this place. So far it's mostly you, and mud.","There's writing on the old stones north of here. It says 'mind the step'."],
	"Farmer":["You plant, you wait, you worry. Then you eat, and forget you worried.","The soil's good here. It ate my boot."],
	"Lumberjack":["I thank each tree. It seems polite, considering.","Leave the old oaks. They remember things. And they're really hard."],
	"Miner":["The hill gives, if you ask it with a pickaxe.","There's a seam down there that glows. I've decided not to know why."],
	"Builder":["Foundations first. Everyone wants to talk about towers.","Every house I've built is still standing. The first one is standing in a pond."],
	"Knight":["Mostly I stand. But I stand very well.","I train at dawn, when nobody can see me fall over."],
	"Wizard":["Ninety parts reading, nine parts standing back, one part eyebrows.","The tower hums at night. I hum back. We're getting somewhere."],
	"Settler":["I'll do whatever needs doing. I just need somebody to point.","I've dug, hauled and stacked. I'm hoping to be promoted to leaning."],
	"Child":["I'm in charge of puddles.","I'm looking after a beetle. He's in charge of me."]}
const AMBITION={
	"Master a trade":"I want to be the best there ever was at what I do. Just once, I want somebody to say 'who made this?' and mean it.",
	"Join the guard":"I want to stand on that gate in a proper helmet. I've been practising with a broom.",
	"Build a family":"A table with too many chairs, and all of them full. That's all. That's everything."}
const REPLIES=["Ha! True enough.","Keep your voice down.","You're not wrong.","I told you that. Tuesday.","Mm. And the goat?","Say that again, slower.","Not in front of the hens.","I'd pay to see it.","Don't let the baker hear you.","That explains the smell.","You always say that.","And did it? Did it float?"]
const FAVORS=[["food",5,"My cupboard's down to a spoon. Could you spare five food?"],["wood",6,"The roof's letting the stars in. Six wood would see to it."],["stone",4,"My step's gone. Four stones and I'd stop falling out of my house."],["gold",8,"I owe eight gold to a man with a very patient face."]]

const Romance=preload("res://romance.gd")
const Estate=preload("res://estate.gd")
## What they say about what you did: [thanks or not, words].
const PAST={"crate:done":["That crate you brought. I'd have been carrying it till spring.",1],"repair:done":["I look at that wall every morning. It hasn't moved. I keep checking.",1],"repair:missed":["I waited for somebody to mend it. I put a pot under the drip. Then a second pot.",-1],
	"stray:done":["You carried her home like a baby. A big, cross baby.",1],"stray:missed":["I still leave the gate open at night. In case.",-1],"fire:done":["When the roof caught, I thought that was it. Then the water came. From nowhere!",1],"fire:missed":["We passed buckets till our hands bled. Where were you?",-1],
	"child:done":["You brought my little one back. There aren't words. I tried some. They fell over.",1],"child:missed":["My child walked home alone in the dark. I think about that.",-1],"order:done":["Every jar, on time. The buyers were very nearly polite.",1],
	"quarrel:first":["You took my side. I haven't had a side in years.",1],"quarrel:second":["You took %s's side. In front of everyone.",-1],"quarrel:peace":["You made me shake hands with %s. It was a good handshake. Don't tell anyone.",1],"quarrel:missed":["%s and I don't speak. It started small. You could have stopped it small.",-1],
	"thief:forgive":["You let me go. I don't sleep better. But I sleep differently.",1],"thief:work":["I've blisters where my excuses used to be.",0],"fox:done":["Something chased that fox clean over the hill. The hens are writing a song.",1]}

## The latest thing between you and this person that you have not talked about.
static func past(p:Dictionary, c) -> Dictionary:
	var all: Array=Estate.st(c).deeds
	for i in range(all.size()-1,-1,-1):
		var d: Dictionary=all[i]
		if c.town.day-d.day<=10 and p.name in [d.who,d.other] and not p.name in d.get("told",[]) and PAST.has(d.type+":"+d.how): return d
	return {}

## Told from their side: whoever was "second" hears "first" as a loss.
static func side(p:Dictionary, d:Dictionary) -> Array:
	var how: String=d.how
	if d.type=="quarrel" and p.name==d.other and how in ["first","second"]: how="second" if how=="first" else "first"
	var line: Array=PAST[d.type+":"+how]
	var other: String=(d.other if p.name==d.who else d.who).split(" ")[0]
	return [line[0]%other if "%s" in line[0] else line[0],line[1]]

## Who they care for, and who they don't. Changes as they live.
static func close_to(p:Dictionary, c) -> String:
	var best:=""
	var worst:=""
	for n in p.bonds:
		if best=="" or p.bonds[n]>p.bonds[best]: best=n
		if worst=="" or p.bonds[n]<p.bonds[worst]: worst=n
	if best=="": return "I keep to myself. The well knows me. The well is a good listener."
	var out: String="%s, of course. We married, so I have to say that. I'd say it anyway."%p.partner.split(" ")[0] if p.has("partner") else ("%s. We sit on the same step and say nothing. It's lovely."%best.split(" ")[0] if p.bonds[best]>=60 else "Nobody yet. I'm working up to %s."%best.split(" ")[0])
	if worst!=best and p.bonds[worst]<=30: out+=" And %s? If %s were on fire I'd finish my tea."%[worst.split(" ")[0],worst.split(" ")[0]]
	return out

static func tidy(line:String, c) -> String:
	## Nobody calls a barefoot stranger "sire".
	if c.standing()>=4:
		return line
	for pair in [["Your Majesty","friend"],[", sire",", friend"],["sire","friend"],["Are you a real king? Do a king.","Are you the one who built the house? Do a house."],["Long live the king.","Long live whoever you are."],["A royal visit.","A visit from the new neighbor."],["your reign","your plan"]]:
		line=line.replace(pair[0],pair[1])
	return line

static func child(p:Dictionary) -> bool:
	return p.age<16

static func takes(p:Dictionary, tone:String) -> Array:
	return CHILD_TAKES[tone] if child(p) else TAKES.get(p.trait,TAKES.Generous)[tone]

static func today(p:Dictionary, c) -> Array:
	var list=p.get("talked",[])
	if not list is Array or list.is_empty() or not list[0] is int or list[0]!=c.town.day:
		p["talked"]=[c.town.day]
	return p.talked

static func fresh(p:Dictionary, c, topic:String) -> bool:
	return not topic in today(p,c)

static func mood_key(p:Dictionary, c) -> String:
	for m in Voices.moods(p,c):
		if MOOD.has(m):
			return m
	return "plain"

static func favor(p:Dictionary, c) -> Array:
	var need:=AI.request(p,c)
	return need if not need.is_empty() else FAVORS[(absi(hash(p.name))+c.town.day)%FAVORS.size()]

static func greeting(p:Dictionary, c, turn:int) -> String:
	var dear: String=Romance.greeting(p,c)
	if dear!="" and turn%2==1: return dear
	if p.trust<20:
		return "Oh. It's you. Say what you came to say."
	if today(p,c).size()>1:
		return ["Back again?","Forgot something?","Still here! So am I."][absi(hash(p.name)+turn)%3]
	return tidy(Voices.say(p,c,turn),c)

static func hub(p:Dictionary, c) -> Array:
	var out:=AI.topics(p,c,today(p,c),mood_key(p,c),not past(p,c).is_empty())
	# Keep courtship accessible but don't fill the main conversation with stock questions.
	if Romance.can_court(p,c):
		out.append(["Can I say something?" if Romance.hearts(p,c)==0 else ("My love…" if Romance.with_me(p,c) else "About us…"),"love:hub","heart"])
	return out

## Two contextual responses, rather than three generic tone choices on every branch.
static func node(id:String,p:Dictionary,c,turn:int) -> Dictionary:
	var n:=raw_node(id,p,c,turn)
	var options: Array=n.options
	if options.size()>2:
		var second: int=2 if p.trait in ["Ambitious","Paranoid","Greedy"] or id in ["mood","favor"] else 1
		n.options=[options[0],options[second]]
	return n

## id is a topic, or "topic:tone" for an answer to it.
static func raw_node(id:String, p:Dictionary, c, turn:int) -> Dictionary:
	var parts:=id.split(":")
	var topic:=parts[0]
	if parts.size()==1:
		match topic:
			"mood":
				if child(p):
					return {"say":"I need a bite to eat." if p.hunger>=55 else ("I feel poorly. I want to go home." if p.health<45 else ("I am having fun at school." if c.town.level("School")>0 else "I found a beetle. I named it Sir Wiggly.")),"options":[["Let us look after you.","mood:kind","kind"],["Tell me about your beetle.","mood:joke","joke"],["Time to rest.","mood:firm","firm"]]}
				var key:=mood_key(p,c)
				var m: Array=MOOD[key]
				var line: String=m[0]
				if "%s" in line:
					line=line%(p.get("partner","") if key=="married" else c.town.people[p.friend].name)
				return {"say":line,"options":[[m[1][0],"mood:kind","kind"],[m[2][0],"mood:joke","joke"],[m[3][0],"mood:firm","firm"]]}
			"work":
				var r:=AI.role(p)
				return {"say":AI.job_report(p,c),"options":[[r[4],"work:kind","kind"],[r[5],"work:joke","joke"],["Do what is most needed today.","work:firm","firm"]]}
			"gossip":
				return {"say":rumor(p,c,turn),"options":[["Let's be gentle about it.","gossip:kind","kind"],["Tell it again, with voices.","gossip:joke","joke"],["Keep that to yourself.","gossip:firm","firm"]]}
			"past":
				var d:=past(p,c)
				if d.is_empty(): return {"say":"Never mind. It's done.","options":[]}
				var mine:=side(p,d)
				if mine[1]<0: return {"say":mine[0],"options":[["I'm sorry. I should have been there.","past:kind","kind"],["In my defense, I was very far up.","past:joke","joke"],["I can't be everywhere.","past:firm","firm"]]}
				return {"say":mine[0],"options":[["I'd do it again.","past:kind","kind"],["I'll send you the bill.","past:joke","joke"],["Now keep it that way.","past:firm","firm"]]}
			"memory":
				var line: String=str(p.memories.back()) if not p.memories.is_empty() else "nothing comes to mind."
				return {"say":"I remember when I "+line,"options":[["I remember too.","memory:kind","kind"],["Life here is never dull.","memory:joke","joke"],["Let us learn from it.","memory:firm","firm"]]}
			"close":
				return {"say":close_to(p,c),"options":[["Hold on to that.","close:kind","kind"],["Do they know you talk like this?","close:joke","joke"],["Then look after your own.","close:firm","firm"]]}
			"dream":
				return {"say":AMBITION.get(p.ambition,AMBITION["Master a trade"]),"options":[["I'll help you get there.","dream:kind","kind"],["Will there be hats?","dream:joke","joke"],["Then earn it. I'll be watching.","dream:firm","firm"]]}
			"favor":
				var f:=favor(p,c)
				if not fresh(p,c,"favor"):
					return {"say":"You've done enough for one day. Go on, sit down somewhere.","options":[]}
				return {"say":f[2],"options":[["Take it. (%d %s)"%[f[1],f[0]],"favor:give","kind"],["What would you do for it?","favor:trade","joke"],["Not today. I can't.","favor:no","firm"]]}
			"pet":
				var pet_name: String=p.pet
				return {"say":"My favorite is the "+pet_name.to_lower()+", but I think Dante would like a friend.","options":[["Scratch behind the ears.","pet:kind","kind"],["Careful. He's a tax inspector.","pet:joke","joke"],["Dante. Sit. ...Dante.","pet:firm","firm"]]}
	if topic=="favor":
		match parts[1]:
			"give": return {"say":"You mean it? You do. I won't forget this.","options":[]}
			"broke": return {"say":"You haven't got it either, have you? Well. We're poor together, then.","options":[]}
			"trade": return {"say":"I'd work the woodpile till dark. Or tell you who's been at the apples. Your pick.","options":[["Work the woodpile, then.","favor:give","kind"],["Just tell me about the apples.","gossip","joke"],["Neither. Go home and rest.","favor:no","firm"]]}
			_: return {"say":"No, I understand. It was only a question.","options":[]}
	return {"say":tidy(takes(p,parts[1])[1],c),"options":[]}

static func rumor(p:Dictionary, c, turn:int) -> String:
	var t=c.town
	var out: Array=[]
	var i: int=absi(hash(p.name)+t.day+turn*3)%t.people.size()
	if t.people[i].name==p.name:
		i=(i+1)%t.people.size()
	var q: Dictionary=t.people[i]
	if q.has("partner"): out.append("%s and %s were seen sharing one umbrella. It wasn't even raining."%[q.name,q.partner])
	if q.get("feud",false): out.append("%s painted a rude picture on a fence. A very good likeness."%q.name)
	if q.wealth>60: out.append("%s has a tin under the floor. Everyone knows. Nobody's said which board."%q.name)
	if q.wealth<8 and q.age>=16: out.append("%s has been putting water in the soup. And then water in the water."%q.name)
	if q.happiness<40: out.append("%s hasn't laughed since the thing with the ladder."%q.name)
	if q.loyalty<30: out.append("Between us, %s has been asking how far it is to the next valley."%q.name)
	if c.court.state.crimes>0: out.append("Somebody's been in the stores at night. I found a trail of crumbs and a very guilty hen.")
	if c.world.won>0: out.append("They say you fought off something with teeth. In the version I heard, you had a bigger hat.")
	if p.memories.size()>0 and not c.town.bare: out.append("You want my news? %s %s"%[p.name,p.memories.back()])
	out.append("%s talks to the %s. I don't mind that. I mind that it answers."%[q.name,q.pet.to_lower()])
	return out[(t.day+turn)%out.size()]

## Applies what the words did. Returns [trust change, short note].
static func effect(id:String, p:Dictionary, c) -> Array:
	var parts:=id.split(":")
	if parts.size()<2:
		return [0,""]
	var topic:=parts[0]
	var before: int=p.trust
	if topic=="favor":
		if parts[1]!="give":
			if parts[1]=="no" and fresh(p,c,"favor"): today(p,c).append("favor")
			return [0,""]
		var f:=favor(p,c)
		if not fresh(p,c,"favor") or c.town.get(f[0])<f[1]:
			return [0,"broke"]
		today(p,c).append("favor")
		c.town.set(f[0],c.town.get(f[0])-f[1])
		if f[0]=="food": p.hunger=maxi(0,p.hunger-40)
		if f[0]=="gold": p.wealth+=f[1]
		p.trust=mini(100,p.trust+12)
		p.happiness=mini(100,p.happiness+8)
		p.loyalty=mini(100,p.loyalty+6)
		c.town.remember(p,"was helped when it mattered.")
		return [p.trust-before,"Trust +%d"%(p.trust-before)]
	if topic=="past":
		var d:=past(p,c)
		if d.is_empty(): return [0,""]
		if not d.get("told") is Array: d["told"]=[]
		d.told.append(p.name)
		if side(p,d)[1]<0 and parts[1]=="kind":        # an apology is worth something
			p.trust=mini(100,p.trust+8)
			p["feud"]=false
	if not fresh(p,c,topic) and topic!="past":
		return [0,""]
	today(p,c).append(topic)
	var gain: int=takes(p,parts[1])[0]+(2 if topic=="dream" and gain_ok(parts[1]) else 0)+Estate.stat(c,"charm")/3
	p.trust=clampi(p.trust+gain,0,100)
	if topic=="mood" and gain>0:
		p.happiness=mini(100,p.happiness+4)
	if topic=="memory" and gain>0: p.loyalty=mini(100,p.loyalty+1)
	if topic=="dream" and parts[1]=="kind":
		c.town.remember(p,"told you a dream, and you promised to help.")
	if topic=="pet":
		c.player.bond=mini(100,c.player.bond+1)
	if topic=="gossip" and parts[1]=="firm":
		c.court.state.legitimacy=mini(100,c.court.state.legitimacy+1)
	return [p.trust-before,("Trust %+d"%(p.trust-before)) if p.trust!=before else ""]

static func gain_ok(tone:String) -> bool:
	return tone!="joke"
