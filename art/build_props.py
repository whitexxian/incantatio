"""Editable brass armillary, crystal, textiles and purposeful academy props."""
import sys, math, random, json
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from common import *
reset()
random.seed(73)
# A low textile at the focal device. Actual geometry, no painted environment plate.
box('Woven teal island',(0,0,.018),(3.1,2.9,.028),'teal',.012)
for x in [-1.45,1.45]:box('Rug woven side band',(x,0,.035),(.035,2.72,.006),'brass',.002)
for y in [-1.35,1.35]:box('Rug woven end band',(0,y,.035),(2.92,.035,.006),'brass',.002)
for x in [-1.3,1.3]:
    for y in [-1.18,1.18]:
        pts=[(x,y+.09,.042),(x+.09,y,.042),(x,y-.09,.042),(x-.09,y,.042)]
        curve('Woven compass corner',pts,.012,'paper',True)
for y in [-1.46,1.46]:
    for i in range(40):rod('Rug fringe',(-1.47+i*.075,y,.017),(-1.47+i*.075,y+(.07 if y>0 else -.07),.017),.008,'paper')
# Turned stone-and-walnut stepped pedestal, fluted base, brass inlays.
cyl('Armillary stone plinth',(0,0,.10),.66,.15,'stone_dark',64)
cyl('Armillary brass foot',(0,0,.20),.57,.08,'brass',64)
cyl('Armillary fluted drum',(0,0,.38),.46,.30,'wood',12)
for i in range(12):
    a=i*math.tau/12;rod('Plinth brass fluting',(.447*math.cos(a),.447*math.sin(a),.25),(.447*math.cos(a),.447*math.sin(a),.51),.012,'brass')
cyl('Armillary bevelled cornice',(0,0,.56),.51,.10,'brass',64,radius2=.43)
cyl('Armillary turned stem',(0,0,.79),.10,.38,'brass',32,radius2=.065)
cyl('Armillary shoulder',(0,0,1.01),.18,.09,'brass',32)
center=(0,0,1.55)
torus('Armillary equatorial band',center,.76,.033,'brass',(.42,.18,0))
torus('Armillary meridian band',center,.76,.026,'brass',(math.pi/2,.4,.3))
torus('Armillary zodiac band',center,.72,.022,'brass',(.9,.9,0))
for i in range(24):
    a=i*math.tau/24
    # Small engraved index studs on a physically circular orbit.
    sphere('Zodiac brass index',(.76*math.cos(a),.76*math.sin(a),1.55),(.026,.026,.026),'brass_light')
rod('Armillary axle',(0,0,1.0),(0,0,2.3),.022,'brass')
sphere('Armillary north finial',(0,0,2.34),(.07,.07,.10),'brass')
# Crystal grouping exported with meaningful pivot for Godot animation.
pivot=bpy.data.objects.new('CrystalPivot',None);bpy.context.collection.objects.link(pivot);pivot.location=(0,0,1.55)
verts=[(0,0,.47)]+[(.23*math.cos(i*math.tau/6),.23*math.sin(i*math.tau/6),.16) for i in range(6)]+[(.18*math.cos(i*math.tau/6),.18*math.sin(i*math.tau/6),-.20) for i in range(6)]+[(0,0,-.42)]
faces=[]
for i in range(6):
    j=(i+1)%6;faces.extend([(0,1+i,1+j),(1+i,7+i,7+j,1+j),(13,7+j,7+i)])
mesh=bpy.data.meshes.new('Faceted quartz topology');mesh.from_pydata(verts,[],faces);mesh.update()
o=bpy.data.objects.new('CrystalCore',mesh);bpy.context.collection.objects.link(o);o.data.materials.append(mat('crystal'));o.parent=pivot
for i in range(6):
    for a,b in [(verts[0],verts[1+i]),(verts[1+i],verts[7+i]),(verts[7+i],verts[13])]:
        o=rod('Quartz brass seam',a,b,.006,'brass_light');o.parent=pivot
# Hanging chandelier in north third, avoids focal character silhouette.
torus('Chandelier wrought ring',(.2,2.1,3.05),.65,.035,'brass')
for i in range(6):
    a=i*math.tau/6;x=.2+.65*math.cos(a);y=2.1+.65*math.sin(a)
    rod('Chandelier suspension',(x,y,3.05),(.2,2.1,3.8),.012,'wood_dark')
    cyl('Chandelier candle cup',(x,y,3.10),.085,.04,'brass')
    cyl('Chandelier wax candle',(x,y,3.22),.034,.22,'paper')
    sphere('Chandelier candle flame',(x,y,3.37),(.025,.025,.07),'flame')
# Lantern sconces are anchored to real stone piers, matching the Godot local lights.
for x in [-1.35,1.35]:
    box('Pier sconce backplate',(x,3.48,1.95),(.16,.07,.40),'brass',.035)
    curve('Pier sconce curled bracket',[(x,3.42,1.83),(x,3.20,1.83),(x,3.11,1.94),(x,3.11,2.13)],.022,'brass')
    cyl('Lantern lower tray',(x,3.11,2.14),.14,.045,'brass',6)
    cyl('Lantern peaked hood',(x,3.11,2.50),.17,.11,'brass',6,radius2=.035)
    for i in range(6):
        a=i*math.tau/6
        rod('Lantern frame',(x+.12*math.cos(a),3.11+.12*math.sin(a),2.16),(x+.12*math.cos(a),3.11+.12*math.sin(a),2.45),.008,'brass')
    cyl('Lantern wax',(x,3.11,2.27),.035,.18,'paper',20)
    sphere('Lantern gentle flame',(x,3.11,2.39),(.022,.022,.055),'flame')
def bottle(x,y,z,h,c):
    cyl('Potion glass body',(x,y,z+h*.28),h*.22,h*.50,c,20)
    sphere('Potion shoulder',(x,y,z+h*.52),(h*.22,h*.22,h*.19),c)
    cyl('Potion glass neck',(x,y,z+h*.72),h*.085,h*.30,c,20)
    cyl('Potion cork',(x,y,z+h*.90),h*.095,h*.08,'wood_light',16)
    torus('Potion neck seal',(x,y,z+h*.72),h*.09,.009,'brass')
# Props match furniture workbench at (3.65,2.6), tabletop .9.
for x,y,h,c in [(2.8,2.68,.35,'glass_blue'),(3.12,2.82,.46,'glass_purple'),(3.42,2.7,.28,'crystal'),(4.2,2.85,.42,'glass_blue')]:bottle(x,y,.96,h,c)
cyl('Retort stand foot',(3.85,2.55,.98),.17,.035,'brass')
rod('Retort stand',(3.85,2.55,1),(3.85,2.55,1.82),.022,'brass')
rod('Retort clamp',(3.85,2.55,1.68),(3.60,2.55,1.68),.018,'brass')
sphere('Copper retort bulb',(3.6,2.55,1.48),(.17,.17,.23),'brass')
curve('Retort curved spout',[(3.6,2.55,1.68),(3.52,2.55,1.82),(3.3,2.55,1.83),(3.18,2.55,1.73)],.035,'brass')
# Books and softly rolled parchment have volume and clear page edges.
lx,ly=-3.85,1.55
cyl('Reading lamp turned foot',(lx,ly,.07),.22,.12,'brass',40)
cyl('Reading lamp column',(lx,ly,.75),.023,1.30,'brass',24)
for z in [.17,1.22,1.36]:torus('Lamp turned collar',(lx,ly,z),.044,.011,'brass')
cyl('Reading lamp linen shade',(lx,ly,1.48),.28,.32,'paper',48,radius2=.12)
torus('Shade lower bound',(lx,ly,1.32),.28,.012,'brass')
torus('Shade upper bound',(lx,ly,1.64),.12,.009,'brass')
sphere('Lamp finial',(lx,ly,1.69),(.035,.035,.055),'brass')
for x,y,z in [(-3,-1.0,.85),(2.9,-2.1,.85)]:
    box('Closed study volume',(x+.25,y,z),(.34,.25,.055),'cloth',.008)
    box('Page block',(x+.25,y,z+.038),(.30,.23,.035),'paper',.004)
    box('Book upper binding',(x+.25,y,z+.061),(.34,.25,.018),'cloth',.006)
    cyl('Ink pot',(x-.36,y+.05,z+.045),.06,.08,'ink',20)
    o=cyl('Parchment rolled end',(x-.10,y,z+.05),.035,.28,'paper',20);o.rotation_euler[1]=math.pi/2
# A portable levitation practice book, independent root for interaction.
root=bpy.data.objects.new('PracticeBook',None);bpy.context.collection.objects.link(root);root.location=(1.95,-1.6,.12)
for name,loc,size,m in [('Practice cover',(0,0,0),(.38,.29,.07),'cloth'),('Practice pages',(0,0,.045),(.34,.26,.05),'paper'),('Practice gold clasp',(.17,-.07,.075),(.045,.10,.025),'brass')]:
    o=box(name,loc,size,m,.006);o.parent=root
# Living west corner, raised urn and grouped leaves, no random clutter.
for x,y in [(-4.15,.1)]:
    cyl('Ceramic planter',(x,y,.25),.22,.45,'teal',32,radius2=.29)
    torus('Planter lip',(x,y,.48),.29,.025,'brass')
    for i in range(11):
        a=i*2.4;h=.6+random.random()*.5
        tip=(x+.32*math.cos(a),y+.32*math.sin(a),h)
        curve('Plant stem',[(x,y,.46),(x+.1*math.cos(a),y+.1*math.sin(a),h*.8),tip],.009,'wood_dark')
        o=sphere('Botanical leaf',tip,(.08,.19,.035),'teal');o.rotation_euler=(.5*math.sin(a),.5*math.cos(a),a)
export('props')
# Source above remains independently editable. Batch evaluated static geometry by
# material AND animation parent for the runtime GLB, preserving both movable roots.
bpy.ops.object.select_all(action='DESELECT')
for o in bpy.context.scene.objects:
    if o.type in ['MESH','CURVE']:o.select_set(True)
bpy.context.view_layer.objects.active=next(o for o in bpy.context.scene.objects if o.type=='MESH')
bpy.ops.object.convert(target='MESH')
groups={}
for o in list(bpy.context.scene.objects):
    if o.type=='MESH':groups.setdefault((o.parent.name if o.parent else '',o.data.materials[0].name),[]).append(o)
for (parent,m),objects in groups.items():
    bpy.ops.object.select_all(action='DESELECT')
    for o in objects:o.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    if len(objects)>1:bpy.ops.object.join()
    bpy.context.object.name=('Animated_' if parent else 'Static_')+m
bpy.ops.export_scene.gltf(filepath=str(ROOT/'assets/models/props.glb'),export_format='GLB',export_apply=True,export_yup=True)
print('BATCHED_PROPS',len(groups),'material-parent groups')
(ROOT/'art/props_colliders.json').write_text(json.dumps([{'name':'Armillary','center':[0,0,.45],'size':[1.15,1.15,.9]},{'name':'West planter','center':[-4.15,.1,.3],'size':[.5,.5,.6]},{'name':'Reading lamp','center':[-3.85,1.55,.6],'size':[.36,.36,1.2]}],indent=2))
