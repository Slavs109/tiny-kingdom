extends RefCounted
## Something is missing, and nobody can say what. Three neighbors, one mapmaker, and the white edge of the map.
## world.tales is optional. The scenes run through saga.gd, so the book need not know the difference.
const FULL={"day":-1,"done":[],"after":"","queue":"","sorry":0,"kind":0,"tries":0,"ending":""}
const WHO={"astrid":["","f1"],"rowan":["","f0"],"varek":["","f8"],"quill":["The Mapmaker","f15"],"odile":["Odile","f39"],"pim":["Pim","f40"],"granny":["Granny Thistle","f35"]}
const TITLE=["The forty-first bed","The tenth tablecloth","The empty frame","The white"]
const ORDER=[["iron1","iron2","iron3"],["green1","green2","green3"],["ash1","ash2","ash3"],["white1","white2","white3"]]
## who stands in the way: [name, picture, health, blow, mind, helpers]
const FOES={"iron2":["The Erased Rider",23,190,15,"brute",2],"green2":["The Fog",22,170,13,"caster",2],"ash2":["Varek's Champion",42,230,17,"brute",1],"white2":["The Mapmaker",15,330,17,"caster",2]}

static func st(c) -> Dictionary:
	if not c.world.get("tales") is Dictionary: c.world["tales"]={}
	var s: Dictionary=c.world.tales
	for k in FULL:
		if not s.has(k): s[k]=FULL[k].duplicate() if FULL[k] is Array else FULL[k]
	return s

static func did(c, id:String) -> bool:
	return id in c.world.get("tales",{}).get("done",[])

static func part(c) -> int:
	for i in 4:
		if not did(c,ORDER[i][2]): return i
	return 4

static func realm(c, i:int) -> Dictionary:
	return c.realms.realms[i]

static func called(c, who:String) -> String:
	match who:
		"astrid": return realm(c,0).ruler
		"rowan": return realm(c,1).ruler
		"varek": return realm(c,2).ruler
	return WHO[who][0]

static func due(c) -> String:
	if c.town.bare or c.world.mode=="Observer": return ""
	var s:=st(c)
	if s.after!="": return s.after
	if did(c,"white3") or c.town.day<11 or c.world.place!=0 or c.town.hour<8 or c.town.hour>=20: return ""
	if c.town.day-s.day<2: return ""
	var saga: Dictionary=c.world.get("saga",{})
	if saga.get("ending","")=="" and not "fight1" in saga.get("done",[]): return ""
	var i:=part(c)
	if i>3: return ""
	for n in 3:
		var id: String=ORDER[i][n]
		if did(c,id): continue
		if n==1 and c.player.hp<70: return ""
		return "t_"+id
	return ""

static func goal(c) -> String:
	var i:=part(c)
	if i>3 or not did(c,ORDER[i][0]): return ""
	return ["Somebody is missing in the hills","A village fell off the map","A picture with no face","Walk into the white"][i]

static func scene(c, id:String) -> Dictionary:
	var s:=st(c)
	var me: String=c.court.state.name
	var war: bool=false
	for i in 3:
		if id.contains(["iron","green","ash"][i]): war=realm(c,i).pact=="War"
	match id.trim_prefix("t_"):
		"iron1": return {"land":"Grasslands","cast":[["me",0.30,0.62,1],["dante",0.20,0.34,1],["astrid",0.66,0.64,-1]],
			"say":([["astrid","A white flag, yes. The war can wait. This cannot."]] if war else [])+[["astrid","I count my knights every night. It helps me sleep. Forty, always forty."],["astrid","This morning I counted beds. There are forty-one."],["me","A spare?"],["astrid","It was slept in. There is a boot under it, and half an apple. I asked all forty. Not one of them remembers who sleeps there."],["astrid","And neither do I, %s. I am a person who counts."%me]],
			"answers":[["\"Then somebody is missing. Let us find them.\"",{"kind":1},"astrid","You believe me. Good. I had a speech ready in case you did not."],["\"Perhaps you miscounted?\"",{},"astrid","I have never miscounted anything in my life. That is how I know to be afraid."]]}
		"iron2": return {"land":"Mountains","cast":[["me",0.28,0.60,1],["dante",0.18,0.34,1],["pim",0.62,0.58,-1]],
			"say":[["","In the hills there is a road that is not on any map. At the end of it a boy in armor is standing very straight."],["pim","Halt! ...Please. You can see me? You can both see me?"],["pim","I am Pim. I rode out to ask a lady what she was drawing. She looked at me, and she rubbed something out. Then nobody knew my name. My own horse did not know my name."],["pim","I cannot leave the road. When I try, the riders come. They have not got any faces."]],
			"answers":[["Stand in front of him",{"fight":true,"kind":1},"pim","Nobody has stood in front of me for eleven days. I will hold your left."],["\"Keep behind the dog.\"",{"fight":true},"dante","(Dante takes this very seriously.)"]]}
		"iron2won": return {"land":"Mountains","cast":[["me",0.32,0.62,1],["pim",0.56,0.60,-1],["dante",0.44,0.34,1]],
			"say":[["pim","They just... tore. Like paper."],["","On the ground lies the corner of a map. The hills on it are drawn so finely that you can hear the wind. In one place, somebody has used an eraser."]],"answers":[]}
		"iron2lost": return {"land":"Mountains","cast":[["me",0.36,0.52,1],["pim",0.60,0.58,-1]],
			"say":[["pim","You came back up. Nobody else did. They are thinner than they were, look, you can see the hill through them. Again tomorrow?"]],"answers":[]}
		"iron3": return {"land":"Grasslands","cast":[["astrid",0.62,0.64,-1],["pim",0.44,0.58,1],["me",0.26,0.62,1]],
			"say":[["astrid","Who is... No. Wait. Do not tell me."],["pim","Your Grace. It is only Pim."],["astrid","Pim. You put salt in the sugar at my coronation. You were six. I taught you to count on those stairs."],["astrid","Forty-one. Forty-ONE. ...I have something in my eye. Both eyes."]],
			"answers":[["\"Write his name on the wall, in stone.\"",{"realm":[0,35],"legitimacy":6},"astrid","In stone, in ink, and on the inside of my glove."],["\"Would he ride with us for a while?\"",{"realm":[0,15],"hero":"pim"},"pim","Can I? May I? ...I will write every Sunday. In ink."]]}
		"green1": return {"land":"Grasslands","cast":[["me",0.30,0.62,1],["dante",0.20,0.34,1],["rowan",0.66,0.64,-1]],
			"say":([["rowan","I left the army at home, and brought a pie. Can we be at war on Thursday instead?"]] if war else [])+[["rowan","Every harvest I lay the long table. One cloth for each village. Nine villages in my valley."],["rowan","I own ten tablecloths."],["rowan","The tenth has a stain on it. Plum. Somebody laughed so hard they spilled the plums, and I cannot think who. Is that not the saddest thing you have ever heard?"]],
			"answers":[["Eat pie with him   •   4 food",{"food":-4,"kind":1},"rowan","You see? You passed me the big piece. A person like that could find a village."],["\"A village cannot simply be gone.\"",{},"rowan","No. It cannot. And yet I have a road that stops in the middle of a field, as if it forgot."]]}
		"green2": return {"land":"Forest","fx":"snow","cast":[["me",0.28,0.60,1],["dante",0.18,0.34,1],["granny",0.62,0.54,-1]],
			"say":[["","Behind the last tree the fog stands up like a wall. Inside it, somebody is frying onions."],["granny","Visitors! Wipe your feet. We have not had a visitor since the road went."],["granny","Thistlecup, dear. Forty roofs, one pump, the best plums in the valley. A girl with ink on her fingers sat on my wall and drew us, ever so nicely. Then she looked sad, and we were not on the way to anywhere."],["granny","Mind the fog. It does not like people leaving."]],
			"answers":[["Fight a way out for them",{"fight":true,"kind":1},"granny","With that stick? Bless you. Take a plum."],["Walk in front with Dante",{"fight":true},"dante","(Dante sneezes at the fog. The fog steps back.)"]]}
		"green2won": return {"land":"Forest","cast":[["me",0.34,0.62,1],["dante",0.44,0.34,1],["granny",0.60,0.54,-1]],
			"say":[["granny","Oh! Look at that. There is the hill. I had forgotten how it goes up."],["","In the grass lies a second piece of the map, a little sticky. Plum."]],"answers":[]}
		"green2lost": return {"land":"Forest","fx":"snow","cast":[["me",0.36,0.50,1],["granny",0.60,0.54,-1]],
			"say":[["granny","Sit down, eat something. It goes thin after dinner. You will have it next time."]],"answers":[]}
		"green3": return {"land":"Grasslands","cast":[["rowan",0.44,0.64,1],["granny",0.60,0.54,-1],["me",0.24,0.62,1]],
			"say":[["rowan","THISTLECUP! Granny! It was YOU. You told the one about the bishop and the goose!"],["granny","And you spilled the plums, you great turnip."],["rowan","Ten cloths. Ten villages. I will never be sad about laundry again."],["granny","Half the roofs are gone, mind. Some of ours will want a new place."]],
			"answers":[["\"Some of you could live with us.\"",{"people":3,"realm":[1,15]},"granny","Three families, then. They bring their own plums."],["Send wood for the roofs   •   60 wood",{"wood":-60,"realm":[1,40],"kind":1},"rowan","I am going to name a cheese after you. That is the highest thing I have."]]}
		"ash1": return {"land":"Volcano","fx":"ember","cast":[["me",0.28,0.60,1],["dante",0.18,0.34,1],["varek",0.66,0.66,-1]],
			"say":[["varek","I have been ROBBED."],["me","Of what?"],["varek","If I KNEW that, I would be shouting at somebody else!"],["varek","There is a picture over my fire. A good frame, gold, very dear. In the frame there is a chair, and in the chair there is nobody. I have looked at it every evening for years. I believe that I used to say good night to it."],["varek","You found the boy and the plum people. Find my... find it."]],
			"answers":[["\"What were you like, before?\"",{"kind":1},"varek","Loud. I was always loud. But I think somebody used to tell me so."],["\"Say please.\"",{},"varek","...I have not got that word on me. Take this dreadful face instead."]]}
		"ash2": return {"land":"Volcano","fx":"ember","cast":[["me",0.28,0.60,1],["varek",0.66,0.66,-1]],
			"say":[["","There is a small room behind the picture. In it: a high stool, forty dried-up pens, and a hearth full of old ash. The ash was paper once."],["me","Varek. Somebody drew maps here. And somebody burned them."],["varek","Nobody goes in that room."],["me","Why not?"],["varek","I DO NOT KNOW WHY NOT! Out! Champion!"]],
			"answers":[["Stand your ground",{"fight":true},"varek","He is a very good champion! I will be sorry about this later, probably!"],["\"You burned them, Varek.\"",{"fight":true,"sorry":1},"varek","I... It is only that... CHAMPION!"]]}
		"ash2won": return {"land":"Volcano","fx":"ember","cast":[["me",0.32,0.62,1],["varek",0.62,0.58,-1]],
			"say":[["","Under the ash there is one corner left. It shows Ashmoor, and beside it, in small neat letters, all the villages it had taken from its neighbors. It is signed: Odile."],["varek","Odile."],["varek","She used to sit on my foot."]],"answers":[]}
		"ash2lost": return {"land":"Volcano","fx":"ember","cast":[["me",0.36,0.50,1],["varek",0.64,0.64,-1]],
			"say":[["varek","There! ...I do not feel better. Why do I not feel better? Come back tomorrow. Bring the dog."]],"answers":[]}
		"ash3": return {"land":"Volcano","warm":true,"cast":[["varek",0.60,0.62,-1],["me",0.30,0.62,1],["dante",0.42,0.34,1]],
			"say":[["varek","My daughter draws maps. She drew the truth, and I did not like how I looked in it. I put them on the fire. All of them. She watched."],["varek","She asked: \"Would you even notice if I was gone?\" And I said something loud."],["me","So she tried it."],["varek","She rubbed herself out first. To see. And I did not notice. I only got angrier, and never knew why."]],
			"answers":[["\"Then come with me, and tell her you are sorry.\"",{"sorry":2,"realm":[2,30]},"varek","I do not know how that one goes. Is it loud?"],["\"You have done enough. Stay here.\"",{"realm":[2,5]},"varek","...Yes. That is what I would say, too. Tell her the stool is still here."]]}
		"white1": return {"land":"Snowlands","fx":"snow","cast":[["me",0.30,0.62,1],["dante",0.20,0.34,1],["granny",0.50,0.52,-1],["pim",0.66,0.56,-1]],
			"say":[["pim","We put the pieces together on the bakery table. They fit. It is all of us: every road, every roof."],["granny","And there, dear. In the corner. There is a bit that is only white, and it is bigger than yesterday."],["me","Where is that?"],["pim","If the map is right? Behind your barn."]],
			"answers":[["\"Everyone stay close to the fire tonight.\"",{"morale":8},"granny","We will write our names on our arms. The little ones think it is a game."],["\"Good. A short walk.\"",{},"dante","(Dante has already got his stick.)"]]}
		"white2": return {"land":"Snowlands","fx":"snow","cast":[["me",0.26,0.58,1],["dante",0.17,0.32,1],["quill",0.68,0.66,-1]]+([["varek",0.38,0.60,1]] if s.sorry>=2 else []),
			"say":[["","There is no hill here, no sky. There is only paper, and a girl on a high stool, and the scratching of a pen."],["quill","Do not come closer, you will smudge. I am nearly finished."],["me","Finished with what?"],["quill","I wanted one person to notice that something was missing. Just one. So I took away a knight, and a village. And they went on counting, and laying the table, and they felt sad, and did not ask."],["quill","You asked. I did not plan for that. I do not know what to draw next."]]+([["varek","Odile! I... You are... THIS IS ME BEING SORRY!"],["quill","...You are still so loud."]] if s.sorry>=2 else []),
			"answers":[["\"Put down the pen, Odile.\"",{"fight":true},"quill","I cannot. If I stop, it is only me here."],["\"Draw me, then. If you can catch me.\"",{"fight":true,"kind":1},"quill","Hold still. ...You are not holding still."]]}
		"white2won":
			var may: bool=s.sorry>=2
			return {"land":"Snowlands","fx":"snow","cast":[["me",0.30,0.60,1],["dante",0.42,0.36,1],["odile",0.60,0.58,-1]]+([["varek",0.76,0.60,-1]] if may else []),
			"say":[["odile","You have ink all over you."],["odile","I am so tired. I have been holding the whole world still so that nobody could rub out anything else."],["dante","(Dante gets up on the stool beside her. There is just room.)"]],
			"answers":[["Break the pen",{"ending":"break"},"odile","Oh. It is quiet. ...Listen. You can hear the river. I had forgotten to draw the river."],["\"Come and live with us. We need a map.\"",{"ending":"home"},"odile","With real roads? That go somewhere? I will need a very large table."],
				["\"Varek. Say it again, quietly.\"" if may else "\"Your father...\"",{"ending":"father"} if may else {"locked":true},"varek","I noticed. Every night. I did not know what it was, but I noticed. Please come home."]]}
		"white2lost": return {"land":"Snowlands","fx":"snow","cast":[["me",0.34,0.48,1],["quill",0.66,0.64,-1]],
			"say":[["quill","I drew you a door. Take it. I do not want to be good at this."],["","It opens behind your barn. The white is a little smaller than it was. She is getting tired."]],"answers":[]}
		"white3": return {"land":"Grasslands","cast":[["me",0.24,0.62,1],["dante",0.36,0.36,1],["pim",0.48,0.56,-1],["granny",0.60,0.52,-1],["odile" if s.ending=="home" else "rowan",0.74,0.62,-1]],
			"say":[["",{"break":"With the pen broken, the white ran off like milk. Underneath, everything was just where it had always been.","home":"She drew the valley again, from the bakery roof, over eleven days. This time she put herself in: a very small person, waving.","father":"They went home by the long road, because she wanted to check it was there. He carried the stool. He only shouted twice."}[s.ending]],
				["granny","They have hung the new map in the square. Everybody goes to look for their own chimney."],["pim","Forty-one chimneys in Ironvale. I counted. She counted. We both counted."],["","And in the corner, where it used to be white, there is a dog with a stick. Nobody will say who drew him."]],"answers":[]}
	return {}

static func close(c, id:String, answer:Dictionary={}) -> String:
	var s:=st(c)
	var key:=id.trim_prefix("t_")
	if s.after==id: s.after=""
	s.day=c.town.day
	if not key in s.done and not answer.has("fight"): s.done.append(key)
	for k in answer:
		match k:
			"gold","food","wood": c.town.set(k,maxi(0,c.town.get(k)+answer[k]))
			"kind": s.kind+=answer[k]
			"sorry": s.sorry=maxi(s.sorry,answer[k])
			"morale": c.world.morale=mini(100,c.world.morale+answer[k])
			"legitimacy": c.court.state.legitimacy=mini(100,c.court.state.legitimacy+answer[k])
			"realm":
				var r:=realm(c,answer[k][0])
				r.relation=mini(100,r.relation+answer[k][1])
				if r.pact=="War": r.pact="Neutral"
			"people":
				for i in answer[k]: c.town.arrive()
			"hero":
				c.heroes.roster.append({"name":"Pim of Ironvale","class":"Knight","hp":100,"mana":50,"skills":["Guard"],"party":c.heroes.roster.filter(func(h):return h.party and h.fate=="Active").size()<3,"wounds":0,"bond":35,"fate":"Active","bio":"Was forgotten once. Writes home every Sunday, in ink.","trait":"Curious","level":4,"xp":0,"weapon":"Forged weapon","points":1})
				c.town.record("Pim of Ironvale hung his shield by the door.")
			"ending": finish(c,answer[k])
	if answer.has("fight"):
		s.queue=key
		return "tale"
	return ""

static func finish(c, how:String):
	var s:=st(c)
	s.ending=how
	c.gain(140)
	for p in c.town.people: p.happiness=mini(100,p.happiness+20)
	for r in c.realms.realms: r.relation=mini(100,r.relation+12)
	match how:
		"break": c.town.stock.stardust+=8
		"home":
			for r in c.world.regions: r.seen=true
			c.court.state.legitimacy=mini(100,c.court.state.legitimacy+10)
		"father":
			c.realms.realms[2].pact="Alliance"
			c.realms.realms[2].relation=80
	c.world.legends.append({"break":"%s broke the pen that was rubbing out the world.","home":"%s gave the Mapmaker a table, and got back every road.","father":"%s taught Duke Varek to say sorry. It was heard in three kingdoms."}[how]%c.court.state.name)
	c.town.record(c.world.legends.back())

static func foe(c) -> Array:
	return FOES.get(st(c).queue,FOES.iron2)

static func fought(c, won:bool):
	var s:=st(c)
	if s.queue=="": return
	if won:
		s.done.append(s.queue)
		s.tries=0
	else: s.tries+=1
	s.after="t_"+s.queue+("won" if won else "lost")
	s.queue=""

static func valid(s) -> bool:
	if not s is Dictionary: return false
	for k in s:
		if not FULL.has(k) or typeof(s[k])!=typeof(FULL[k]): return false
		if s[k] is Array and s[k].any(func(q):return not q is String): return false
	return s.get("queue","")=="" or FOES.has(s.queue)
