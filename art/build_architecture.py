"""Academy architecture: true arched apertures, wall sections, cutaway threshold.
Run: blender -b --factory-startup --python art/build_architecture.py
All geometry is native editable mesh/curve, meters, Blender Z up.
"""
import sys, math, json, random
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
import bpy, bmesh
from common import *

reset()
colliders=[]

# Architecture-only glazing palette. These materials deliberately remain much
# darker than the interactive crystal; shared prop materials are not recoloured.
def glazing(name,color,emission=0,metallic=0):
    m=bpy.data.materials.new(name);m.use_nodes=True;m.diffuse_color=(*color,1)
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=(*color,1)
    p.inputs['Roughness'].default_value=.50
    p.inputs['Metallic'].default_value=metallic
    p.inputs['Emission Color'].default_value=(*color,1)
    p.inputs['Emission Strength'].default_value=emission
    return m

glazing('academy_glass_twilight',(.025,.045,.085),.025)
glazing('academy_glass_amethyst',(.060,.035,.080),.025)
glazing('academy_glass_star',(.025,.145,.145),.07)
glazing('academy_lead',(.12,.095,.055),0,.50)
def solid(name,loc,size,material='stone',bevel=.025,collision=True):
    o=box(name,loc,size,material,bevel)
    if collision:colliders.append({'name':o.name,'center':list(loc),'size':list(size)})
    return o

def xz_prism(name,poly,y,depth,material,bevel=0):
    n=len(poly);verts=[(x,y+d,z) for d in (-depth/2,depth/2) for x,z in poly]
    faces=[tuple(reversed(range(n))),tuple(range(n,2*n))]
    faces += [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],faces);mesh.update()
    bm=bmesh.new();bm.from_mesh(mesh);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(mesh);bm.free()
    uv=mesh.uv_layers.new(name='ArchitecturalUV')
    minx=min(x for x,z in poly);maxx=max(x for x,z in poly);minz=min(z for x,z in poly);maxz=max(z for x,z in poly)
    for loop in mesh.loops:
        v=mesh.vertices[loop.vertex_index].co
        uv.data[loop.index].uv=((v.x-minx)/max(.01,maxx-minx),(v.z-minz)/max(.01,maxz-minz))
    o=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(o)
    finish(o,name,material,bevel);return o

# A solid masonry plinth, individual offset flagstones and stone border.
solid('Foundation_Cutaway_Slab',(0,0,-.23),(10.5,8.5,.42),'stone_dark',.07,False)
rng=random.Random(721)
for row in range(12):
    ya=-4+row*8/12;yb=ya+8/12
    shift=.5 if row%2 else 0
    xs=sorted(set([-5,5]+[max(-5,min(5,-5+col+shift)) for col in range(12)]))
    for c,(xa,xb) in enumerate(zip(xs,xs[1:])):
        if xb-xa<.02:continue
        box('Floor_Flagstone_%02d_%02d'%(row,c),((xa+xb)/2,(ya+yb)/2,-.047),
            (xb-xa-.008,yb-ya-.008,.09),'stone',.003+rng.random()*.002)
for x in [-4.80,4.80]:
    box('Floor_Perimeter_Inlay',(x,0,.002),(.10,7.75,.01),'stone_light',.004)
for y in [-3.8,3.8]:box('Floor_Perimeter_Inlay',(0,y,.002),(9.65,.10,.01),'stone_light',.004)

# Three north windows cut completely through a 38cm wall. Their curved overhead
# masonry is explicitly modeled, never a glass plane pasted over a solid cube.
WIN=[-2.7,0,2.7];half=.81;spring=2.52;bottom=1.34;height=3.72
solid('North_Wall_Under_Sill',(0,4,.66),(10.4,.4,1.32),'stone',.025)
intervals=[(-5.2,WIN[0]-half)]
for a,b in zip(WIN,WIN[1:]):intervals.append((a+half,b-half))
intervals.append((WIN[-1]+half,5.2))
for i,(a,b) in enumerate(intervals):
    solid('North_Masonry_Pier_%d'%i,((a+b)/2,4,(height+1.32)/2),(b-a,.4,height-1.32),'stone',.025)
    # Subtle bed joints in piers; they are architectural trim, not a floor fill.
    for z in [1.72,2.15,2.58,3.01,3.44]:
        box('North_Pier_BedJoint',((a+b)/2,3.788,z),(b-a-.045,.015,.018),'stone_dark',.003)

for w,cx in enumerate(WIN):
    n=24
    for i in range(n):
        a=i*math.pi/n;b=(i+1)*math.pi/n
        # X increases left to right; upper boundary follows the inside aperture.
        xa=cx+half*math.cos(a);xb=cx+half*math.cos(b)
        za=spring+half*math.sin(a);zb=spring+half*math.sin(b)
        xz_prism('North_Arch_Spandrel_%d_%d'%(w,i),[(xa,za),(xb,zb),(xb,height),(xa,height)],4,.4,'stone')
    # Glass backing follows a continuous semicircular head.
    poly=[(cx-half,bottom),(cx+half,bottom),(cx+half,spring)]
    poly += [(cx+half*math.cos(i*math.pi/n),spring+half*math.sin(i*math.pi/n)) for i in range(1,n+1)]
    xz_prism('Window_%d_Deep_Twilight_Glass'%w,poly,4.07,.025,'academy_glass_twilight')
    # Actual stone jamb blocks and separate radial voussoirs.
    for s in [-1,1]:
        for j in range(3):
            box('Window_%d_Jamb_%d_%d'%(w,s,j),(cx+s*(half+.11),3.75,1.54+j*.385),(.22,.40,.37),'stone_light',.025)
    for i in range(13):
        a=i*math.pi/13+.012;b=(i+1)*math.pi/13-.012;r1=half;r2=half+.22
        p=[(cx+r1*math.cos(a),spring+r1*math.sin(a)),(cx+r2*math.cos(a),spring+r2*math.sin(a)),
           (cx+r2*math.cos(b),spring+r2*math.sin(b)),(cx+r1*math.cos(b),spring+r1*math.sin(b))]
        xz_prism('Window_%d_Voussoir_%02d'%(w,i),p,3.78,.40,'stone_light',.009)
    box('Window_%d_Sill_Lip'%w,(cx,3.71,1.29),(2.12,.67,.13),'stone_light',.025)
    box('Window_%d_Sill_Corbel'%w,(cx,3.84,1.17),(1.83,.36,.12),'stone',.02)
    # Sparse leaded divisions frame one coherent vertical star. The first render
    # used nine bright pink diamonds per window: repeated speckles competed with
    # the central apparatus. Retain quiet glazing around a single larger symbol.
    for off in [-.50,.50]:
        top=spring+math.sqrt(max(0,half**2-off**2))-.05
        rod('Window_%d_Lead_Vertical'%w,(cx+off,3.99,bottom+.015),(cx+off,3.99,top),.013,'academy_lead')
    for zz in [1.78,2.49]:
        rod('Window_%d_Lead_Horizontal'%w,(cx-half+.04,3.99,zz),(cx+half-.04,3.99,zz),.013,'academy_lead')
    zc=2.17
    star=[(cx,zc+.73),(cx+.105,zc+.18),(cx+.37,zc),(cx+.105,zc-.18),
          (cx,zc-.73),(cx-.105,zc-.18),(cx-.37,zc),(cx-.105,zc+.18)]
    xz_prism('Window_%d_Central_Vertical_Star'%w,star,3.96,.014,'academy_glass_star')
    curve('Window_%d_Star_Lead'%w,[(x,3.938,z) for x,z in star],.014,'academy_lead',True)
    # Four quiet edge panes, intentionally not a repeated field of motifs.
    for side in [-1,1]:
        for j,z in enumerate([1.40,2.00]):
            pane=[(cx+side*.53,z),(cx+side*.75,z),(cx+side*.75,z+.48),(cx+side*.53,z+.35)]
            xz_prism('Window_%d_Amethyst_Edge_%d_%d'%(w,side,j),pane,4.035,.01,'academy_glass_amethyst')
    arch=[(cx+half*.965*math.cos(i*math.pi/32),3.99,spring+half*.965*math.sin(i*math.pi/32)) for i in range(33)]
    curve('Window_%d_Inner_Arch_Lead'%w,arch,.013,'academy_lead')

# Timber wainscot frame is a coherent continuous base beneath the windows.
box('North_Wainscot_Back',(0,3.755,.55),(9.92,.09,1.08),'wood_dark',.015)
for i in range(14):
    x=-4.62+i*.71
    box('North_Wainscot_Recess_%02d'%i,(x,3.684,.54),(.60,.07,.76),'wood',.02)
    for z in [.16,.91]:box('North_Wainscot_Panel_Rail',(x,3.636,z),(.60,.045,.04),'wood_light',.009)
    for dx in [-.285,.285]:box('North_Wainscot_Panel_Stile',(x+dx,3.637,.535),(.035,.045,.75),'wood_light',.008)
for z,th in [(.06,.12),(1.055,.10),(1.13,.045)]:
    box('North_Wainscot_Cap',(0,3.69,z),(10.02,.22,th),'wood_light' if z>1 else 'wood',.02)

# Side walls are intentionally sectional: north half full-height, south half
# cut below the camera. Cut faces have stone cappings instead of arbitrary gaps.
for side in [-1,1]:
    x=side*5.05
    solid(('West' if side<0 else 'East')+'_Full_Wall',(x,2.35,1.86),(.4,3.7,3.72),'stone',.035)
    solid(('West' if side<0 else 'East')+'_Cutaway_Wall',(x,-1.75,.34),(.4,4.5,.68),'stone',.035)
    box('Side_Cutaway_Coping',(x,-1.75,.70),(.5,4.55,.12),'stone_light',.025)
    box('Side_Wall_Cornice',(x,2.35,3.72),(.57,3.84,.18),'stone_light',.025)
    # Interior wooden wall base and visible framed panels, below library shelves.
    box('Side_Wainscot_Back',(side*4.81,2.23,.53),(.10,3.48,1.02),'wood_dark',.02)
    box('Side_Wainscot_Rail',(side*4.73,2.23,1.08),(.16,3.5,.12),'wood_light',.02)
    for yy in [.9,1.55,2.20,2.85,3.50]:
        box('Side_Wainscot_Inset',(side*4.74,yy,.54),(.075,.54,.76),'wood',.014)

# Pilasters are aligned to load-bearing window piers and tied into cornices.
for x in [-4.85,-1.35,1.35,4.85]:
    box('North_Pilaster_Plinth',(x,3.65,.21),(.43,.53,.40),'stone_light',.025)
    box('North_Pilaster_Shaft',(x,3.76,1.93),(.29,.34,3.05),'stone',.018)
    for zz in [.43,3.36]:box('North_Pilaster_Collar',(x,3.66,zz),(.43,.51,.13),'stone_light',.015)
    box('North_Pilaster_Capital',(x,3.69,3.51),(.54,.56,.19),'stone_light',.025)
box('North_Cornice_Lower',(0,3.91,3.63),(10.55,.59,.15),'stone_light',.025)
box('North_Cornice_Crown',(0,3.97,3.78),(10.68,.68,.16),'stone',.035)
box('North_Timber_Beam',(0,3.64,3.48),(10.0,.18,.12),'wood_dark',.02)

# Foreground entrance: an actual 1.8m gap, rounded stone jambs and threshold,
# not a freestanding door on floor. Roof/upper arch is cut away for playability.
for side in [-1,1]:
    x=side*3.03
    solid('South_Entrance_Wall',(x,-4.04,.30),(4.24,.36,.60),'stone',.04)
    box('South_Entrance_Cap',(x,-4.04,.63),(4.30,.48,.12),'stone_light',.025)
    px=side*1.0
    solid('Entrance_Jamb_Base',(px,-4.02,.25),(.34,.48,.48),'stone_light',.03)
    solid('Entrance_Cut_Jamb',(px,-4.02,.72),(.24,.37,.50),'stone',.025)
    box('Entrance_Jamb_Cap',(px,-4.02,.99),(.39,.48,.12),'stone_light',.02)
box('Entrance_Threshold',(0,-3.98,.018),(1.80,.50,.035),'stone_light',.012)
# Shallow exterior step grounds the open-front architectural slice.
box('Entrance_Step',(0,-4.42,-.18),(2.18,.62,.22),'stone',.03)

(ROOT/'art/architecture_colliders.json').write_text(json.dumps(colliders,indent=2),encoding='utf8')
# Save the editable construction first; only the runtime export is consolidated.
# Every architectural part is static. One surface per material avoids 515 draw
# calls while retaining all individually named source meshes in the .blend.
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art/architecture.blend'))
bpy.ops.object.select_all(action='SELECT')
bpy.context.view_layer.objects.active=next(iter(bpy.context.scene.objects))
bpy.ops.object.convert(target='MESH')
groups={}
for ob in list(bpy.context.scene.objects):
    if ob.type=='MESH':groups.setdefault(ob.data.materials[0].name,[]).append(ob)
for material,objects in groups.items():
    bpy.ops.object.select_all(action='DESELECT')
    for ob in objects:ob.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    bpy.ops.object.join();joined=bpy.context.object
    joined.name='Architecture_Static_'+material
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=str(ROOT/'assets/models/architecture.glb'),export_format='GLB',export_apply=True,export_yup=True,export_extras=True)
print('ASSET_EXPORTED architecture (static material batches; editable source preserved)')
deps=bpy.context.evaluated_depsgraph_get();tri=0
for ob in bpy.context.scene.objects:
    if ob.type=='MESH':
        ev=ob.evaluated_get(deps);me=ev.to_mesh();me.calc_loop_triangles();tri+=len(me.loop_triangles);ev.to_mesh_clear()
print('ARCHITECTURE_STATS',len(bpy.context.scene.objects),'objects',tri,'evaluated triangles',len(colliders),'colliders')

if '--preview' in sys.argv:
    # Standalone structure inspection, not a substitute for integrated Godot QA.
    from mathutils import Vector
    scene=bpy.context.scene
    scene.render.engine='BLENDER_EEVEE_NEXT'
    scene.render.resolution_x=1440;scene.render.resolution_y=900;scene.render.resolution_percentage=100
    scene.world.color=(.12,.14,.20)
    camera=bpy.data.cameras.new('Structure_Review_Camera');ob=bpy.data.objects.new('Structure_Review_Camera',camera)
    scene.collection.objects.link(ob);ob.location=(8,-14,14)
    ob.rotation_euler=(Vector((0,.3,1.2))-ob.location).to_track_quat('-Z','Y').to_euler()
    camera.type='ORTHO';camera.ortho_scale=17.8;scene.camera=ob
    for name,pos,power,color,scale in [('Warm_Key',(-4,-3,9),1800,(1,.79,.58),8),('Cool_Fill',(4,3,7),1100,(.52,.65,1),6)]:
        data=bpy.data.lights.new(name,'AREA');data.energy=power;data.color=color;data.shape='DISK';data.size=scale
        o=bpy.data.objects.new(name,data);scene.collection.objects.link(o);o.location=pos
        o.rotation_euler=(Vector((0,1,1))-o.location).to_track_quat('-Z','Y').to_euler()
    scene.render.filepath=str(ROOT.parents[1]/'reports/hd2d/architecture-preview.png')
    bpy.ops.render.render(write_still=True)
