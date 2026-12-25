extends RefCounted
## The other look: the medieval paper-craft pack. Settings turns it on; nothing about it is saved in a kingdom.
## Pictures come from paper_table.gd, which tools/godot-art/paper.py writes. Whoever moves is a figure of the rig library.
const Table=preload("res://paper_table.gd")
const Marionette=preload("res://marionette.gd")
const TREES={"oak":"oak","pine":"pine","rocks":"rocks"}
const PIECES={"statue":"statue","rock":"rocks","crystal":"crystals","gold":"gold_bars"}
const ICONS={2:"logs",6:"crossed_swords",13:"potion_blue"}
const LOOT={"heal":"potion_red","swift":"potion_green"}
const TOOLS={"axe":"axe","pick":"pickaxe"}
static var on:=false
static var cells:={}

static func has(name) -> bool:
	return on and name!=null and Table.CELLS.has(name)

static func tile(name:String) -> AtlasTexture:
	if not cells.has(name):
		var a: Array=Table.CELLS[name]
		var t:=AtlasTexture.new()
		t.atlas=load("res://art/paper.webp")
		t.region=Rect2(a[0],a[1],a[2],a[3])
		t.filter_clip=true
		if Table.CAST.has(name): t.set_meta("paper",name)
		cells[name]=t
	return cells[name]

## The same animal with one of the coats of the farm. Pictures without a skeleton stay as they are and are only tinted.
static func coated(tex, coat:int):
	if coat==0 or not on or not Marionette.HERD.has(tex.get_meta("paper","")): return tex
	var id:="%s coat %d"%[tex.get_meta("paper"),coat]
	if not cells.has(id):
		cells[id]=tex.duplicate()
		cells[id].set_meta("paper",tex.get_meta("paper"))
		cells[id].set_meta("coat",coat)
	return cells[id]

## A breed that is painted in its own colors needs no tint on top.
static func hide(tex, tint:Color) -> Color:
	return Color.WHITE if tex.get_meta("paper","")=="cow" and tex.has_meta("coat") else tint

## What marionette.gd should move instead of this picture: a citizen, a figure of the pack, or a painted animal the
## library has as well. Null: the picture moves itself.
static func rigged(tex):
	if tex is Dictionary or tex.has_meta("paper"): return tex
	var other=Marionette.WILD.get(tex.get_meta("rig",-1)) if on else null
	return standin(other) if other else null

static func standin(name:String) -> AtlasTexture:
	if not cells.has("rig "+name):
		var t:=AtlasTexture.new()
		t.set_meta("paper",name)
		cells["rig "+name]=t
	return cells["rig "+name]

static func figure(code:int):
	return tile(Table.FIGURES[code]) if on and Table.FIGURES.has(code) else null

## Reuse the pack's cutouts in the village AND the building book. Each entry
## gives the cell, centre x, baseline and width on a 256-square plot.
const PLOTS={
	"Farm":[["oak",59,197,112],["house",142,228,194,"fff0c4"],["cow",60,244,106],["hen",213,242,62]],
	"Market":[["war_tent",122,229,229],["market_woman",191,242,113],["gold_bars",50,247,71]],
	"Sawmill":[["pine",68,191,136],["house",148,225,184,"d8eee0"],["logs",69,242,125],["axe",190,240,82]],
	"Quarry":[["rocks",146,201,205],["rocks",77,238,148],["pickaxe",156,245,148]],
	# town_map.gd supplies a walking horse in front of these doors.
	"Stables":[["pine",191,215,130],["house",107,226,208,"ffdfc3"],["logs",48,242,82]],
	"Warehouse":[["house",79,194,148],["house",147,226,197],["logs",66,244,126],["gold_bars",196,245,78]],
	"Mage tower":[["barracks",126,229,220,"e9c3ff"],["crystals",65,245,99],["magic_orb",165,218,76]],
	"Church":[["house",126,227,207,"fff4e0"],["statue",54,244,102],["holy_cross",127,99,84]],
	"Town hall":[["oak",56,198,111],["castle",141,228,205],["fountain",64,246,112]],
	"Watchtower":[["pine",63,207,122],["barracks",139,233,222],["rocks",65,246,83]],
	"Frame":[["war_tent",136,228,210],["logs",74,243,134],["pickaxe",196,244,89]],
}
static var plots:={}

## One indexed mesh per arrangement, pointing directly into the same atlas.
## Keep square proportions, transparent edges and the original foot pivot.
static func arrangement(kind:String) -> MeshTexture:
	if plots.has(kind): return plots[kind]
	var atlas:=tile(PLOTS[kind][0][0]).atlas
	var points:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	for part in PLOTS[kind]:
		var region:=tile(part[0]).region.grow(-0.5)
		var start:=points.size()
		var origin: Vector2=Vector2(part[1],part[2])-Vector2(0.5,0.945)*part[3]
		for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			points.append(origin+corner*part[3])
			uv.append((region.position+region.size*corner)/atlas.get_size())
			colors.append(Color(part[4]) if part.size()>4 else Color.WHITE)
		for offset in [0,1,2,0,2,3]: indices.append(start+offset)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var texture:=MeshTexture.new()
	texture.mesh=mesh
	texture.base_texture=atlas
	texture.image_size=Vector2(256,256)
	plots[kind]=texture
	return texture

static func house(kind:String):
	if not on: return null
	if PLOTS.has(kind): return arrangement(kind)
	return tile(Table.HOUSES[kind]) if Table.HOUSES.has(kind) else null

static func pick(table:Dictionary, key):
	return tile(table[key]) if on and table.has(key) else null

static func forget():
	plots.clear()
