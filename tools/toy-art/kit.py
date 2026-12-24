"""Sculpting kit for the toy diorama look: matte hand-painted clay and carved wood under one warm lamp, rendered with Blender (pip install bpy).
Every model here is original to Tiny Kingdom and built from primitives; nothing is imported or copied."""
import bpy, bmesh, math, os, random
import addon_utils
from mathutils import Vector, Matrix
addon_utils.enable('cycles')
S=bpy.context.scene
ROOT=os.path.abspath(os.path.join(os.path.dirname(__file__),'../..'))
ART=os.path.join(ROOT,'godot/art/')
OUT=os.environ.get('TOY_OUT','/tmp/toy/'); os.makedirs(OUT,exist_ok=True)
_mats={}
def rgb(h):
    h=h.lstrip('#'); f=lambda c:c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4
    return tuple(f(int(h[i:i+2],16)/255) for i in (0,2,4))+(1,)
def mat(h,rough=.86,metal=0,glow=0,coat=0):
    """Hand-painted clay: matte, a little uneven to the touch, brushed in slightly different shades, darker in the creases.
    Only eyes, water, glass and gems (rough under .25) keep a soft shine."""
    wet=rough<.25; k=(h,wet,metal>0,glow)
    try:
        if k in _mats: _mats[k].name; return _mats[k]
    except ReferenceError: pass
    m=bpy.data.materials.new(h); m.use_nodes=True; t=m.node_tree; N=t.nodes; L=t.links
    b=next(n for n in N if n.type=='BSDF_PRINCIPLED'); i=b.inputs; c=rgb(h)
    i['Roughness'].default_value=.38 if wet else (.62 if metal else .92); i['Metallic'].default_value=.25 if metal else 0
    i['Specular IOR Level'].default_value=.45 if wet else (.35 if metal else .12); i['Coat Weight'].default_value=0
    if glow: i['Emission Color'].default_value=c; i['Emission Strength'].default_value=glow
    if wet: i['Base Color'].default_value=c; _mats[k]=m; return m
    geo=N.new('ShaderNodeNewGeometry')
    def noise(scale,detail,stretch=(1,1,1)):
        v=N.new('ShaderNodeVectorMath'); v.operation='MULTIPLY'; v.inputs[1].default_value=stretch; L.new(geo.outputs['Position'],v.inputs[0])
        n=N.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=scale; n.inputs['Detail'].default_value=detail; L.new(v.outputs[0],n.inputs['Vector']); return next(o for o in n.outputs if o.type=='VALUE')
    def ramp(src,lo,hi,p0=.32,p1=.68):
        r=N.new('ShaderNodeMapRange'); r.inputs['From Min'].default_value=p0; r.inputs['From Max'].default_value=p1; r.inputs['To Min'].default_value=lo; r.inputs['To Max'].default_value=hi; L.new(src,r.inputs['Value']); return r.outputs[0]
    def times(x,y):
        q=N.new('ShaderNodeMath'); q.operation='MULTIPLY'; L.new(x,q.inputs[0]); L.new(y,q.inputs[1]); return q.outputs[0]
    ao=N.new('ShaderNodeAmbientOcclusion'); ao.samples=6; ao.inputs['Distance'].default_value=.22
    shade=times(times(ramp(noise(3.2,2),.84,1.12),ramp(noise(9,3,(1,1,5)),.88,1.09)),ramp(ao.outputs['AO'],.50,1.05,.25,.95))
    hs=N.new('ShaderNodeHueSaturation'); hs.inputs['Color'].default_value=c; hs.inputs['Saturation'].default_value=1.04; L.new(shade,hs.inputs['Value']); L.new(hs.outputs[0],i['Base Color'])
    bp=N.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=.42; bp.inputs['Distance'].default_value=.035; L.new(noise(13,4),bp.inputs['Height']); L.new(bp.outputs[0],i['Normal'])
    _mats[k]=m; return m
def gold(): return mat('dca13a',.6,.25)
def steel(): return mat('a9b1ba',.6,.25)
def M(c): return c if not isinstance(c,str) else {'gold':gold,'steel':steel}.get(c,lambda:mat(c))()
class Rig:
    """Collects the parts of one model below one empty, so that the whole can be turned."""
    cur=None
def clear():
    for o in list(bpy.data.objects): bpy.data.objects.remove(o,do_unlink=True)
    for d in (bpy.data.meshes,bpy.data.curves,bpy.data.lights,bpy.data.cameras):
        for x in list(d):
            if x.users==0: d.remove(x)
    Rig.cur=None
def group(at=(0,0,0),turn=0,size=1,tilt=(0,0)):
    e=bpy.data.objects.new('g',None); S.collection.objects.link(e); e.parent=Rig.cur
    e.location=at; e.rotation_euler=(math.radians(tilt[0]),math.radians(tilt[1]),math.radians(turn)); e.scale=(size,)*3; return e
class inside:
    def __init__(s,e): s.e=e
    def __enter__(s): s.old=Rig.cur; Rig.cur=s.e; return s.e
    def __exit__(s,*a): Rig.cur=s.old
def add(me,c,at=(0,0,0),rot=(0,0,0),scale=(1,1,1),bevel=0,sub=0,smooth=True):
    o=bpy.data.objects.new('p',me); S.collection.objects.link(o); o.parent=Rig.cur
    o.location=at; o.rotation_euler=[math.radians(a) for a in rot]; o.scale=scale if hasattr(scale,'__len__') else (scale,)*3
    if c is not None: me.materials.append(M(c))
    if smooth: me.polygons.foreach_set('use_smooth',[True]*len(me.polygons))
    if bevel:
        b=o.modifiers.new('b','BEVEL'); b.width=bevel; b.segments=3; b.limit_method='ANGLE'; b.angle_limit=.6; b.harden_normals=False
        o.modifiers.new('w','WEIGHTED_NORMAL')
    if sub: s=o.modifiers.new('s','SUBSURF'); s.levels=s.render_levels=sub
    return o
def mesh(f):
    me=bpy.data.meshes.new('m'); b=bmesh.new(); f(b); b.to_mesh(me); b.free(); return me
def ball(c,at,r,rot=(0,0,0),seg=28):
    r=r if hasattr(r,'__len__') else (r,)*3
    return add(mesh(lambda b:bmesh.ops.create_uvsphere(b,u_segments=seg,v_segments=seg*2//3,radius=1)),c,at,rot,r)
def box(c,at,size,rot=(0,0,0),bevel=.03):
    def f(b):
        bmesh.ops.create_cube(b,size=1); bmesh.ops.scale(b,vec=size,verts=b.verts)
    return add(mesh(f),c,at,rot,bevel=min(bevel,min(size)*.45))
def cone(c,at,r0,r1,h,rot=(0,0,0),bevel=.03,seg=28,base=True):
    """Foot at `at`, growing up. r1=r0 is a cylinder."""
    def f(b):
        bmesh.ops.create_cone(b,cap_ends=True,segments=seg,radius1=r0,radius2=max(r1,.001),depth=h)
        if base: bmesh.ops.translate(b,vec=(0,0,h/2),verts=b.verts)
    return add(mesh(f),c,at,rot,bevel=min(bevel,h*.45,max(r0,r1)*.45) if bevel else 0)
def cyl(c,at,r,h,rot=(0,0,0),bevel=.03,seg=28): return cone(c,at,r,r,h,rot,bevel,seg)
def ring(c,at,r,t,rot=(0,0,0),scale=(1,1,1)):
    me=bpy.data.meshes.new('t'); v=[];q=[];n,k=36,12
    for i in range(n):
        for j in range(k):
            a,d=i/n*math.tau,j/k*math.tau; v.append(((r+t*math.cos(d))*math.cos(a),(r+t*math.cos(d))*math.sin(a),t*math.sin(d))); q.append((i*k+j,(i+1)%n*k+j,(i+1)%n*k+(j+1)%k,i*k+(j+1)%k))
    me.from_pydata(v,[],q); return add(me,c,at,rot,scale)
def tube(c,pts,r,taper=None):
    """A soft noodle through the points; taper gives the end radius."""
    cu=bpy.data.curves.new('c','CURVE'); cu.dimensions='3D'; cu.bevel_depth=1; cu.bevel_resolution=5; cu.use_fill_caps=True; cu.resolution_u=8
    s=cu.splines.new('NURBS' if len(pts)>2 else 'POLY'); s.points.add(len(pts)-1)
    for i,p in enumerate(pts): s.points[i].co=(*p,1); s.points[i].radius=r if taper is None else r+(taper-r)*i/(len(pts)-1)
    if len(pts)>2: s.use_endpoint_u=True; s.order_u=min(4,len(pts))
    o=bpy.data.objects.new('p',cu); S.collection.objects.link(o); o.parent=Rig.cur; cu.materials.append(M(c))
    ball(c,pts[0],r*.99,seg=14); ball(c,pts[-1],(r if taper is None else max(taper,.004))*.99,seg=14); return o
def prism(c,pts,depth,at=(0,0,0),rot=(0,0,0),bevel=.03):
    """Outline in x,z pushed `depth` along y, centred."""
    n=len(pts); v=[(x,-depth/2,z) for x,z in pts]+[(x,depth/2,z) for x,z in pts]
    me=bpy.data.meshes.new('q'); me.from_pydata(v,[],[tuple(range(n)),tuple(range(2*n-1,n-1,-1))]+[(i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n)])
    b=bmesh.new(); b.from_mesh(me); bmesh.ops.recalc_face_normals(b,faces=b.faces); b.to_mesh(me); b.free()
    return add(me,c,at,rot,bevel=min(bevel,depth*.45))
def lathe(c,prof,at=(0,0,0),rot=(0,0,0),seg=32,scale=(1,1,1),sub=0):
    v=[];q=[];n=len(prof)
    for i in range(seg):
        a=i/seg*math.tau
        for r,z in prof: v.append((r*math.cos(a),r*math.sin(a),z))
    for i in range(seg):
        for j in range(n-1): q.append((i*n+j,(i+1)%seg*n+j,(i+1)%seg*n+j+1,i*n+j+1))
    me=bpy.data.meshes.new('l'); me.from_pydata(v,[],q); b=bmesh.new(); b.from_mesh(me); bmesh.ops.remove_doubles(b,verts=b.verts,dist=.0005); bmesh.ops.recalc_face_normals(b,faces=b.faces); b.to_mesh(me); b.free()
    return add(me,c,at,rot,scale,sub=sub)
def star(r,k=.45,n=5): return [(math.sin(i*math.pi/n)*(r if i%2==0 else r*k),math.cos(i*math.pi/n)*(r if i%2==0 else r*k)) for i in range(2*n)]
def light(kind,energy,color,rot=None,at=(0,0,5),size=1):
    l=bpy.data.lights.new('l',kind); l.energy=energy; l.color=color
    if kind=='SUN': l.angle=size
    elif kind=='AREA': l.size=size
    o=bpy.data.objects.new('l',l); S.collection.objects.link(o); o.location=at
    if rot: o.rotation_euler=[math.radians(a) for a in rot]
    return o
def studio(sky=(.86,.93,1.0),amount=.80,sun=3.1,warm=(1,.93,.80)):
    w=S.world or bpy.data.worlds.new('w'); S.world=w; w.use_nodes=True; bg=next(n for n in w.node_tree.nodes if n.type=='BACKGROUND'); bg.inputs[0].default_value=(*sky,1); bg.inputs[1].default_value=amount
    light('SUN',sun,warm,(48,0,-42),size=.35); light('SUN',.6,(.80,.88,1),(55,0,60),size=1.2)
def render(path,w,h,samples=28,clear_sky=True,look='AgX - Medium High Contrast'):
    r=S.render; r.engine='CYCLES'; c=S.cycles; c.samples=samples; c.use_denoising=True; c.max_bounces=5; c.use_adaptive_sampling=True; c.adaptive_threshold=.04
    r.resolution_x,r.resolution_y=w,h; r.resolution_percentage=100; r.film_transparent=clear_sky; r.use_persistent_data=False
    S.view_settings.view_transform='Standard'; S.view_settings.look='None'; S.view_settings.exposure=-.16; r.image_settings.file_format='PNG'; r.image_settings.color_mode='RGBA' if clear_sky else 'RGB'; r.filepath=path; bpy.ops.render.render(write_still=True)
def shoot(name,elev=18,px=440,samples=28,pad=1.04):
    """Frame whatever stands in the scene and take its picture."""
    bpy.context.view_layer.update(); e=math.radians(elev)
    fwd=Vector((0,math.cos(e),-math.sin(e))); up=Vector((0,math.sin(e),math.cos(e))); X=[];Y=[];D=[]
    dg=bpy.context.evaluated_depsgraph_get()
    for o in S.objects:
        if o.type not in ('MESH','CURVE','FONT'): continue
        for p in o.evaluated_get(dg).bound_box:
            q=o.matrix_world@Vector(p); X.append(q.x); Y.append(q.dot(up)); D.append(q.dot(fwd))
    cx,cy=(min(X)+max(X))/2,(min(Y)+max(Y))/2; ca=bpy.data.cameras.new('c'); ca.type='ORTHO'; ca.ortho_scale=max(max(X)-min(X),max(Y)-min(Y))*pad
    o=bpy.data.objects.new('c',ca); S.collection.objects.link(o); o.location=Vector((cx,0,0))+up*cy+fwd*(min(D)-5); o.rotation_euler=(math.pi/2-e,0,0); ca.clip_end=500; S.camera=o
    render(OUT+name+'.png',px,px,samples)
