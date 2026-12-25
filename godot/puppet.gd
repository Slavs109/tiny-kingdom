extends RefCounted
## One painted drawing bent like a paper puppet: legs step, the back leans, the head nods, the arm reaches.
## Every figure keeps its last pose here, and each new pose is eased into, never switched to.
const Rig=preload("res://rig.gd")
const Paper=preload("res://papercraft.gd")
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
	"Waving":[0.0,0.0,0.0,1.0,-0.03,0.0,0.03,5.0,0.0,0.0],
	"Sitting":[0.0,0.0,0.0,1.0,0.02,0.0,0.015,1.8,0.0,0.0],
	"Kneeling":[0.0,0.0,0.03,1.0,-0.08,0.0,0.01,1.8,0.0,0.0],
	"Dancing":[0.55,7.0,0.0,1.02,0.0,0.0,0.07,7.0,0.0,0.07],
	"Embrace":[0.0,0.0,0.07,1.0,0.05,0.0,0.012,1.6,0.0,0.0],
	"Ready":[0.0,0.0,0.045,0.965,0.03,0.02,0.022,4.7,0.0,0.014],
	"Crouched":[0.0,0.0,0.13,0.84,0.02,-0.05,0.012,9.0,0.0,0.0],
	"Staggered":[0.0,0.0,-0.17,0.95,-0.12,-0.03,0.07,7.5,-0.10,0.0],
	"Leaping":[0.7,3.0,0.22,1.07,-0.05,0.10,0.0,1.0,0.16,0.0],
	"Rolling":[0.0,0.0,0.0,0.96,0.0,0.0,0.09,9.0,3.05,0.06],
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

## Small figures far below need fewer folds than a hero in close-up.
var fine: Array=[]
var plain: Array=[]
func _init():
	fine=weave(COLS,ROWS)
	plain=weave(2,3)
	us=fine[0]
	vs=fine[1]
	indices=fine[2]

static func weave(cols:int, rows:int) -> Array:
	var u:=PackedFloat32Array()
	var v:=PackedFloat32Array()
	var ids:=PackedInt32Array()
	for r in rows+1:
		for k in cols+1:
			u.append(float(k)/cols-0.5)
			v.append(1.0-float(r)/rows)
	for r in rows:
		for k in cols:
			var a:=r*(cols+1)+k
			ids.append_array([a,a+1,a+cols+1,a+1,a+cols+2,a+cols+1])
	return [u,v,ids]

## In a crowd every small figure is worked out on every second picture and only carried along in between.
var tape:={}
var reel=null
var thrift:=false
var beat_:=0
var period:=2
func replay(canvas:CanvasItem, key, at:Vector2) -> bool:
	var was=tape.get(key)
	if was==null or was[1]<=beat_-period: return false
	var by: Vector2=at-was[0]
	var on:=canvas.get_canvas_item()
	RenderingServer.canvas_item_add_set_transform(on,Transform2D(0.0,by))
	for q in was[2]: RenderingServer.canvas_item_add_triangle_array(on,q[0],q[1],q[2],q[3],NO_BONES,NO_WEIGHTS,q[4])
	RenderingServer.canvas_item_add_set_transform(on,Transform2D.IDENTITY)
	hand=was[3]+by
	near_hand=was[4]+by
	arm=was[5]
	tex_id=was[6]
	return true
static var NO_BONES:=PackedInt32Array()
static var NO_WEIGHTS:=PackedFloat32Array()

func paint(on:RID, ids:PackedInt32Array, pts:PackedVector2Array, tint:PackedColorArray, uvs:PackedVector2Array, sheet:RID):
	RenderingServer.canvas_item_add_triangle_array(on,ids,pts,tint,uvs,NO_BONES,NO_WEIGHTS,sheet)
	if reel!=null: reel.append([ids,pts,tint,uvs,sheet])

func tick(dt:float, time:float):
	step_dt=dt
	beat_+=1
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
		state[key]={"p":POSES.get(pose,POSES.Idle).duplicate(),"face":face,"beat":randf()*6.0,"wave":randf()*6.0,"seen":now,
			"pace":0.0,"slow":0.0,"whip":0.0,"nod":0.0,"raise":0.0,"blink":randf()*4.0,"own":randf()*9.0,"look":tex_id,"pop":0.0}
	var s: Dictionary=state[key]
	var dt:=clampf(now-s.seen,0.0,0.1)
	s.seen=now
	var goal: Array=POSES.get(pose,POSES.Idle)
	var k:=1.0-exp(-dt*(16.0 if pose in ["Dodging","Fallen","Casting","Blocking","Leaping","Staggered"] else 9.5))
	var p: Array=s.p
	for i in 10:
		p[i]+=(goal[i]-p[i])*k
	s.beat+=dt*maxf(p[1],0.0)*gait
	s.wave+=dt*p[7]
	s.face=move_toward(s.face,signf(face),dt*(9.0 if absf(s.face)>0.6 or signf(s.face)==signf(face) else 30.0))
	# Hair, tails and heads trail behind a start and swing on after a stop.
	s.slow+=((p[0]-s.pace)*130.0-s.slow*13.0)*dt
	s.pace+=s.slow*dt
	s.blink-=dt
	if s.blink<-0.13: s.blink=randf_range(1.6,5.2)
	if s.look!=tex_id:           # another drawing takes over: a small squash hides the change
		s.look=tex_id
		s.pop=1.0
	s.pop=maxf(0.0,s.pop-dt*5.5)
	return s

var tex_id:=0
var gait:=1.0
## What is in the hand decides how the arm works.
var manner:=""
## Which way a blow in battle travels: down, up, spin, thrust and the ways of wild things.
var style:=""

## One blow from 0 to 1: a slow wind-up with a held breath, a fast strike, a bounce, and back to rest.
func strike(t:float) -> float:
	if t<=0.0: return 0.0
	match manner:
		"broom","net": return 0.55*sin(t*TAU*2.0)
		"basket","sack": return 0.62*sin(t*PI)*(0.8+0.2*sin(t*TAU*2.0))
		"rod": return -0.45*smoothstep(0.0,0.2,t)+0.75*smoothstep(0.2,0.34,t)-0.30*smoothstep(0.6,1.0,t)
	match style:
		"up":        # the back stroke: low first, then up and across
			if t<0.38: return 0.80*smoothstep(0.0,0.30,t)
			if t<0.53: return lerpf(0.80,-0.95,pow((t-0.38)/0.15,1.6))
			return -0.95*(1.0-smoothstep(0.62,1.0,t))
		"spin","whirl":
			if t<0.34: return -1.15*smoothstep(0.0,0.34,t)
			if t<0.52: return lerpf(-1.15,1.35,pow((t-0.34)/0.18,1.7))
			return 1.35*(1.0-smoothstep(0.66,1.0,t))
		"slam","cleave","sweep":
			if t<0.36: return -1.25*smoothstep(0.0,0.36,t)
			if t<0.42: return -1.25-0.08*sin(t*160.0)
			if t<0.51: return lerpf(-1.25,1.45,pow((t-0.42)/0.09,2.0))
			return 1.45*(1.0-smoothstep(0.70,1.0,t))
		"thrust":
			if t<0.36: return -0.5*smoothstep(0.0,0.36,t)
			if t<0.50: return lerpf(-0.5,0.7,pow((t-0.36)/0.14,2.0))
			return 0.7*(1.0-smoothstep(0.58,1.0,t))
	if t<0.30: return -0.85*smoothstep(0.0,0.30,t)
	if t<0.40: return -0.85-0.06*sin((t-0.30)/0.10*PI)
	if t<0.53:
		var k:=(t-0.40)/0.13
		return lerpf(-0.85,1.10,k*k)
	if t<0.68: return 1.0+0.10*cos((t-0.53)/0.15*PI*1.5)*(1.0-(t-0.53)/0.15)-0.04*(t-0.53)/0.15
	return 0.96*(1.0-smoothstep(0.0,1.0,(t-0.68)/0.32))

## swing runs 0..1 through one blow: draw back, strike, settle. baby 0..1 makes a big head on a small body.
func draw(canvas:CanvasItem, tex, at:Vector2, size:float, key, pose:String, face:float, tint:=Color.WHITE, swing:=0.0, hurt:=0.0, baby:=0.0):
	if not tex is Dictionary and tex.has_meta("paper"):
		cutout(canvas,tex,at,size,key,pose,face,tint,swing,hurt)
		return
	var own: bool=tex is Dictionary
	var hops: bool=not own and tex.has_meta("hop")
	tex_id=tex.id if own else tex.get_meta("rig",-1)
	leaf=tex.tex if own else PARTS
	if own: size*=tex.size
	gait=tex.pace if own else 1.0
	var s:=recall(key,face,pose)
	var p: Array=s.p
	var turn: float=s.face
	if absf(turn)<0.55:          # a quick turn, never a sliver of paper
		turn=0.55*(1.0 if face>=0 else -1.0)
	var wave: float=sin(s.wave)
	var blow:=strike(swing)
	var lean: float=p[2]+p[6]*wave*0.55+blow*0.21-hurt*0.6
	var squash: float=p[3]*(1.0+0.014*sin(now*2.6+s.beat*0.1))-0.05*absf(blow)+p[6]*0.16*wave
	squash*=1.0-0.10*sin(s.pop*PI)
	var nod: float=p[4]+p[6]*0.4*wave+hurt*0.25
	var reach: float=p[5]+p[6]*0.5*wave+blow*0.17
	var stride: float=p[0]*(tex.swing if own else 1.0)
	var lift: float=p[9]*absf(sin(s.beat*0.5 if p[0]<0.05 else s.beat))*size
	if p[0]<0.05 and p[9]>0.01:
		lift=p[9]*(0.6+0.4*wave)*size
	var tilt: float=p[8]*signf(turn)
	at.x+=(blow*0.20-hurt*0.5)*size*signf(turn)
	at.y+=size*0.055          # the drawings leave a little air under the feet
	var rig: Dictionary=tex if own else Rig.FIGURES.get(tex_id,{})
	s["seat"]=lerpf(s.get("seat",0.0),1.0 if pose in ["Sitting","Kneeling"] else 0.0,1.0-exp(-step_dt*7.0))
	at.y+=s.seat*size*0.075
	at.y-=size*0.62*clampf((p[8]-1.5)/1.55,0,1)          # on his back, not under the floor
	var fidget:=0
	var fid:=0.0
	if own and pose=="Idle" and manner=="":       # small habits, each person in their own time
		var turn_: float=(now+s.own*5.3)/5.7
		fidget=absi(hash(int(turn_)*31+tex_id))%7
		fid=sin(clampf(fmod(turn_,1.0)*2.6,0,1)*PI)
		if fidget==3: lean+=0.03*fid
	if stride>0.05:
		if hops:       # rabbits, cats and birds go in bounds
			var leap:=fposmod(s.beat*0.26,1.0)      # crouch, spring, float, land
			var up:=clampf((leap-0.22)/0.62,0.0,1.0)
			lift=4.0*up*(1.0-up)*0.17*minf(stride,1.0)*size
			squash*=1.0+(0.09*sin(up*PI) if up>0.0 and up<1.0 else -0.11*sin(clampf(leap/0.22,0,1)*PI))*minf(stride,1.0)
			tilt+=(-0.20*cos(up*PI) if up>0.0 and up<1.0 else 0.0)*signf(turn)*minf(stride,1.0)
		elif rig:                     # highest as one foot passes the other
			lift=p[9]*(0.5+0.5*cos(s.beat*2.0))*size
			if rig.legs.size()==4 and stride>1.2:      # a gallop rocks from the hind legs to the front
				tilt+=0.075*sin(s.beat+0.6)*signf(turn)
				lift+=0.045*maxf(0.0,sin(s.beat-0.9))*size
	var ca:=cos(tilt)
	var sa:=sin(tilt)
	var sn:=sin(s.beat)
	var cs:=cos(s.beat)
	var weave_: Array=plain if thrift and own else fine
	us=weave_[0]
	vs=weave_[1]
	indices=weave_[2]
	var pts:=PackedVector2Array()
	pts.resize(us.size())
	var uvs:=PackedVector2Array()
	uvs.resize(us.size())
	var region: Rect2=tex.from if own else tex.region
	var sheet: Texture2D=tex.tex if own else tex.atlas
	var cell: Rect2=tex.cell if own else Rect2(1,1,254,254)
	if rig and not own:
		var n: int=rig.body
		sheet=BODIES[n/16]
		region=Rect2(n%4*256+1,n%16/4*256+1,254,254)
	var whole:=sheet.get_size()
	var o:=region.position/whole
	var e:=region.size/whole
	var crown: Array=rig.get("head",[])
	var shear:=nod if crown.is_empty() else nod*0.25
	bend=[shear,reach,lean,squash,turn,size,at,ca,sa,lift,baby]
	var drag: float=clampf(p[0]-s.pace,-1.5,1.5)       # pulled back on a start, thrown forward on a stop
	var beast: bool=rig and rig.legs.size()>2 or hops or tex_id==27
	if own:            # what hangs behind: a cape in the wind, long hair that follows the head
		if rig.has("cape"): limb(canvas,rig.cape,deg_to_rad(2.2*sin(now*1.5+s.own)+stride*(9.0+4.0*sin(s.beat*2.0-0.8))+drag*12.0),Vector2.ZERO,tint,true)
		if rig.has("mane"): limb(canvas,rig.mane,deg_to_rad(s.nod+1.5*sin(now*1.3+s.own)+stride*(4.0+2.5*sin(s.beat*2.0-1.1))+drag*9.0),Vector2(0,0.9*sin(now*2.6+s.own)),tint,true)
	if rig.has("tail"):
		var wag: float=5.0*sin(now*1.7+s.own)+stride*8.0*sin(s.beat*(2.0 if tex_id!=27 else 1.0)-0.8)+drag*14.0
		if tex_id>=64 and tex_id<100: wag=(17.0 if pose in ["Playing","Celebrating","Idle"] else 9.0)*sin(now*(15.0 if pose!="Idle" else 8.0)+s.own)
		if pose=="Sleeping": wag=2.0*sin(now*1.1)
		limb(canvas,rig.tail,deg_to_rad(wag),Vector2.ZERO,tint,true)
	if rig:
		var legs: Array=rig.legs
		var gallop: bool=legs.size()==4 and stride>1.2
		for i in legs.size():
			var l: Array=legs[i]
			var beat: float=s.beat+(l[8]*PI if not gallop else ([0.5,3.4,0.0,3.0][i]))
			var far: bool=i*2<legs.size()
			var way: float=(sin(beat)+0.16*sin(beat*2.0))*stride
			var up: float=maxf(0.0,cos(beat))*stride
			var fold_: float=0.0
			if s.seat>0.02 and legs.size()==2:
				fold_=s.seat*(deg_to_rad(-68.0) if pose!="Kneeling" else deg_to_rad((-62.0 if i==1 else 58.0) if not own else (-34.0 if i==1 else 62.0)))
			limb(canvas,l,fold_-way*deg_to_rad(20.0 if legs.size()==2 else 16.0),Vector2(way*6.5,-up*7.5),(Color(tint.r*0.80,tint.g*0.78,tint.b*0.82,tint.a) if far and stride>0.05 else tint),false,deg_to_rad(maxf(0.0,cos(beat-0.55))*stride*(30.0 if legs.size()==2 else 38.0))-(fold_*(0.9 if pose!="Kneeling" else 0.4) if not own else 0.0))
	for i in us.size():
		var u:=(cell.position.x+(us[i]+0.5)*cell.size.x-1.0)/254.0-0.5
		var v:=1.0-(cell.position.y+(1.0-vs[i])*cell.size.y-1.0)/254.0
		uvs[i]=Vector2(o.x+(us[i]+0.5)*e.x,o.y+(1.0-vs[i])*e.y)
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
			x+=shear*(v-0.5)*1.1
			y-=absf(shear)*(v-0.5)*0.22
		elif u<-0.1 and stride+absf(drag)>0.02:       # the back of a cloak or skirt ripples
			x+=(u+0.1)*(0.10*stride*(1.0+0.6*sin(s.beat*2.0+v*9.0))+0.12*drag)
			y+=(-u-0.1)*0.09*stride*sin(s.beat*2.0+u*8.0)
		if u>0.05 and v>0.12 and v<0.85:
			x+=reach*(u*1.7)*sin((v-0.12)/0.73*PI)
		x+=lean*v*v*0.9
		y*=squash
		x*=2.0-squash if squash<1.0 else 1.0
		var px:=x*turn*size
		var py:=-y*size
		pts[i]=at+Vector2(px*ca-py*sa,px*sa+py*ca-lift)
	paint(canvas.get_canvas_item(),indices,pts,PackedColorArray([tint]),uvs,sheet.get_rid())
	hand=at+Vector2((0.19+reach*0.42+lean*0.11)*turn*size,-0.30*squash*size-lift)
	arm=(blow*1.55-0.25*absf(minf(blow,0.0))+p[6]*wave*2.4+lean*0.5)*signf(turn)
	if rig.is_empty():
		return
	if rig.has("wing"):
		var beatw: float=now*(1.6+5.5*clampf(stride+absf(blow)+hurt*4.0,0,1))+s.own
		limb(canvas,rig.wing,deg_to_rad(5.0*sin(beatw)+clampf(stride+absf(blow),0,1)*13.0*sin(beatw)),Vector2.ZERO,tint,true)
	# what the arms are busy with: how far each is raised, before the walk swings them
	var hold:=0.0
	var hold2:=0.0
	if own:
		match manner:
			"bread","logs","stone","sack","apples2","crate": hold=-58.0; hold2=-52.0
			"book": hold=-74.0; hold2=-66.0
			"mug": hold=-62.0+(-46.0*maxf(0.0,sin(now*0.9+s.own)-0.55)*2.2 if stride<0.1 else 0.0)
			"flowers","wheat","ring": hold=-60.0
			"lantern","umbrella": hold=-72.0 if manner=="lantern" else -96.0
			"apples","basket","purse","egg": hold=-14.0
			"stick","staff","hoe","broom","spear": hold=-34.0 if swing<=0.0 else 0.0
			"axe","pick","hammer","rod": hold=-40.0 if swing<=0.0 else 0.0
		match pose:
			"Waving": hold=-150.0+16.0*sin(now*11.0)
			"Embrace": hold=-84.0; hold2=-76.0
			"Dancing": hold=-100.0+34.0*sin(s.beat); hold2=-100.0-34.0*sin(s.beat)
			"Celebrating": hold=-142.0+16.0*sin(now*9.0+s.own); hold2=-138.0+16.0*sin(now*9.0+s.own+1.0)
			"Kneeling": hold=-78.0
			"Eating": hold=-70.0-36.0*maxf(0.0,sin(now*2.2+s.own))
			"Reading": hold=-74.0; hold2=-66.0
			"Talking":
				if hold==0.0: hold=-30.0-34.0*absf(sin(now*2.3+s.own))*maxf(0.0,sin(now*0.9+s.own))
				hold2=-26.0*maxf(0.0,sin(now*1.4+s.own*3.0))
			"Sitting": hold=minf(hold,-30.0); hold2=-26.0
		if fidget==1: hold=-148.0*fid        # scratches the head
		if fidget==2: hold=-150.0*fid; hold2=-150.0*fid     # stretches
		if fidget==4: hold2=-62.0*fid        # looks at the hands
		if fidget==5: hold=-58.0*fid; hold2=-58.0*fid
		if swing>0.0 and manner in ["axe","pick","hoe","broom","rod"]: hold2=-120.0*maxf(0.0,-blow)*0.9-46.0*maxf(0.0,blow)
	near_hand=at
	if rig.has("near"):
		var idle_: float=-sin(s.beat)*stride*19.0+p[6]*wave*40.0+drag*9.0+1.5*sin(now*1.3+s.own)
		var goal2: float=hold2+idle_*(1.0 if hold2>-20.0 else 0.25)+(blow*-14.0 if not own else 0.0)
		s["second"]=lerpf(s.get("second",0.0),goal2,1.0-exp(-step_dt*(40.0 if swing>0.0 else 11.0)))
		limb(canvas,rig.near,deg_to_rad(s.second),Vector2.ZERO,tint,true)
		if own:
			near_hand=joint+(Vector2((rig.near[8]-rig.near[6])*turn,(rig.near[9]-rig.near[7])*squash)*size/254.0).rotated(deg_to_rad(s.second)*signf(turn))
	if crown.size()>0:
		# The head has a life of its own: it looks about, keeps time while walking, chews, chats and follows the blow.
		var tip: float=1.6*sin(now*0.83+s.own)+1.1*sin(now*1.9+s.own*2.0)
		var dip:=Vector2(0,0.9*sin(now*2.6+s.own))
		tip+=stride*(1.9 if not beast else 3.4)*sin(s.beat*2.0-0.7)-drag*5.0
		tip+=nod*(62.0 if not beast else 40.0)+blow*(7.0 if not beast else 0.0)-hurt*42.0
		dip.y+=stride*1.5*cos(s.beat*2.0-0.5)
		match pose:
			"Talking": tip+=3.4*sin(now*7.3+s.own)*absf(sin(now*2.1+s.own)); dip.y-=1.8*absf(sin(now*7.3+s.own))
			"Listening": tip+=3.0*maxf(0.0,sin(now*2.4+s.own))
			"Eating": tip+=(17.0 if beast else 3.0)+2.6*sin(now*9.0+s.own); dip+=Vector2(3,9) if beast else Vector2.ZERO
			"Reading": tip+=2.4*sin(now*0.9+s.own)
			"Celebrating": tip-=5.0+3.0*sin(now*8.0+s.own)
			"Working": tip+=3.0*sin(s.wave)*float(swing==0.0)
		if beast and absf(blow)>0.01 and rig.arm.is_empty():       # beasts strike with their jaws
			tip+=blow*10.0
			dip+=Vector2(6.0*maxf(blow,0.0)-4.0*maxf(-blow,0.0),2.0*blow)
		if fidget==6: tip-=9.0*fid
		if fidget==0: tip+=6.0*fid*sin(now*2.0)
		if manner in ["book"] or pose=="Kneeling": tip+=6.0 if pose!="Kneeling" else -7.0
		if own: leaf=tex.crown
		s.nod+=(tip-s.nod)*(1.0-exp(-step_dt*22.0))
		limb(canvas,crown,deg_to_rad(s.nod),dip,tint,true)
		last_nod=s.nod
		if rig.has("lid") and (s.blink<0.0 or pose in ["Sleeping","Fallen"]):
			limb(canvas,rig.lid,deg_to_rad(s.nod),dip,tint,true)
		if own: leaf=tex.tex
		if wear.size()>0 and not own: dress(canvas,crown,dip,tint)
	if rig.arm.size()>0:
		var a: Array=rig.arm
		var hangs: bool=a.size()>12
		var raise: float=a[8]*maxf(0.0,-blow)*1.1+a[9]*maxf(0.0,blow)
		if pose=="Casting" and swing<=0.0: raise=a[8]*0.8+6.0*wave
		if pose=="Blocking": raise=a[8]*0.3
		if pose=="Talking" and hangs and not own: raise=-26.0-20.0*sin(now*4.1+s.own)*absf(sin(now*1.3+s.own))
		if pose=="Celebrating" and hangs and not own: raise=-88.0+20.0*sin(now*9.0+s.own)
		raise+=hold
		raise+=sin(s.beat)*stride*((19.0 if hold>-20.0 else 4.0) if hangs else 4.0)+p[6]*wave*(60.0 if swing<=0.0 else 0.0)-drag*(8.0 if hangs else 3.0)+1.2*sin(now*1.6+s.own)
		s.raise+=(raise-s.raise)*(1.0-exp(-step_dt*(60.0 if swing>0.0 else 14.0)))
		limb(canvas,a,deg_to_rad(s.raise),Vector2(a[10]*maxf(0.0,blow),0),tint,true)
		if hangs:
			hand=joint+(Vector2((a[11]-a[6])*turn,(a[12]-a[7])*squash)*size/254.0).rotated(deg_to_rad(s.raise)*signf(turn))

## A figure of the paper-craft pack: one of its frames, leaning, hopping and falling like everybody else.
func cutout(canvas:CanvasItem, tex:AtlasTexture, at:Vector2, size:float, key, pose:String, face:float, tint:Color, swing:float, hurt:float):
	var name: String=tex.get_meta("paper")
	tex_id=1000+Paper.Table.MOVES.keys().find(name)
	gait=1.0
	var s:=recall(key,face,pose)
	var p: Array=s.p
	var turn: float=s.face
	if absf(turn)<0.55: turn=0.55*(1.0 if face>=0 else -1.0)
	var f:=Paper.frame_of(name,pose,swing,s.beat,p[0],now+s.own)
	var unit:=size/tex.region.size.y
	var wave:=sin(s.wave)
	var lean: float=p[2]*0.6+p[6]*wave*0.4-hurt*0.4
	var squash: float=p[3]*(1.0-0.10*sin(s.pop*PI))
	var lift: float=p[9]*absf(sin(s.beat*0.5 if p[0]<0.05 else s.beat))*size
	var tilt: float=p[8]*signf(turn)
	at.x-=hurt*0.5*size*signf(turn)
	at.y-=size*0.62*clampf((p[8]-1.5)/1.55,0,1)
	var ca:=cos(tilt)
	var sa:=sin(tilt)
	var bent:=func(x:float, y:float) -> Vector2:          # from the foot, in pixels of the drawing
		var up:=-y*unit*squash
		var px: float=(x*unit*(2.0-squash if squash<1.0 else 1.0)+lean*up*0.7)*turn
		return at+Vector2(px*ca+up*sa,px*sa-up*ca-lift)
	var page:=Paper.sheet(name)
	var whole:=page.get_size()
	var a:=Vector2(f[0],f[1])/whole
	var b:=Vector2(f[0]+f[2],f[1]+f[3])/whole
	var pts:=PackedVector2Array([bent.call(f[4],f[5]),bent.call(f[4]+f[2],f[5]),bent.call(f[4]+f[2],f[5]+f[3]),bent.call(f[4],f[5]+f[3])])
	paint(canvas.get_canvas_item(),FLAT,pts,PackedColorArray([tint]),PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]),page.get_rid())
	hand=at+Vector2(0.19*turn*size,-0.30*size-lift)
	near_hand=hand
	arm=0.0
	if wear.is_empty() or not Paper.SEATS.has(name): return
	var seat: Array=Paper.SEATS[name]
	var rest: Array=Paper.Table.MOVES[name].idle[0]
	var moved:=Vector2(f[6]-rest[6],f[7]-rest[7])          # hats go where the head goes
	var tall:=HATS.get_size()
	for item in wear:
		var id:=ORDER.find(item)
		var low:=id>=5
		var w: float=seat[4]*({"cape":1.5,"wreath":1.15,"bell2":0.95,"medal":0.8,"bow":0.8}.get(item,1.12))
		var o:=(Vector2(seat[2],seat[3]) if low else Vector2(seat[0],seat[1]))+moved*(0.5 if low else 1.0)
		if item=="cape": o+=Vector2(-26,2)
		o-=Vector2(w*0.5,w*(0.76 if not low else 0.5))
		var u:=Vector2(id%5*128,id/5*128)
		paint(canvas.get_canvas_item(),FLAT,PackedVector2Array([bent.call(o.x,o.y),bent.call(o.x+w,o.y),bent.call(o.x+w,o.y+w),bent.call(o.x,o.y+w)]),PackedColorArray([tint]),
			PackedVector2Array([u/tall,(u+Vector2(124,0))/tall,(u+Vector2(124,124))/tall,(u+Vector2(0,124))/tall]),HATS.get_rid())

## Hats and neckwear for the animals. They sit on the painting and turn with the head.
var wear: Array=[]
const HATS=preload("res://art/hats.webp")
const ORDER=["straw","crown","wizard","party","helm","wreath","bow","medal","bell2","cape"]
## figure: [top of the head x, y, throat x, y, how wide a hat is, lean]
const SEATS={69:[146,66,160,150,74,8],73:[134,56,150,142,78,4],78:[112,62,128,142,76,-14],76:[166,118,140,168,70,6],3:[140,72,160,152,82,2],16:[172,80,178,150,84,10],29:[186,60,176,150,92,8],47:[196,44,170,146,80,6],19:[190,62,152,136,74,8]}
func dress(canvas:CanvasItem, crown:Array, dip:Vector2, tint:Color):
	var seat: Array=SEATS.get(tex_id,[])
	if seat.is_empty(): return
	var was:=leaf
	leaf=HATS
	for key in wear:
		var id:=ORDER.find(key)
		var low:=id>=5
		var w: float=seat[4]*({"cape":1.5,"wreath":1.15,"bell2":0.95,"medal":0.8,"bow":0.8}.get(key,1.12))
		var at:=Vector2(seat[2],seat[3]) if low else Vector2(seat[0],seat[1])
		if key=="cape": at+=Vector2(-34,2)
		var box:=[id%5*128,id/5*128,w,w,at.x-w/2,at.y-w*(0.76 if not low else 0.5),crown[6],crown[7]]
		limb(canvas,box,deg_to_rad((s_nod(low))+(seat[5] if not low else 0)),dip*(0.4 if low else 1.0),tint,true,0.0,Vector2(124,124))
	leaf=was
var last_nod:=0.0
func s_nod(low:bool) -> float: return last_nod*(0.25 if low else 1.0)

var bend: Array=[]
var leaf: Texture2D=PARTS
var near_hand:=Vector2.ZERO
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

const FLAT:PackedInt32Array=[0,1,2,0,2,3]
const JOINTED:PackedInt32Array=[0,1,2,0,2,3,3,2,4,3,4,5]
## One cut-out piece turned about its joint. Legs bend with the body, and at the knee; the rest keeps its own shape.
func limb(canvas:CanvasItem, l:Array, angle:float, shift:Vector2, tint:Color, stiff:=false, knee:=0.0, from:=Vector2.ZERO):
	var pivot:=Vector2(l[6],l[7])
	var c:=cos(angle)
	var s:=sin(angle)
	var pts:=PackedVector2Array()
	var uvs:=PackedVector2Array()
	var whole:=leaf.get_size()
	var o:=Vector2(l[0],l[1])/whole
	var e:=(Vector2(l[0],l[1])+(from if from!=Vector2.ZERO else Vector2(l[2],l[3])))/whole       # from: a picture that is drawn at another size than its own
	var order:=FLAT
	if stiff:
		var unit: float=bend[5]/254.0
		var young: float=bend[10]
		joint=place(pivot,false)+Vector2(shift.x*signf(bend[4]),shift.y)*unit
		var wide: float=bend[4]*unit*(1.0+0.20*young)
		var tall: float=bend[3]*unit*(1.0+0.16*young if pivot.y<142.0 else 1.0-0.26*young)
		for q in [Vector2(l[4],l[5]),Vector2(l[4]+l[2],l[5]),Vector2(l[4]+l[2],l[5]+l[3]),Vector2(l[4],l[5]+l[3])]:
			var d: Vector2=q-pivot
			d=Vector2((d.x*c-d.y*s)*wide,(d.x*s+d.y*c)*tall)
			pts.append(joint+Vector2(d.x*bend[7]-d.y*bend[8],d.x*bend[8]+d.y*bend[7]))
		uvs=PackedVector2Array([o,Vector2(e.x,o.y),e,Vector2(o.x,e.y)])
	else:
		order=JOINTED
		var fold: float=l[5]+l[3]*0.52
		var ck:=cos(angle+knee)
		var sk:=sin(angle+knee)
		var bent:=Vector2(0,fold-pivot.y)
		bent=pivot+shift+Vector2(-bent.y*s,bent.y*c)
		for q in [Vector2(l[4],l[5]),Vector2(l[4]+l[2],l[5]),Vector2(l[4]+l[2],fold),Vector2(l[4],fold)]:
			var d: Vector2=q-pivot
			pts.append(place(pivot+shift+Vector2(d.x*c-d.y*s,d.x*s+d.y*c),true))
		for q in [Vector2(l[4]+l[2],l[5]+l[3]),Vector2(l[4],l[5]+l[3])]:
			var d:=Vector2(q.x-pivot.x,q.y-fold)
			pts.append(place(bent+Vector2(d.x*ck-d.y*sk,d.x*sk+d.y*ck),true))
		var half:=lerpf(o.y,e.y,0.52)
		uvs=PackedVector2Array([o,Vector2(e.x,o.y),Vector2(e.x,half),Vector2(o.x,half),e,Vector2(o.x,e.y)])
	paint(canvas.get_canvas_item(),order,pts,PackedColorArray([tint]),uvs,leaf.get_rid())

## A plain picture whose top sways and whose foot stays put. For trees, banners and grass.
func sway(canvas:CanvasItem, tex:AtlasTexture, at:Vector2, size:Vector2, bend:float, tint:=Color.WHITE, flip:=1.0):
	var whole:=tex.atlas.get_size()
	var a:=tex.region.position/whole
	var b:=tex.region.end/whole
	var w:=size.x*0.5*flip
	canvas.draw_primitive(PackedVector2Array([at+Vector2(-w+bend,-size.y),at+Vector2(w+bend,-size.y),at+Vector2(w,0),at+Vector2(-w,0)]),PackedColorArray([tint,tint,tint,tint]),PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]),tex.atlas)
