extends Control
## Small games of one thumb: dance to the beat, shoot at straw, light lanterns, teach a dog. Ends with a score from 0 to 1.
const Puppet=preload("res://puppet.gd")
const INK=Color("442436")
const PAPER=Color("fff2c9")
var mode:="dance"
var art
var me                       # the ruler, as dressed
var pet:=""                  # who else is there
var pet_tex: Callable
var hats: Array=[]
var trick_pose:="Celebrating"
var night:=false
var wide:=Vector2(1280,720)  # the whole screen, margins included
var side:=Vector2.ZERO
var done: Callable
var cue: Callable
var puppet=Puppet.new()
var t:=-1.6
var score:=0.0
var best:=1.0
var over:=0.0
var shown:=false
var words:=""
var words_t:=0.0
var beats: Array=[]          # [when, judged?]
var arrows: Array=[]         # [where, points]
var floats: Array=[]         # [x, start, speed, size, lit]
var bits: Array=[]
var joy:=0.0

func _ready():
	mouse_filter=Control.MOUSE_FILTER_STOP
	var r:=RandomNumberGenerator.new()
	r.randomize()
	match mode:
		"dance":
			var at:=0.8
			for i in 14:
				beats.append([at,false])
				at+=0.62 if i%4!=2 else 0.38
			best=beats.size()
		"trick":
			var at:=0.9
			for i in 6:
				beats.append([at,false])
				at+=r.randf_range(0.8,1.25)
			best=beats.size()
		"aim": best=5.0
		"lights":
			for i in 14: floats.append([r.randf_range(0.10,0.90),i*0.62,r.randf_range(125,190),r.randf_range(76,112),false])
			best=floats.size()

func _process(dt):
	t+=dt
	joy=maxf(0,joy-dt)
	words_t=maxf(0,words_t-dt)
	puppet.tick(dt,t+10)
	for i in range(bits.size()-1,-1,-1):
		bits[i][2]-=dt
		bits[i][0]+=bits[i][1]*dt
		bits[i][1].y+=420*dt
		if bits[i][2]<=0: bits.remove_at(i)
	if not shown:
		var ended:=false
		match mode:
			"dance","trick":
				for b in beats:
					if not b[1] and t>b[0]+0.24:
						b[1]=true
						say("Missed")
				ended=beats[-1][1] and t>beats[-1][0]+0.3
			"aim": ended=arrows.size()>=5
			"lights": ended=t>floats[-1][1]+7.4 or floats.all(func(f):return f[4])
		if ended:
			shown=true
			over=0.0
			say(["Next time!","Not bad!","Lovely!","Perfect!"][clampi(int(rate()*4.0),0,3)],2.0)
			if rate()>0.5: confetti(Vector2(size.x/2,size.y*0.4),50)
			cue.call("achievement" if rate()>0.5 else "close")
	else:
		over+=dt
		if over>1.6 and done.is_valid():
			var what:=done
			done=Callable()
			what.call(rate())
	queue_redraw()

func rate() -> float:
	return clampf(score/best,0,1)

func say(s:String, long:=0.6):
	words=s
	words_t=long

func confetti(at:Vector2, n:int):
	for i in n: bits.append([at,Vector2(randf_range(-420,420),randf_range(-520,-60)),randf_range(0.6,1.4),[Color("ffd15c"),Color("e8564f"),Color("7fd0c0"),Color("f6b7c6")][i%4]])

func _gui_input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		tap(event.position)

func tap(at:Vector2):
	if shown or t<-0.2: return
	match mode:
		"dance","trick":
			for b in beats:
				if b[1]: continue
				var off:=absf(t-b[0])
				if off>0.42: return
				b[1]=true
				if off<0.12:
					score+=1
					say("Perfect!")
					joy=0.5
					confetti(mark()+Vector2(0,-30),10)
					cue.call("coin")
				elif off<0.24:
					score+=0.6
					say("Good")
					joy=0.4
					cue.call("tap")
				else:
					say("Early" if t<b[0] else "Late")
					cue.call("error")
				return
		"aim":
			var gap: float=sight().distance_to(bull())/(size.y/720.0)
			var pts:=1.0 if gap<26 else (0.7 if gap<52 else (0.4 if gap<78 else (0.15 if gap<104 else 0.0)))
			score+=pts
			arrows.append([sight()-bull(),pts])
			say(["Wide!","On the edge","Good","Very good","Bullseye!"][[0.0,0.15,0.4,0.7,1.0].find(pts)])
			cue.call("thud" if pts>0 else "arrow")
			if pts==1.0: confetti(bull(),16)
		"lights":
			for f in floats:
				if not f[4] and lamp_at(f).distance_to(at)<f[3]*size.y/720.0*0.75+18:
					f[4]=true
					score+=1
					cue.call("spell")
					joy=0.3
					return

func mark() -> Vector2: return Vector2(size.x*0.5,size.y*0.44)
func bull() -> Vector2: return Vector2(size.x*0.62,size.y*0.44)
func sight() -> Vector2:
	var k:=size.y/720.0
	var n:=1.0+arrows.size()*0.13
	return bull()+Vector2(sin(t*1.9*n)*150+sin(t*3.1)*24,cos(t*1.4*n+0.6)*104+sin(t*4.3)*12)*k
func lamp_at(f:Array) -> Vector2:
	return Vector2(size.x*f[0]+sin(t*1.3+f[1]*3)*26,size.y+90-(t-f[1])*f[2]*size.y/720.0)

func write(s:String, at:Vector2, big:int, color:=PAPER, a:=1.0):
	var f=art.TITLE
	var w: float=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,big).x
	draw_string_outline(f,at-Vector2(w/2,0),s,HORIZONTAL_ALIGNMENT_LEFT,-1,big,10,Color(INK,a))
	draw_string(f,at-Vector2(w/2,0),s,HORIZONTAL_ALIGNMENT_LEFT,-1,big,Color(color,a))

func stand(tex, at:Vector2, tall:float, key:String, pose:String, face:float, on:Array=[]):
	draw_texture_rect(art.GLOW,Rect2(at-Vector2(tall*0.34,tall*0.09),Vector2(tall*0.68,tall*0.18)),false,Color(0.08,0.04,0.1,0.55))
	puppet.manner=""
	puppet.wear=on
	puppet.draw(self,tex,at,tall,key,pose,face,Color(0.72,0.72,0.95) if night else Color.WHITE)
	puppet.wear=[]

func _draw():
	var k:=size.y/720.0
	var land: Texture2D=art.backdrop("Grasslands")
	var scale_:=maxf(size.x/land.get_width(),size.y/land.get_height())
	var tall:=land.get_size()*scale_
	draw_texture_rect(land,Rect2(Vector2((size.x-tall.x)/2,size.y-tall.y),tall),false,Color(0.42,0.44,0.80) if night else Color.WHITE)
	var ground:=size.y*0.86
	match mode:
		"dance","trick":
			var next:=-1
			for i in beats.size():
				if not beats[i][1]:
					next=i
					break
			var glad:=joy>0
			if mode=="dance":
				sprite(art.fair("maypole"),Vector2(size.x*0.5,ground-10*k),430*k,Color(0.75,0.75,1) if night else Color.WHITE)
				stand(me,Vector2(size.x*0.30,ground),250*k,"me","Celebrating" if glad else "Dancing",1.0)
				stand(pet_tex.call("Playing" if glad else "Idle"),Vector2(size.x*0.70,ground+8*k),150*k,"pet","Playing" if glad else "Idle",-1.0,hats)
			else:
				stand(me,Vector2(size.x*0.28,ground),250*k,"me","Celebrating" if glad else "Idle",1.0)
				stand(pet_tex.call("Playing"),Vector2(size.x*0.56,ground+6*k),210*k,"pet",trick_pose if glad else "Idle",-1.0,hats)
			var at:=mark()-Vector2(0,120*k)
			draw_circle(at,52*k,Color(INK,0.85),true,-1,true)
			draw_circle(at,44*k,Color("ffd15c") if joy>0 else Color("b43538"),true,-1,true)
			sprite(art.icon(12) if mode=="trick" else art.tool("star"),at+Vector2(0,30*k),60*k)
			for i in range(maxi(0,next),mini(beats.size(),next+3) if next>=0 else 0):
				var left: float=beats[i][0]-t
				if left>1.7 or left<-0.24: continue
				var r:=(48+maxf(0,left)*190)*k
				var hot:=left<0.16
				draw_arc(at,r,0,TAU,64,Color(INK,0.5*clampf(1.7-left,0,1)),(13 if i==next else 9)*k,true)
				draw_arc(at,r,0,TAU,64,Color(Color("8df0b0") if hot else PAPER,clampf(1.7-left,0,1)),(8 if i==next else 5)*k,true)
			for i in beats.size(): draw_circle(Vector2(size.x/2+(i-(beats.size()-1)/2.0)*24*k,size.y*0.95),7*k,Color("ffd15c") if beats[i][1] else Color(PAPER,0.45),true,-1,true)
		"aim":
			var b:=bull()
			sprite(art.fair("target"),b+Vector2(0,(242-110)/256.0*430*k*0.93+20*k),430*k)
			for a in arrows:
				var tip: Vector2=b+a[0]
				draw_line(tip,tip+Vector2(-46,34)*k,INK,9*k,true)
				draw_line(tip,tip+Vector2(-46,34)*k,Color("c98a4b"),5*k,true)
				draw_colored_polygon(PackedVector2Array([tip+Vector2(-40,24)*k,tip+Vector2(-60,26)*k,tip+Vector2(-62,50)*k,tip+Vector2(-44,44)*k]),Color("e8564f"))
			stand(me,Vector2(size.x*0.20,ground),270*k,"me","Celebrating" if joy>0 else "Ready",1.0)
			stand(pet_tex.call("Idle"),Vector2(size.x*0.10,ground+10*k),130*k,"pet","Idle",1.0,hats)
			if not shown:
				var s:=sight()
				draw_arc(s,30*k,0,TAU,40,INK,9*k,true)
				draw_arc(s,30*k,0,TAU,40,Color("fff2c9"),5*k,true)
				for q in [Vector2(1,0),Vector2(-1,0),Vector2(0,1),Vector2(0,-1)]: draw_line(s+q*18*k,s+q*44*k,Color("fff2c9"),5*k,true)
				draw_circle(s,5*k,Color("e8564f"),true,-1,true)
			for i in 5: sprite(art.tool("star"),Vector2(size.x/2+(i-2)*44*k,size.y*0.975),(38 if i<arrows.size() else 26)*k,Color.WHITE if i<arrows.size() else Color(1,1,1,0.4))
		"lights":
			for i in 60:
				var at:=Vector2(fposmod(i*173.7,size.x),fposmod(i*97.3,size.y*0.5))
				draw_circle(at,(1.2+(i%4)*0.7)*k,Color(1,0.97,0.82,0.3+0.6*absf(sin(t*(0.6+0.2*(i%5))+i))),true,-1,true)
			stand(me,Vector2(size.x*0.44,ground),240*k,"me","Celebrating" if joy>0 else "Idle",1.0)
			stand(pet_tex.call("Idle"),Vector2(size.x*0.56,ground+8*k),130*k,"pet","Idle",-1.0,hats)
			for f in floats:
				if t<f[1]-0.3: continue
				var at:=lamp_at(f)
				var big: float=f[3]*k*1.5
				if f[4]: draw_texture_rect(art.GLOW,Rect2(at-Vector2.ONE*big*1.3,Vector2.ONE*big*2.6),false,Color(1,0.66,0.25,0.75))
				sprite(art.fair("lantern"),at+Vector2(0,big*0.5),big,Color.WHITE if f[4] else Color(0.45,0.42,0.62))
	for b in bits: draw_rect(Rect2(b[0]-Vector2(5,5),Vector2(10,7)*k),Color(b[3],clampf(b[2]*2,0,1)))
	if t<0 and not shown:
		write({"dance":"Tap when the ring closes","trick":"Tap when the ring closes","aim":"Tap to shoot","lights":"Tap the lanterns to light them"}[mode],Vector2(size.x/2,size.y*0.16),int(44*k))
	if words_t>0: write(words,Vector2(size.x/2,size.y*(0.16 if not shown else 0.5)),int((44 if not shown else 84)*k),Color("ffd15c"),clampf(words_t*3,0,1))

func sprite(tex:Texture2D, foot:Vector2, big:float, tint:=Color.WHITE):
	draw_texture_rect(tex,Rect2(foot-Vector2(big/2,big),Vector2.ONE*big),false,tint)
