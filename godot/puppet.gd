extends RefCounted
## One painted drawing bent like a paper puppet: legs step, the back leans, the head nods, the arm reaches.
## Every figure keeps its last pose here, and each new pose is eased into, never switched to.
const Rig=preload("res://rig.gd")
const BODIES=[preload("res://art/rig_body0.webp"),preload("res://art/rig_body1.webp"),preload("res://art/rig_body2.webp"),preload("res://art/rig_body3.webp")]
const PARTS=preload("res://art/rig_parts.webp")
const COLS:=4
const ROWS:=6
# stride, step rate, lean, squash, nod, reach, sway, sway rate, tilt, hop
const POSES={
	"Idle":[0.0,0.0,0.0,1.0,0.0,0.0,0.018,2.2,0.0,0.0],
	"Walking":[1.0,8.4,0.0,1.0,0.0,0.0,0.0,4.0,0.0,0.022],
	"Running":[1.4,12.0,0.0,1.0,0.0,0.0,0.0,5.0,0.0,0.040],
	"Riding":[0.0,0.0,0.0,0.98,0.0,0.0,0.0,9.0,0.0,0.03],
	"Working":[0.0,0.0,0.08,0.98,0.05,0.06,0.10,5.2,0.0,0.0],
	"Eating":[0.0,0.0,0.03,0.97,0.10,0.05,0.045,6.5,0.0,0.0],
	"Talking":[0.0,0.0,0.03,1.0,0.03,0.05,0.05,5.0,0.0,0.0],
	"Listening":[0.0,0.0,0.05,1.0,0.05,0.0,0.02,3.0,0.03,0.0],
	"Reading":[0.0,0.0,0.02,0.98,0.09,0.02,0.02,1.7,0.0,0.0],
	"Celebrating":[0.3,8.0,0.0,1.03,-0.06,0.09,0.06,9.0,0.0,0.17],
	"Playing":[1.3,12.0,0.0,1.0,0.0,0.0,0.0,8.0,0.0,0.11],
	"Sad":[0.0,0.0,0.09,0.93,0.15,0.0,0.015,1.6,0.0,0.0],
	"Sleeping":[0.0,0.0,0.0,0.80,0.12,0.0,0.03,1.5,0.0,0.0],
	"Blocking":[0.0,0.0,-0.07,0.90,0.06,-0.04,0.015,3.0,0.0,0.0],
	"Dodging":[0.6,10.0,-0.26,0.84,0.0,-0.05,0.0,1.0,-0.28,0.10],
	"Casting":[0.0,0.0,-0.09,1.05,-0.10,0.12,0.05,7.0,0.0,0.07],
	"Fallen":[0.0,0.0,0.0,0.94,0.0,0.0,0.0,1.0,1.45,0.0]}
var state:={}
var indices:=PackedInt32Array()
var us:=PackedFloat32Array()
var vs:=PackedFloat32Array()
var now:=0.0
var step_dt:=0.016
## Where the working hand ended up in the last drawing, and how the arm is turned.
var hand:=Vector2.ZERO
var arm:=0.0

func _init():
	for r in ROWS+1:
		for k in COLS+1:
			us.append(float(k)/COLS-0.5)
			vs.append(1.0-float(r)/ROWS)
	for r in ROWS:
		for k in COLS:
			var a:=r*(COLS+1)+k
			indices.append_array([a,a+1,a+COLS+1,a+1,a+COLS+2,a+COLS+1])

func tick(dt:float, time:float):
	step_dt=dt
	now=time

func forget():
	state.clear()

## A new fight brings new soldiers. The ruler and the pets keep the pose they walked in with.
func forget_soldiers():
	for key in state.keys():
		if str(key).begins_with("war"):
			state.erase(key)

func recall(key, face:float, pose:String) -> Dictionary:
	if not state.has(key):
		state[key]={"p":POSES.get(pose,POSES.Idle).duplicate(),"face":face,"beat":randf()*6.0,"wave":randf()*6.0,"seen":now}
	var s: Dictionary=state[key]
	var dt:=clampf(now-s.seen,0.0,0.1)
	s.seen=now
	var goal: Array=POSES.get(pose,POSES.Idle)
	var k:=1.0-exp(-dt*(16.0 if pose in ["Dodging","Fallen","Casting"] else 8.5))
	var p: Array=s.p
	for i in 10:
		p[i]+=(goal[i]-p[i])*k
	s.beat+=dt*maxf(p[1],0.0)
	s.wave+=dt*p[7]
	s.face=move_toward(s.face,signf(face),dt*24.0)
	return s

## swing runs 0..1 through one blow: draw back, strike, settle. baby 0..1 makes a big head on a small body.
func draw(canvas:CanvasItem, tex:AtlasTexture, at:Vector2, size:float, key, pose:String, face:float, tint:=Color.WHITE, swing:=0.0, hurt:=0.0, baby:=0.0):
	var s:=recall(key,face,pose)
	var p: Array=s.p
	var turn: float=s.face
	if absf(turn)<0.55:          # a quick turn, never a sliver of paper
		turn=0.55*(1.0 if face>=0 else -1.0)
	var wave: float=sin(s.wave)
	var blow:=0.0
	if swing>0.0:
		if swing<0.38:
			blow=-0.75*sin(swing/0.38*PI*0.5)
		elif swing<0.56:
			blow=lerpf(-0.75,1.0,(swing-0.38)/0.18)
		else:
			blow=1.0-smoothstep(0.0,1.0,(swing-0.56)/0.44)
	var lean: float=p[2]+p[6]*wave*0.55+blow*0.21-hurt*0.6
	var squash: float=p[3]*(1.0+0.014*sin(now*2.6+s.beat*0.1))-0.05*absf(blow)+p[6]*0.16*wave
	var nod: float=p[4]+p[6]*0.4*wave+hurt*0.25
	var reach: float=p[5]+p[6]*0.5*wave+blow*0.17
	var stride: float=p[0]
	var lift: float=p[9]*absf(sin(s.beat*0.5 if p[0]<0.05 else s.beat))*size
	if p[0]<0.05 and p[9]>0.01:
		lift=p[9]*(0.6+0.4*wave)*size
	var tilt: float=p[8]*signf(turn)
	at.x+=(blow*0.20-hurt*0.5)*size*signf(turn)
	at.y+=size*0.055          # the drawings leave a little air under the feet
	var rig: Dictionary=Rig.FIGURES.get(tex.get_meta("rig",-1),{})
	if stride>0.05:
		if tex.has_meta("hop"):       # rabbits, cats and birds go in bounds
			lift=absf(sin(s.beat*0.75))*0.13*minf(stride,1.0)*size
			squash*=1.0-0.06*absf(cos(s.beat*0.75))*minf(stride,1.0)
		elif rig:                     # highest as one foot passes the other
			lift=p[9]*absf(cos(s.beat))*size
	var ca:=cos(tilt)
	var sa:=sin(tilt)
	var sn:=sin(s.beat)
	var cs:=cos(s.beat)
	var pts:=PackedVector2Array()
	pts.resize(us.size())
	var uvs:=PackedVector2Array()
	uvs.resize(us.size())
	var region:=tex.region
	var sheet: Texture2D=tex.atlas
	if rig:
		var n: int=rig.body
		sheet=BODIES[n/16]
		region=Rect2(n%4*256+1,n%16/4*256+1,254,254)
	var whole:=sheet.get_size()
	var o:=region.position/whole
	var e:=region.size/whole
	bend=[nod,reach,lean,squash,turn,size,at,ca,sa,lift,baby]
	if rig:
		var legs: Array=rig.legs
		var gallop: bool=legs.size()==4 and stride>1.2
		for i in legs.size():
			var l: Array=legs[i]
			var beat: float=s.beat+(l[8]*PI if not gallop else ([0.5,3.4,0.0,3.0][i]))
			var far: bool=i*2<legs.size()
			var way: float=sin(beat)*stride
			var up: float=maxf(0.0,cos(beat))*stride
			limb(canvas,l,-way*deg_to_rad(21.0 if legs.size()==2 else 17.0),Vector2(way*6.5,-up*8.5),Color(tint.r*0.80,tint.g*0.78,tint.b*0.82,tint.a) if far and stride>0.05 else tint)
	for i in us.size():
		var u:=us[i]
		var v:=vs[i]
		uvs[i]=Vector2(o.x+(u+0.5)*e.x,o.y+(1.0-v)*e.y)
		var x:=u
		var y:=v
		if v<0.36 and stride>0.01 and not rig:
			var leg:=clampf(u*5.0,-1.0,1.0)
			var low:=(0.36-v)/0.36
			x+=leg*sn*stride*low*0.085
			y+=maxf(0.0,cs*leg)*stride*low*0.075
		if baby>0.0:
			if v>0.44:
				x*=1.0+0.20*baby
				y=0.44+(v-0.44)*(1.0+0.16*baby)
			y-=minf(v,0.44)*0.26*baby
		if v>0.5:
			x+=nod*(v-0.5)*1.1
			y-=absf(nod)*(v-0.5)*0.22
		if u>0.05 and v>0.12 and v<0.85:
			x+=reach*(u*1.7)*sin((v-0.12)/0.73*PI)
		x+=lean*v*v*0.9
		y*=squash
		x*=2.0-squash if squash<1.0 else 1.0
		var px:=x*turn*size
		var py:=-y*size
		pts[i]=at+Vector2(px*ca-py*sa,px*sa+py*ca-lift)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),indices,pts,PackedColorArray([tint]),uvs,PackedInt32Array(),PackedFloat32Array(),sheet.get_rid())
	hand=at+Vector2((0.19+reach*0.42+lean*0.11)*turn*size,-0.30*squash*size-lift)
	arm=(blow*1.55-0.25*absf(minf(blow,0.0))+p[6]*wave*2.4+lean*0.5)*signf(turn)
	if rig and rig.arm.size()>0:
		var a: Array=rig.arm
		var hangs: bool=a.size()>12
		var raise: float=a[8]*maxf(0.0,-blow)*1.25+a[9]*maxf(0.0,blow)
		if pose=="Casting" and blow==0.0: raise=a[8]*0.8+6.0*wave
		if pose=="Blocking": raise=a[8]*0.3
		raise+=sin(s.beat)*stride*(16.0 if hangs else 3.5)+p[6]*wave*60.0
		limb(canvas,a,deg_to_rad(raise),Vector2(a[10]*maxf(0.0,blow),0),tint,true)
		if hangs:
			hand=joint+(Vector2((a[11]-a[6])*turn,(a[12]-a[7])*squash)*size/254.0).rotated(deg_to_rad(raise)*signf(turn))

var bend: Array=[]
var joint:=Vector2.ZERO

## Where a point of the painting (in its 256-pixel cell) ends up on the screen, bent like the rest of the body.
func place(q:Vector2, still:bool) -> Vector2:
	var x:=(q.x-1.0)/254.0-0.5
	var v:=1.0-(q.y-1.0)/254.0
	var y:=v
	var baby: float=bend[10]
	if baby>0.0:
		if v>0.44:
			x*=1.0+0.20*baby
			y=0.44+(v-0.44)*(1.0+0.16*baby)
		y-=minf(v,0.44)*0.26*baby
	if not still:
		if v>0.5: x+=bend[0]*(v-0.5)*1.1
		x+=bend[1]*0.34*sin(clampf((v-0.12)/0.73,0,1)*PI)
	x+=bend[2]*v*v*0.9
	y*=bend[3]
	if bend[3]<1.0: x*=2.0-bend[3]
	var px: float=x*bend[4]*bend[5]
	var py: float=-y*bend[5]
	return bend[6]+Vector2(px*bend[7]-py*bend[8],px*bend[8]+py*bend[7]-bend[9])

## One cut-out piece turned about its joint. Legs bend with the body; an arm keeps its own shape.
func limb(canvas:CanvasItem, l:Array, angle:float, shift:Vector2, tint:Color, arm_like:=false):
	var pivot:=Vector2(l[6],l[7])
	var c:=cos(angle)
	var s:=sin(angle)
	var pts:=PackedVector2Array()
	if arm_like: joint=place(pivot,false)+Vector2(shift.x*signf(bend[4]),shift.y)*bend[5]/254.0
	for q in [Vector2(l[4],l[5]),Vector2(l[4]+l[2],l[5]),Vector2(l[4]+l[2],l[5]+l[3]),Vector2(l[4],l[5]+l[3])]:
		var d: Vector2=q-pivot
		d=Vector2(d.x*c-d.y*s,d.x*s+d.y*c)
		if arm_like:
			d=Vector2(d.x*bend[4],d.y*bend[3])*bend[5]/254.0
			pts.append(joint+Vector2(d.x*bend[7]-d.y*bend[8],d.x*bend[8]+d.y*bend[7]))
		else:
			pts.append(place(pivot+d+shift,true))
	var whole:=PARTS.get_size()
	var o:=Vector2(l[0],l[1])/whole
	var e:=Vector2(l[0]+l[2],l[1]+l[3])/whole
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),PackedInt32Array([0,1,2,0,2,3]),pts,PackedColorArray([tint]),PackedVector2Array([o,Vector2(e.x,o.y),e,Vector2(o.x,e.y)]),PackedInt32Array(),PackedFloat32Array(),PARTS.get_rid())

## A plain picture whose top sways and whose foot stays put. For trees, banners and grass.
func sway(canvas:CanvasItem, tex:AtlasTexture, at:Vector2, size:Vector2, bend:float, tint:=Color.WHITE, flip:=1.0):
	var whole:=tex.atlas.get_size()
	var a:=tex.region.position/whole
	var b:=tex.region.end/whole
	var w:=size.x*0.5*flip
	canvas.draw_primitive(PackedVector2Array([at+Vector2(-w+bend,-size.y),at+Vector2(w+bend,-size.y),at+Vector2(w,0),at+Vector2(-w,0)]),PackedColorArray([tint,tint,tint,tint]),PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]),tex.atlas)
