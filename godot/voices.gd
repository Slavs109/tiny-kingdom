extends RefCounted
## What people say. Every line comes from who they are and what is happening to them; nothing here is random filler.
const JOBS={
	"Baker":["Even the buns are plotting to rise.","I named a loaf after you. It sank in the middle.","Bread is honest. It goes stale to your face.","The secret ingredient is getting up before anybody can stop me.","A man asked for a dozen. I gave him eleven and a look.","I don't knead your approval. I do need flour."],
	"Innkeeper":["The treasury owes me a round.","My ale is not watered down. It is encouraged.","I have heard every secret in this valley. Most are about the same goat.","Two men fought over a stool last night. The stool won.","No, the stew has no name. We lost touch with it on Tuesday.","Sing if you must. Chairs are extra."],
	"Smith":["Iron remembers every blow.","My wife left me for a carpenter. Apparently he works with better wood.","I can fix it, or I can tell you how you broke it. Both cost the same.","Every sword I make is one of a kind. I cannot measure.","Hot metal, short temper, no eyebrows. That is the trade.","People say I am blunt. That is why I own a whetstone."],
	"Healer":["The pigeons know too much.","Take two of these and stop licking the well.","It is only a scratch. The other half of him is the problem.","I have a cure for that. I also have the disease, if you prefer.","Half my patients recover. The rest stop complaining.","Never trust a healer with a shovel by the door. Ignore the shovel."],
	"Merchant":["No refunds, Your Majesty.","I'm not avoiding taxes. I'm practising financial stealth.","It fell off a cart. I was driving the cart.","For you, a special price. Higher, but special.","This is a genuine dragon tooth. The dragon was a cow, but it had ambition.","I sell trust by the ounce. Mind the thumb on the scale."],
	"Scholar":["I found a cursed spoon.","History is written by the winners, and corrected by me, at night.","I have read every book in the valley. It was a long afternoon.","There are three sides to every story. The third one is a footnote.","I proved the moon is a lantern. Nobody came to the lecture.","Ask me anything. I shall answer something nearby."],
	"Farmer":["The scarecrow got a better offer.","The turnips are doing well. Better than me, some days.","I talk to the crops. They are the best listeners in the realm.","Rain on Monday, sun on Tuesday, and a tax man all week.","That field is my whole life. It is mostly stones.","My cow has opinions about your reign. I'd stand further back."],
	"Miner":["It's dark, it's damp and nobody asks me how I am. Perfect.","I found gold once. Then I found the owner.","The canary quit. He said it was the atmosphere.","Down there you can hear the hill thinking.","I came up for air. It's overrated.","We dug too deep. We found Gerald. He'd been lost since spring."],
	"Lumberjack":["Trees are patient. I am not. That's the whole arrangement.","I yelled 'timber'. It was a hedge, but I felt good.","One of those pines looked at me funny. Past tense.","I'd shake your hand, but I'd need both of mine to count.","You can't see the wood for the trees. That's why I'm here.","My axe has had three heads and two handles. Lovely old axe."],
	"Builder":["It isn't crooked. The valley is.","I measure twice, cut once, and blame the plans.","That wall will stand a hundred years, if nobody leans on it.","We ran out of nails on the third floor. Tread kindly.","Who drew this? A child? It's good, I'm keeping it.","A house is only a hole with manners."],
	"Settler":["I saw your chimney smoke. It looked like somebody was winning.","I walked nine days to be here. Eight, if I hadn't asked directions.","I can do anything! I should say, I haven't done anything yet.","The last place had a curse. This one only has geese.","Everything I own is in this sack. So is a stranger's cat.","Is this the kingdom? I thought there'd be more of it."],
	"Child":["Are you a real king? Do a king.","When I'm big I'm going to be a bridge.","I swapped my shoe for a frog. Best day ever.","Mum says you're in charge. Mum says a lot of things.","Dante let me ride him. He sat down first.","I know a rude word. It's 'taxes'."],
	"Knight":["I caught the thief. Unfortunately, he was my supervisor.","The armour squeaks so that the enemy can prepare.","I swore an oath to defend this gate. Nobody has wanted it so far.","Courage is just fear with a hat on.","I polished the sword. I polished it off, actually. I need a sword.","Halt! Oh. It's you. Carry on halting."],
	"Wizard":["I turned a prince into a frog. He's much better with people now.","The stars say yes. The stars also said that about my hat.","Magic always has a price. Today it's a chicken.","Don't touch that. Or do; I need to know what it does.","I can see the future. You'll ask what I had for lunch.","That was meant to be a small fire. In a sense, all fires start that way."]}
const TRAITS={
	"Ambitious":["One day they'll name a road after me. A short one, to begin with.","I have a plan. You're in it, near the end.","I could run this place. I've drawn a chart."],
	"Sarcastic":["Long live the king. Preferably somewhere else.","Oh good, it's you. My day was nearly over.","A royal visit. I'd curtsy, but I've just swept."],
	"Generous":["Have some soup. Have mine. I insist, it's awful.","I gave my coat away. Then I gave away the cold.","If you're short, sire, I've a jar. Don't tell the jar."],
	"Paranoid":["Keep your voice down. The geese report to somebody.","I've changed my locks. I've changed my door. I may change my name.","You were seen near the well. By me. I was in the well."],
	"Greedy":["I'd tell you a secret, but have you seen the price of secrets?","I don't love money. We're just very close.","I found a coin today. It was in somebody's pocket, but I found it."],
	"Curious":["What's under the castle? No, under that.","If you plant a lantern, what comes up? I'll know by Thursday.","I followed a snail for two hours. No regrets."]}
const NOW={
	"hungry":["I ate the picture of a pie. It was a good picture.","My stomach has started a petition.","If the granary's empty, sire, we could always eat the granary."],
	"sick":["I'm fine. Is the floor meant to be moving?","The healer says rest. My landlord says rent.","I coughed up a button. I don't own any buttons."],
	"sad":["Don't mind me. I'm only staring at the wall because it listens.","I had a good cry behind the mill. There was a queue.","Some days are all Monday."],
	"happy":["Lovely day! Nothing's on fire that shouldn't be.","I whistled all morning. The birds asked me to stop.","If this gets any better, somebody will tax it."],
	"tax":["You've taken my shirt, sire. I'd like the buttons back.","I paid my taxes, then I paid my respects. The respects were cheaper.","The tax man came. I hid. He was very understanding, and charged me for hiding."],
	"crime":["Somebody stole my bucket. If you see a wet thief, that's him.","I've started locking the door. I've started owning a door.","The thieves have formed a guild. It has better hours than mine."],
	"winter":["I've put on everything I own. I can't sit down, but I'm warm.","The pond's frozen. So is Osbert. We're choosing which to thaw.","Cold enough to make a bear apologise."],
	"rain":["It's not rain, it's the sky being honest.","My roof has a new window.","The ducks are being unbearable about it."],
	"storm":["That was thunder, or the bakery. We'll know by the smell.","The lightning hit the well. The well is furious."],
	"night":["Can't sleep. Counted sheep. One was missing, so now I'm looking for it.","The moon's bright tonight. Somebody must have paid it."],
	"war":["They say there's a war on. I've put a stronger bolt on the hen house.","If the enemy comes, tell them I moved.","My cousin joined the army. He's wearing a saucepan, but proudly."],
	"feud":["%s and I aren't speaking. I've told everyone why.","If you see %s, tell them I'm thriving."],
	"married":["%s snores. I wouldn't change it. I have asked, though.","%s and I had a disagreement. I apologised, once I'd found out for what.","%s says I never listen. At least, I think that was it."],
	"parent":["%s said a first word today. It was 'no'.","%s has my eyes. I'd like them back; I haven't slept."],
	"old":["I remember when all this was weeds. I was a weed.","At my age you don't grow old, you ripen.","I've buried three kings and a very good hat."],
	"rich":["I bought a second chair. I haven't decided who for.","Money doesn't change you. It just introduces you to your cousins."],
	"poor":["I've three coins and a cough. Would you like a coin?","I'm not poor. I'm between fortunes."],
	"gift":["That gift of yours, sire. I've hidden it so well that I may never see it again.","I told everyone about your gift. Now everyone's being nice to me. Is it a trap?"],
	"first":["So this is it? A house, a field and you. I've started with less, but not much less.","I'll take the bed by the window. I'll take the bed. Is there a window?"]}

static func moods(p:Dictionary, c) -> Array:
	var t=c.town
	var out: Array=[]
	if p.hunger>=65 or t.food<6: out.append("hungry")
	if p.health<45: out.append("sick")
	if p.happiness<35: out.append("sad")
	if p.happiness>=88: out.append("happy")
	if c.court.state.tax==3 and p.age>=16: out.append("tax")
	if c.court.state.crimes>=3: out.append("crime")
	if t.season=="Winter": out.append("winter")
	if t.weather=="Rain": out.append("rain")
	if t.weather=="Thunder": out.append("storm")
	if t.hour>=20 or t.hour<5: out.append("night")
	for r in c.realms.realms:
		if r.pact=="War":
			out.append("war")
			break
	if p.age>=65: out.append("old")
	if p.wealth>=150: out.append("rich")
	if p.wealth<5 and p.age>=16: out.append("poor")
	if p.has("partner"): out.append("married")
	if p.has("child"): out.append("parent")
	if p.get("feud",false) and p.friend<t.people.size(): out.append("feud")
	for memory in p.memories:
		if "gift" in memory:
			out.append("gift")
			break
	if t.bare: out.append("first")
	return out

## Everything this person could truthfully say right now.
static func lines(p:Dictionary, c) -> Array:
	var out: Array=[]
	for m in moods(p,c):
		var name: String=""
		if m=="married": name=p.partner
		elif m=="parent": name=p.child
		elif m=="feud": name=c.town.people[p.friend].name
		for s in NOW[m]:
			out.append(s%name if "%s" in s else s)
	if p.age>=16:
		out.append_array(TRAITS.get(p.trait,[]))
	out.append_array(JOBS.get(p.job if p.age>=16 else "Child",JOBS.Settler))
	return out

## The same person says the same thing until the hour turns or you ask again.
static func say(p:Dictionary, c, turn:int=0) -> String:
	var all:=lines(p,c)
	var start: int=absi(hash(p.name))+c.town.day*7+c.town.hour/6
	return all[(start+turn*5)%all.size()] if all.size()%5 else all[(start+turn*7)%all.size()]
