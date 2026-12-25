extends RefCounted
## The other look: the medieval paper-craft pack. Settings turns it on; nothing about it is saved in a kingdom.
## Pictures and frames come from paper_table.gd, which tools/godot-art/paper.py writes.
const Table=preload("res://paper_table.gd")
const TREES={"oak":"oak","pine":"pine","rocks":"rocks"}
const PIECES={"statue":"statue","rock":"rocks","crystal":"crystals","gold":"gold_bars"}
const ICONS={2:"logs",6:"crossed_swords",13:"potion_blue"}
const LOOT={"heal":"potion_red","swift":"potion_green"}
const TOOLS={"axe":"axe","pick":"pickaxe"}
## Where a hat and a scarf sit on the animals that may wear them, from the foot, and how wide a hat is.
const SEATS={"cat":[2,-103,8,-50,62],"wolf":[36,-122,20,-60,66]}
static var on:=false
static var cells:={}
static var sheets:={}

static func has(name) -> bool:
	return on and name!=null and Table.CELLS.has(name)

static func tile(name:String) -> AtlasTexture:
	if not cells.has(name):
		var a: Array=Table.CELLS[name]
		var t:=AtlasTexture.new()
		t.atlas=load("res://art/paper.webp")
		t.region=Rect2(a[0],a[1],a[2],a[3])
		t.filter_clip=true
		if Table.MOVES.has(name): t.set_meta("paper",name)
		cells[name]=t
	return cells[name]

static func figure(code:int):
	return tile(Table.FIGURES[code]) if on and Table.FIGURES.has(code) else null

static func house(kind:String):
	return tile(Table.HOUSES[kind]) if on and Table.HOUSES.has(kind) else null

static func pick(table:Dictionary, key):
	return tile(table[key]) if on and table.has(key) else null

## Only the figures that are really on the screen take up memory.
static func sheet(name:String) -> Texture2D:
	if not sheets.has(name): sheets[name]=load("res://art/paper_%s.webp"%name)
	return sheets[name]

static func forget():
	sheets.clear()

## Which frame shows this pose. The blow lands on the frame that was drawn for it, at a swing of one half.
static func frame_of(name:String, pose:String, swing:float, beat:float, stride:float, time:float) -> Array:
	var moves: Dictionary=Table.MOVES[name]
	if swing>0.0:
		var hit: int=moves.hit
		var last: int=moves.action.size()-1
		return moves.action[clampi(int(swing*2.0*hit),0,hit-1) if swing<0.5 else clampi(hit+int((swing-0.5)*2.0*(last-hit+1)),hit,last)]
	match pose:
		"Casting","Crouched": return moves.action[2]
		"Blocking": return moves.action[1]
		"Leaping": return moves.action[moves.hit]
		"Eating": return moves.action[2+int(fposmod(time*3.0,4.0))]
		"Sleeping","Fallen","Rolling": return moves.idle[0]
	if stride>0.12: return moves.walk[int(fposmod(beat/TAU,1.0)*moves.walk.size())%moves.walk.size()]
	return moves.idle[int(fposmod(time*6.0+beat,moves.idle.size()))%moves.idle.size()]
