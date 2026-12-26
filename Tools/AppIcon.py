# Renders Overload's app icons (light, dark, tinted): a bar bending under its plates.
# Run from the project folder:
#   /Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup -P Tools/AppIcon.py -- 1024 32 bar bardark bartint
import bpy, math, os, sys
from mathutils import Vector
a=sys.argv[sys.argv.index('--')+1:]; size=int(a[0]); samples=int(a[1]); names=[n for n in a[2:] if n[0]!='-']
RED,BLUE,YEL,GRN,BLK,WHT,GREY=0xC8102E,0x0A4DAD,0xFFC61A,0x0B8A43,0x141414,0xF4F4F4,0xE4E7E9
def lin(h):
    c=[((h>>s)&255)/255 for s in (16,8,0)]
    return [x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in c]+[1]
def mat(h,rough=.45,metal=0,coat=0):
    m=bpy.data.materials.new('m'); m.use_nodes=True; b=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
    b.inputs['Base Color'].default_value=lin(h); b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal
    b.inputs['Coat Weight'].default_value=coat; return m
def steel(): return mat(0xC9CED2,.25,1)
def add(verts,faces,m,name='o',smooth=True):
    me=bpy.data.meshes.new(name); me.from_pydata(verts,[],faces); me.update(); me.validate()
    import bmesh; bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
    if smooth: me.shade_smooth(); me.set_sharp_from_angle(angle=math.radians(50))
    o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o); me.materials.append(m); return o
def lathe(profile,m,n=160):
    # closed profile [(r,z)] around Z
    v=[];f=[];k=len(profile)
    for i in range(n):
        t=2*math.pi*i/n
        for r,z in profile: v.append((r*math.cos(t),r*math.sin(t),z))
    for i in range(n):
        for j in range(k): f.append((i*k+j,((i+1)%n)*k+j,((i+1)%n)*k+(j+1)%k,i*k+(j+1)%k))
    return add(v,f,m)
def rnd(pts,rad,steps=5):
    # round the corners of a closed polygon
    out=[];n=len(pts)
    for i in range(n):
        p=Vector(pts[i]);q=Vector(pts[i-1]);s=Vector(pts[(i+1)%n]); d1=(q-p);d2=(s-p)
        r=min(rad,d1.length*.45,d2.length*.45); A=p+d1.normalized()*r; B=p+d2.normalized()*r
        for t in range(steps+1):
            u=t/steps; c=A*(1-u)**2+p*2*u*(1-u)+B*u*u; out.append((c.x,c.y))
    return out
def plate(R,T,h,hub=.17,face=True):
    H=T/2
    p=[(hub,-H*.8),(R*.36,-H*.8),(R*.42,-H*.5),(R*.78,-H*.5),(R*.84,-H),(R,-H),(R,H),(R*.84,H),(R*.78,H*.5),(R*.42,H*.5),(R*.36,H*.8),(hub,H*.8)]
    return lathe(rnd(p,.045*R),mat(h,.42,0,.25))
def light(loc,sz,p,target=(0,0,0)):
    d=bpy.data.lights.new('l','AREA'); d.size=sz; d.energy=p; o=bpy.data.objects.new('l',d); bpy.context.collection.objects.link(o)
    o.visible_glossy=False  # no softbox reflections on the plates
    o.location=loc; o.rotation_euler=(Vector(target)-Vector(loc)).to_track_quat('-Z','Y').to_euler()
def cam(loc,target,scale):
    d=bpy.data.cameras.new('c'); d.type='ORTHO'; d.ortho_scale=scale; o=bpy.data.objects.new('c',d); bpy.context.collection.objects.link(o)
    o.location=loc; o.rotation_euler=(Vector(target)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); bpy.context.scene.camera=o
def wall(h,y=3): 
    return add([(-30,y,-30),(30,y,-30),(30,y,30),(-30,y,30)],[(0,1,2,3)],mat(h,.9),'wall',False)
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene
    s.render.engine='CYCLES'; s.cycles.samples=samples; s.cycles.use_denoising=True; s.cycles.max_bounces=5
    try:
        p=bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type='METAL' if '--metal' in sys.argv else 'NONE'; p.get_devices()
        for d in p.devices: d.use=True
        s.cycles.device='GPU' if '--metal' in sys.argv else 'CPU'
    except Exception as e: print('CPU',e)
    s.render.resolution_x=s.render.resolution_y=size; s.view_settings.view_transform='Standard'; s.render.image_settings.color_mode='RGB'
    w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True
    bg=next(n for n in w.node_tree.nodes if n.type=='BACKGROUND'); bg.inputs[0].default_value=(1,1,1,1); bg.inputs[1].default_value=.42
def tube(pts,r,m,cyc=False):
    cu=bpy.data.curves.new('b','CURVE'); cu.dimensions='3D'; cu.bevel_depth=r; cu.bevel_resolution=12; sp=cu.splines.new('POLY'); sp.points.add(len(pts)-1)
    for i,p in enumerate(pts): sp.points[i].co=(*p,1)
    sp.use_cyclic_u=cyc; cu.use_fill_caps=True; o=bpy.data.objects.new('b',cu); bpy.context.collection.objects.link(o); cu.materials.append(m)
    for q in cu.splines: q.use_smooth=True
    return o
def bent(bg,barc,big,small,metal=.3):
    wall(bg,2.4); f=lambda x:.9-.42*x*x
    tube([(-1.68+3.36*i/80,0,f(-1.68+3.36*i/80)) for i in range(81)],.18,mat(barc,.35,metal))
    for s in (-1,1):
        for x,R,T,h in ((1.1,1.12,.44,big),(1.47,.8,.34,small)):
            p=plate(R,T,h,.12); p.location=(s*x,0,f(x)); p.rotation_euler=(0,math.radians(90)+math.atan(.84*x*s),0)
    light((-3,-6,6),4,560); light((5,-5,0),4,150); cam((0,-12,1.2),(0,0,.36),4.85)
def bar(): bent(YEL,BLK,RED,BLK)
def bardark(): bent(0x1B1C1E,0xD5DADD,RED,YEL,.2)
def bartint(): bent(0x000000,0xFFFFFF,0xE8E8E8,0x8A8A8A,0)
FILES={'bar':'AppIcon','bardark':'AppIcon-Dark','bartint':'AppIcon-Tinted'}
for n in names:
    reset(); globals()[n](); s=bpy.context.scene
    s.render.filepath=os.path.join(os.getcwd(),'Overload/Assets.xcassets/AppIcon.appiconset',FILES[n]+'.png')
    bpy.ops.render.render(write_still=True)
