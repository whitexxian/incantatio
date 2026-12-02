"""Purpose-built duel boundary furnishings; metres, Blender Z-up, Godot (x,z,-y).
Existing academy materials linked unchanged. Editable forms kept in duel_details.blend.
No bitmap concept is loaded or used as a material. Build is deterministic/idempotent.
"""
from pathlib import Path
import bpy, math, random, json
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[1]
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
for path in ['architecture.blend','furniture.blend']:
    with bpy.data.libraries.load(str(ROOT/'art'/path),link=False) as (src,dst):dst.materials=src.materials
def material(name,color,metal=0,rough=.7):
    m=bpy.data.materials.get(name)
    if m:return m
    m=bpy.data.materials.new(name);m.use_nodes=True;m.diffuse_color=(*color,1)
    p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*color,1)
    p.inputs['Metallic'].default_value=metal;p.inputs['Roughness'].default_value=rough
    return m
material('duel_bronze',(.19,.14,.075),.7,.34)
material('duel_glass',(.12,.23,.24),.12,.27)
material('duel_plum',(.10,.028,.07),0,.93)
material('duel_soil',(.035,.022,.012),0,1)
material('duel_leaf',(.045,.13,.065),0,.82)
material('duel_leaf_light',(.12,.22,.095),0,.86)
def finish(o,name,mat,bevel=0):
    o.name=name;o.data.materials.append(bpy.data.materials.get(mat))
    if bevel:
        m=o.modifiers.new('Crafted softened edges','BEVEL');m.width=bevel;m.segments=2
        o.modifiers.new('Weighted normals','WEIGHTED_NORMAL')
    return o
def box(name,point,size,mat='wood',bevel=.012):
    bpy.ops.mesh.primitive_cube_add(size=1,location=point);o=bpy.context.object;o.dimensions=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    return finish(o,name,mat,bevel)
def rod(name,a,b,r=.018,mat='duel_bronze'):
    a,b=Vector(a),Vector(b)
    bpy.ops.mesh.primitive_cylinder_add(vertices=12,radius=r,depth=(b-a).length,location=(a+b)/2)
    o=bpy.context.object;o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler()
    return finish(o,name,mat)
def mesh(name,verts,faces,mat):
    me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update()
    o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o);return finish(o,name,mat)
MANIFEST={'units':'metres','coordinate':'Blender Z-up, Godot (x,z,-y)','source':'art/duel_build_details.py','modules':{}}
def module(name,fn):
    before=set(bpy.data.objects);fn();parts=list(set(bpy.data.objects)-before)
    root=bpy.data.objects.new(name,None);bpy.context.collection.objects.link(root)
    for o in parts:
        world=o.matrix_world.copy();o.parent=root;o.matrix_world=world
    MANIFEST['modules'][name]={'parts':len(parts),'collision':'none; boundary-only visual'}
    return root
def bench():
    box('Seat solid walnut',(0,0,.43),(2.0,.36,.09),'wood',.018)
    box('Seat inset upholstered pad',(0,-.015,.485),(1.86,.30,.05),'cloth',.016)
    for x in [-.83,.83]:
        for y in [-.12,.12]:box('Trestle leg',(x,y,.21),(.07,.07,.42),'wood_light')
        box('Trestle foot',(x,0,.06),(.18,.34,.09),'wood_dark')
        rod('Backrest upright',(x,.15,.4),(x,.15,.92),.027,'wood')
    box('Carved low back',(0,.16,.77),(2,.055,.22),'wood',.02)
    for x in [-.5,0,.5]:box('Backrest recessed panels',(x,.124,.77),(.40,.015,.12),'cloth',.006)
    box('Backrest crown',(0,.16,.92),(2.07,.08,.07),'wood_light',.012)
def banner():
    w=.6;h=1.35
    vertices=[(-w/2,0,0),(w/2,0,0),(w/2,0,-h+.18),(0,0,-h),(-w/2,0,-h+.18)]
    ob=mesh('Embroidered pointed pennant',vertices,[(0,1,2,3,4)],'cloth')
    sol=ob.modifiers.new('Woven thickness','SOLIDIFY');sol.thickness=.012
    rod('Pennant crossbar',(-.39,0,.025),(.39,0,.025),.022)
    for a,b in zip(vertices,vertices[1:]+vertices[:1]):rod('Pennant sewn hem',(a[0],-.012,a[2]),(b[0],-.012,b[2]),.007,'brass')
    points=[]
    for i in range(16):
        a=math.pi/2+i*math.tau/16;r=.16 if i%2==0 else .065
        points.append((math.cos(a)*r,-.025,-.56+math.sin(a)*r))
    mesh('Eight point academy embroidery',points,[tuple(range(16))],'brass')
def greenhouse():
    # Thin opaque tinted glazing is physically authored PBR, not simulated garden scenery.
    box('Greenhouse stone plinth',(0,0,.34),(3.0,.24,.68),'stone',.02)
    for x in [-1.46,-.5,.5,1.46]:
        rod('Greenhouse structural mullion',(x,0,.65),(x,0,3.25),.032)
        box('Greenhouse square shoe',(x,0,.70),(.12,.15,.16),'duel_bronze')
    for z in [.74,1.55,2.4,3.25]:rod('Greenhouse glazing transom',(-1.5,0,z),(1.5,0,z),.023)
    for x in [-.98,0,.98]:
        for z,h in [(1.13,.73),(1.97,.78),(2.82,.78)]:box('Tinted horticultural glass',(x,.025,z),(.92,.018,h),'duel_glass',0)
    for x in [-1.46,1.46]:rod('Glasshouse diagonal brace',(x,0,2.4),(x*.34,0,3.25),.02)
    box('Glasshouse bronze cornice',(0,0,3.3),(3.08,.18,.10),'duel_bronze',.012)
def trough():
    box('Raised cultivation trough',(0,0,.45),(2.08,.40,.32),'wood_dark',.015)
    box('Trough moulded lip',(0,0,.61),(2.16,.43,.08),'wood_light',.01)
    box('Soil bed',(0,0,.657),(1.99,.31,.025),'duel_soil',0)
    for x in [-.85,.85]:box('Trough trestle',(x,0,.16),(.09,.30,.32),'wood')
    rng=random.Random(740)
    for i in range(9):
        x=-.88+i*.22;y=rng.uniform(-.06,.06);height=rng.uniform(.24,.48)
        rod('Horticultural stem',(x,y,.66),(x,y,.66+height),.009,'duel_leaf')
        for j in range(3):
            a=j*2.2+i;z=.73+j*height*.25;vx=math.cos(a)*.15;vy=math.sin(a)*.12
            verts=[(x,y,z),(x+vx*.45-vy*.22,y+vy*.45+vx*.22,z+.07),(x+vx,y+vy,z+.10),(x+vx*.45+vy*.22,y+vy*.45-vx*.22,z+.055)]
            mesh('Whole lanceolate botanical leaf',verts,[(0,1,2),(0,2,3)],'duel_leaf_light' if j%2 else 'duel_leaf')
def curtain():
    n=24;verts=[]
    for z in [0,-2.3]:
        for i in range(n+1):
            u=i/n;x=(u-.5)*.85
            # gathered waist retains a clear fabric silhouette rather than a flat rectangle.
            if z<0:x*=.78
            y=.065*math.cos(u*math.pi*10)
            verts.append((x,y,z))
    faces=[(i,i+1,n+2+i,n+1+i) for i in range(n)]
    ob=mesh('Pleated plum review drape',verts,faces,'duel_plum')
    sol=ob.modifiers.new('Fabric body','SOLIDIFY');sol.thickness=.018
    rod('Curtain rail',(-.55,0,.04),(.55,0,.04),.028)
    rod('Curtain gold lower hem',(-.33,-.07,-2.28),(.33,-.07,-2.28),.014,'brass')
def dais():
    box('Shallow assessor dais',(0,0,.055),(5.6,.52,.11),'wood_dark',.018)
    box('Dais front carved nosing',(0,-.265,.09),(5.66,.04,.06),'wood_light',.008)
def directory():
    box('Directory walnut case',(0,0,1.20),(1.25,.18,1.3),'wood',.025)
    box('Directory indigo backing',(0,-.103,1.2),(1.10,.025,1.14),'cloth',.005)
    for x in [-.50,.50]:box('Directory brass frame',(x,-.13,1.2),(.025,.025,1.08),'brass',.004)
    for z in [.68,1.72]:box('Directory brass frame',(0,-.13,z),(1.02,.025,.025),'brass',.004)
    for z in [.9,1.13,1.36,1.59]:box('Directory parchment entries',(0,-.128,z),(.86,.014,.13),'paper',.003)
    for x in [-.44,.44]:box('Directory support',(x,0,.32),(.065,.09,.64),'wood_dark')
def observatory():
    # Semantic extraction from the accepted sample's real model, preserving parts.
    # The public welcome hall gets the actual observational apparatus, no bitmap.
    with bpy.data.libraries.load(str(ROOT/'art/props.blend'),link=False) as (src,dst):
        dst.objects=[name for name in src.objects if name.startswith(('Armillary ','Plinth brass','Zodiac brass','Quartz brass','CrystalCore','CrystalPivot'))]
    for ob in dst.objects:
        if ob is not None:bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.update()
for name,fn in [('ObservationBench',bench),('AcademyPennant',banner),('GreenhouseBay',greenhouse),('CultivationTrough',trough),('ReviewDrape',curtain),('AssessorDais',dais),('PublicDirectory',directory),('PublicArmillary',observatory)]:module(name,fn)
MANIFEST['modules']['PublicArmillary']['source']='art/props.blend accepted HD-2D sample; original mesh and material extraction'
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art/duel_details.blend'))
# Export evaluated meshes grouped by material under stable semantic roots.
for root in [o for o in bpy.context.scene.objects if o.type=='EMPTY' and o.parent is None]:
    parts=[o for o in root.children if o.type=='MESH']
    bpy.ops.object.select_all(action='DESELECT')
    for o in parts:o.select_set(True)
    bpy.context.view_layer.objects.active=parts[0];bpy.ops.object.convert(target='MESH')
    groups={}
    for o in root.children:
        if o.type=='MESH':groups.setdefault(o.data.materials[0].name,[]).append(o)
    for mat,objects in groups.items():
        bpy.ops.object.select_all(action='DESELECT')
        for o in objects:o.select_set(True)
        bpy.context.view_layer.objects.active=objects[0]
        if len(objects)>1:bpy.ops.object.join()
        bpy.context.object.name=root.name+'__'+mat
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=str(ROOT/'assets/models/duel_details.glb'),export_format='GLB',export_yup=True,export_apply=True)
(ROOT/'art/duel_details_manifest.json').write_text(json.dumps(MANIFEST,indent=2),encoding='utf-8')
print('DUEL_DETAILS_EXPORTED',len(MANIFEST['modules']))
