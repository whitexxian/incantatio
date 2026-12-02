"""Reusable academy interactables, meters/Z-up, every named root at (0,0,0).

Uses existing common.py material library without rewriting shared texture files.
Save fully editable component source first; batch only per asset root/material for GLB.
"""
import bpy, math, json, sys, random
from pathlib import Path
from mathutils import Vector
sys.path.insert(0,str(Path(__file__).resolve().parent))
from common import ROOT,PALETTE,reset,mat,box,cyl,sphere,torus,rod,curve,finish
reset();random.seed(74)
scene=bpy.context.scene
scene.unit_settings.system='METRIC';scene.unit_settings.scale_length=1
# Append existing materials (all texture pixels remain untouched).
for source in ['architecture.blend','furniture.blend','props.blend']:
    with bpy.data.libraries.load(str(ROOT/'art'/source),link=False) as (src,dst):
        dst.materials=[name for name in src.materials if name in PALETTE and name not in bpy.data.materials]
for required in ['wood','wood_light','wood_dark','stone','stone_light','stone_dark','brass','brass_light','paper','teal','cloth','crystal','flame','glass_blue']:
    if required not in bpy.data.materials:
        # Plain-color missing roles are allowed; textural stone/wood roles must exist.
        if required.startswith(('stone','wood')):raise RuntimeError('Missing inherited material '+required)
        mat(required)

def custom(name,base,rgba,metal=None,rough=None):
    m=bpy.data.materials[base].copy();m.name=name;m.diffuse_color=rgba
    p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=rgba
    if metal is not None:p.inputs['Metallic'].default_value=metal
    if rough is not None:p.inputs['Roughness'].default_value=rough
    return m
iron=custom('academy_iron','brass',(.20,.24,.28,1),.75,.48)
ice=custom('academy_ice','glass_blue',(.20,.51,.61,.58),0,.24)
ice.surface_render_method='DITHERED';ice.node_tree.nodes['Principled BSDF'].inputs['Alpha'].default_value=.58
ice.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value=.05
seam=custom('academy_ice_seam','crystal',(.32,.70,.76,1),0,.35)
seam.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value=.10

roots=[];details={}
def asset(name,description,kind,builder):
    before=set(scene.objects);builder()
    children=[o for o in scene.objects if o not in before]
    root=bpy.data.objects.new(name,None);scene.collection.objects.link(root)
    root.empty_display_type='PLAIN_AXES';root['semantic_kind']=kind;root['origin_contract']='floor foot,meters,Zup'
    # Floor anchors are precise even for a rounded/bevelled strand or sphere.
    deps=bpy.context.evaluated_depsgraph_get();floor_points=[]
    for o in children:
        if o.type in ['MESH','CURVE']:
            ev=o.evaluated_get(deps);me=ev.to_mesh()
            floor_points.extend((o.matrix_world@v.co).z for v in me.vertices);ev.to_mesh_clear()
    offset=-min(floor_points)
    for o in children:o.location.z+=offset;o.parent=root
    roots.append(root);details[name]={'description':description,'semantic_kind':kind,'editable_parts':len(children)}
    return root

def rivet(name,pos,r=.009,material='brass'):
    return sphere(name,pos,(r,r,r*.65),material)

def crate():
    # Separate tongue-and-groove panels, corner posts, lid and recessed frame.
    box('Crate dark interior',(0,0,.25),(.50,.45,.47),'wood_dark',.018)
    for i in range(5):
        x=-.22+i*.11
        box('Crate lid plank',(x,0,.484),(.105,.46,.032),'wood_light',.005)
        for y in [-.241,.241]:box('Crate front back plank',(x,y,.25),(.102,.024,.40),'wood',.006)
    for x in [-.264,.264]:
        for i in range(4):box('Crate side slat',(x,-.172+i*.114,.25),(.025,.106,.40),'wood',.005)
    for x in [-.245,.245]:
        for y in [-.220,.220]:box('Crate corner stile',(x,y,.25),(.06,.06,.50),'wood_light',.009)
    for y in [-.25,.25]:
        for z in [.055,.444]:box('Crate frame rail',(0,y,z),(.55,.028,.055),'wood_dark',.006)
        # Actual diagonal brace rather than a painted cross.
        brace=box('Crate diagonal brace',(0,y,.25),(.043,.022,.50),'wood_light',.004)
        brace.rotation_euler[1]=.68
    for x in [-.24,.24]:
        for y in [-.247,.247]:
            for z in [.06,.44]:
                o=sphere('Crate corner brass nail',(x,y,z),(.009,.006,.009),'brass')
    for x in [-.18,.18]:box('Crate lid strap',(x,0,.505),(.028,.46,.009),'brass',.003)

def book():
    box('Book lower leather board',(0,0,.006),(.35,.25,.012),'cloth',.006)
    box('Book page block',(.006,0,.030),(.323,.224,.032),'paper',.004)
    box('Book upper leather board',(0,0,.052),(.35,.25,.012),'cloth',.006)
    box('Book rounded spine',(-.168,0,.030),(.025,.25,.050),'wood_dark',.010)
    for y in [-.095,.095]:box('Book spine raised rib',(-.173,y,.030),(.014,.014,.048),'brass',.004)
    for z in [.020,.029,.038]:box('Book individual page fore-edge',(.170,0,z),(.004,.21,.002),'stone_light',.0005)
    for x in [-.135,.135]:
        for y in [-.091,.091]:
            box('Book embossed corner',(x,y,.060),(.042,.036,.004),'brass',.003)
    box('Book inset title plaque',(.008,0,.061),(.086,.11,.003),'brass',.006)
    box('Book clasp hinge',(.166,-.026,.035),(.021,.055,.045),'brass',.004)
    box('Book clasp cover',(.139,-.026,.065),(.07,.025,.010),'brass',.003)

def stone_cube():
    box('Stone hand-hewn body',(0,0,.25),(.50,.50,.50),'stone',.027)
    box('Stone chipped top face',(-.008,.006,.493),(.444,.452,.012),'stone_light',.009)
    curve('Stone face fissure',[(-.15,-.251,.39),(-.08,-.252,.33),(-.10,-.251,.22),(-.02,-.251,.14)],.003,'stone_dark')
    curve('Stone top vein',[(-.18,.07,.501),(-.08,.04,.501),(-.025,-.02,.501),(.12,-.04,.501)],.003,'stone_dark')

def ice_cube():
    box('Ice chamfered shell',(0,0,.25),(.50,.50,.50),'academy_ice',.045)
    # Interior fractured planes and branching veins give genuine depth.
    o=box('Ice internal fracture',(0,0,.25),(.006,.38,.40),'academy_ice_seam',.004);o.rotation_euler[1]=.24
    curve('Ice front long vein',[(-.18,-.248,.44),(-.04,-.257,.31),(-.08,-.257,.20),(.03,-.25,.06)],.004,'academy_ice_seam')
    curve('Ice branching vein',[(-.04,-.257,.31),(.11,-.257,.29),(.20,-.247,.39)],.003,'academy_ice_seam')
    curve('Ice crown fracture',[(-.18,-.12,.489),(-.04,-.04,.501),(.10,.11,.49)],.004,'academy_ice_seam')

def banded_sphere(material,band):
    sphere('Sphere core',(0,0,.15),(.145,.145,.145),material)
    torus('Sphere equator band',(0,0,.15),.142,.007,band)
    torus('Sphere meridian band',(0,0,.15),.142,.007,band,(math.pi/2,0,0))
    for i in range(8):
        a=i*math.tau/8
        sphere('Sphere raised rivet',(.144*math.cos(a),.144*math.sin(a),.15),(.006,.006,.006),'brass')

def stone_sphere():
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3,radius=.15,location=(0,0,.15))
    o=finish(bpy.context.object,'Stone sphere faceted body','stone',.004)
    curve('Stone sphere quartz seam',[(-.10,-.09,.21),(-.05,-.139,.18),(.01,-.147,.16),(.07,-.13,.14),(.12,-.08,.10)],.003,'stone_light')

def barrier():
    for x in [-.20,.20]:
        box('Barrier upright',(x,0,.49),(.065,.13,.98),'wood_light',.012)
        cyl('Barrier cap peg',(x,0,.985),.033,.03,'brass',16)
    for i in range(5):
        x=-.16+i*.08
        box('Barrier slatted panel',(x,0,.49),(.065,.055,.84),'wood',.007)
    for z in [.14,.79]:box('Barrier cross rail',(0,-.054,z),(.49,.035,.075),'wood_dark',.007)
    brace=box('Barrier diagonal reinforcement',(0,-.075,.46),(.05,.03,.77),'wood_light',.005);brace.rotation_euler[1]=.43
    for x in [-.17,.17]:
        for z in [.14,.79]:sphere('Barrier nail',(x,-.079,z),(.012,.006,.012),'brass')

def dummy(metal=False):
    body='academy_iron' if metal else 'wood';trim='brass' if metal else 'wood_light'
    cyl('Dummy circular foot',(0,0,.04),.21,.08,'stone_dark' if metal else 'wood_dark',32)
    cyl('Dummy foot ferrule',(0,0,.10),.085,.05,trim,24)
    cyl('Dummy central stake',(0,0,.50),.047,.78,body,24)
    cyl('Dummy torso lower',(0,0,.57),.115,.37,body,28,radius2=.145)
    cyl('Dummy shoulder ring',(0,0,.79),.146,.05,trim,28)
    rod('Dummy cross arms',(-.18,0,.75),(.18,0,.75),.04,body)
    for x in [-.20,.20]:sphere('Dummy hand cap',(x,0,.75),(.028,.052,.052),trim)
    cyl('Dummy neck',(0,0,.87),.054,.12,trim,24)
    sphere('Dummy shaped head',(0,0,1.055),(.13,.115,.145),body)
    torus('Dummy head brow seam',(0,0,1.05),.116,.009,trim,(math.pi/2,0,0))
    for rr in [.075,.039]:torus('Dummy chest target ring',(0,-.143,.65),rr,.009,trim,(math.pi/2,0,0))
    sphere('Dummy chest bullseye',(0,-.151,.65),(.014,.009,.014),'brass')
    for x in [-.047,.047]:sphere('Dummy carved eye',(x,-.108,1.085),(.014,.010,.009),'stone_dark')

def rope():
    for strand in range(3):
        phase=strand*math.tau/3
        pts=[]
        for i in range(193):
            z=.65*i/192;a=phase+z/.65*math.tau*12
            pts.append((.015*math.cos(a),.015*math.sin(a),z))
        o=curve('Rope twisted strand',pts,.009,'wood_light');o.data.bevel_resolution=1
    for z in [.025,.625]:torus('Rope end binding',(0,0,z),.023,.003,'wood_dark')

def brazier():
    for i in range(3):
        a=i*math.tau/3;x,y=.18*math.cos(a),.18*math.sin(a)
        sphere('Brazier curled foot',(x,y,.025),(.05,.05,.025),'brass')
        rod('Brazier tapered leg',(x,y,.035),(.10*math.cos(a),.10*math.sin(a),.40),.016,'brass')
    torus('Brazier lower stabilizer',(0,0,.15),.125,.014,'brass')
    cyl('Brazier bowl',(0,0,.43),.13,.20,'brass',40,radius2=.23)
    cyl('Brazier blackened bowl interior',(0,0,.525),.208,.018,'wood_dark',40)
    torus('Brazier rolled lip',(0,0,.535),.231,.016,'brass_light')
    for i in range(6):
        a=i*math.tau/6
        rod('Brazier side flute',(.13*math.cos(a),.13*math.sin(a),.34),(.22*math.cos(a),.22*math.sin(a),.50),.005,'brass_light')
    for x,y in [(-.07,0),(.05,.04),(.03,-.06)]:sphere('Brazier ember',(x,y,.55),(.04,.035,.035),'flame')

def tray(plate=False):
    box('Plate plinth' if plate else 'Tray base',(0,0,.018),(.9,.7,.036),'stone_dark' if plate else 'brass',.015)
    box('Plate inset' if plate else 'Tray felt',(0,0,.040),(.79,.59,.018),'brass' if plate else 'teal',.012)
    for x in [-.435,.435]:box('Raised side border',(x,0,.046),(.03,.67,.028),'brass_light',.006)
    for y in [-.335,.335]:box('Raised end border',(0,y,.046),(.87,.03,.028),'brass_light',.006)
    for x in [-.40,.40]:
        for y in [-.30,.30]:rivet('Inset corner screw',(x,y,.059),.012,'brass_light')
    if plate:
        for x in [-.27,0,.27]:box('Plate pressure rib',(x,0,.055),(.018,.48,.008),'wood_dark',.002)
    else:
        for x in [-.31,.31]:
            for y in [-.22,.22]:
                curve('Tray corner filigree',[(x-.035,y,.053),(x,y+.035,.053),(x+.035,y,.053),(x,y-.035,.053)],.003,'brass_light',True)

def gate():
    # Sliding portcullis leaf; the building module supplies fixed surrounding arch.
    for x in [-.70,.70]:box('Gate moving stile',(x,0,1.15),(.10,.14,2.30),'wood_dark',.015)
    for z in [.10,1.23,2.20]:box('Gate cross rail',(0,0,z),(1.48,.13,.09),'brass',.012)
    for i in range(9):
        x=-.56+i*.14
        rod('Gate iron bar',(x,0,.16),(x,0,2.18),.014,'academy_iron')
        sphere('Gate top finial',(x,0,2.24),(.025,.025,.055),'brass')
    box('Gate lock escutcheon',(0,-.09,1.17),(.19,.06,.25),'brass',.025)
    cyl('Gate lock medallion',(0,-.127,1.19),.063,.012,'brass_light',32).rotation_euler[0]=math.pi/2
    sphere('Gate keyhole',(0,-.136,1.19),(.016,.007,.022),'wood_dark')
    box('Gate keyhole stem',(0,-.136,1.16),(.013,.009,.035),'wood_dark',.002)
    for x in [-.65,.65]:
        for z in [.10,1.23,2.20]:sphere('Gate rail rivet',(x,-.077,z),(.018,.008,.018),'brass_light')

def crystal():
    verts=[(0,0,0),(0,0,.4)]
    for z,r in [(.11,.14),(.29,.13)]:
        verts.extend([(r*math.cos(i*math.tau/6),r*math.sin(i*math.tau/6),z) for i in range(6)])
    faces=[]
    for i in range(6):
        j=(i+1)%6;faces.extend([(0,2+j,2+i),(2+i,2+j,8+j,8+i),(1,8+i,8+j)])
    me=bpy.data.meshes.new('Crystal faceted topology');me.from_pydata(verts,[],faces);me.update()
    o=bpy.data.objects.new('Crystal faceted quartz',me);scene.collection.objects.link(o);o.data.materials.append(mat('crystal'))

asset('Crate','Framed wooden crate, separate slats, corner nails and lid straps','arca',crate)
asset('Book','Leather binding, page layers, spine ribs, embossed corners and clasp','liber',book)
asset('StoneCube','Hand-hewn chamfered block with top facet and shallow fissures','cubus',stone_cube)
asset('IceCube','Chamfered translucent shell, internal fracture plane and veins','cubus',ice_cube)
asset('IronSphere','Metal sphere, equator/meridian bands and rivets','sphaera',lambda:banded_sphere('academy_iron','brass'))
asset('WoodSphere','Wood sphere, dark retaining hoops and brass studs','sphaera',lambda:banded_sphere('wood','wood_dark'))
asset('StoneSphere','Faceted polished stone ball with mineral seam','sphaera',stone_sphere)
asset('Barrier','Slatted wood barricade with frame, nails and diagonal reinforcement','obex',barrier)
asset('TargetDummy','Turned wooden training mannequin with head, arms and chest rings','simulacrum',lambda:dummy(False))
asset('IronDummy','Matching metal training mannequin with metal fittings','simulacrum',lambda:dummy(True))
asset('Rope','Three real helically wound strands with bound ends','funis',rope)
asset('Brazier','Three-foot brass bowl with stabilizer, flutes and ember geometry','lucerna',brazier)
asset('ReturnTray','Low teal-lined return tray, brass corners and continuous raised rim','return_zone',lambda:tray(False))
asset('Plate','Pressure inset with ribs, screws and framed low plinth','pressure_plate',lambda:tray(True))
asset('Gate','Sliding iron-bar portcullis leaf, framed rails and lock','gate',gate)
asset('Crystal','Six-sided quartz with long facets, independent movable origin','crystal',crystal)

deps=bpy.context.evaluated_depsgraph_get()
for root in roots:
    pts=[];tri=0
    for ob in root.children_recursive:
        if ob.type not in ['MESH','CURVE']:continue
        ev=ob.evaluated_get(deps);me=ev.to_mesh();me.calc_loop_triangles();tri+=len(me.loop_triangles)
        pts.extend([ob.matrix_world@v.co for v in me.vertices]);ev.to_mesh_clear()
    lo=[min(v[i] for v in pts) for i in range(3)];hi=[max(v[i] for v in pts) for i in range(3)]
    details[root.name].update({'root_origin':[0,0,0],'bbox_min_xyz':lo,'bbox_max_xyz':hi,'size_xyz':[hi[i]-lo[i] for i in range(3)],'triangles':tri})
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art/academy_props.blend'))
# Keep the editable .blend unmerged. Runtime batches preserve semantic root nodes.
bpy.ops.object.select_all(action='DESELECT')
mesh_objects=[o for o in scene.objects if o.type in ['MESH','CURVE']]
for o in mesh_objects:o.select_set(True)
bpy.context.view_layer.objects.active=mesh_objects[0];bpy.ops.object.convert(target='MESH')
groups={}
for o in list(scene.objects):
    if o.type=='MESH':groups.setdefault((o.parent.name,o.data.materials[0].name),[]).append(o)
for (owner,material),objects in groups.items():
    bpy.ops.object.select_all(action='DESELECT')
    for o in objects:o.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    if len(objects)>1:bpy.ops.object.join()
    bpy.context.object.name=owner+'__'+material
bpy.ops.export_scene.gltf(filepath=str(ROOT/'assets/models/academy_props.glb'),export_format='GLB',export_apply=True,export_yup=True,export_extras=True)
manifest={'schema':1,'source':'art/build_academy_props.py','blend':'art/academy_props.blend','glb':'assets/models/academy_props.glb','units':'meters','Blender_axes':'X right,Y back,Z up','Godot_axes':'X right,Y up,Z front; glTF handles conversion','canonical_pixels_per_meter':80,'root_contract':'Each semantic root has identity transform and local origin(0,0,0), height controlled externally','modules':details,'runtime_mesh_groups':len(groups),'external_assets':[],'materials':'Inherited common.py palette and existing packed PNGs; local ice/iron variants only'}
(ROOT/'art/academy_props_manifest.json').write_text(json.dumps(manifest,indent=2),encoding='utf8')
print('ACADEMY_PROPS_EXPORTED',len(roots),'roots',len(groups),'mesh groups',sum(v['triangles'] for v in details.values()),'triangles')
# Preview uses disposable duplicated objects AFTER save/export. Does not alter assets.
if '--preview' in sys.argv:
    originals=list(scene.objects)
    for ob in originals:
        if ob.parent is None and ob.type=='EMPTY':ob.location=(0,0,-100)
    for i,root in enumerate(roots):
        delta=Vector(((i%4)*2.6-3.9,(i//4)*2.0-3.0,100))
        root.location+=delta
    for x in range(4):
        for y in range(4):box('Preview riser',(x*2.6-3.9,y*2-3,-.05),(1.8,1.45,.10),'stone_dark',.03)
    camera=bpy.data.cameras.new('Asset review camera');cam=bpy.data.objects.new('Asset review camera',camera);scene.collection.objects.link(cam)
    cam.location=(9,-14,14);cam.rotation_euler=(Vector((0,0,.5))-cam.location).to_track_quat('-Z','Y').to_euler();camera.type='ORTHO';camera.ortho_scale=14.8;scene.camera=cam
    scene.world.use_nodes=True;scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.14,.16,.21,1);scene.world.node_tree.nodes['Background'].inputs[1].default_value=.5
    for name,loc,power,color,size in [('Warm key',(-4,-5,10),1700,(1,.78,.55),7),('Cool fill',(5,4,7),1200,(.55,.69,1),6)]:
        data=bpy.data.lights.new(name,'AREA');data.energy=power;data.color=color;data.shape='DISK';data.size=size
        ob=bpy.data.objects.new(name,data);scene.collection.objects.link(ob);ob.location=loc;ob.rotation_euler=(Vector((0,0,.5))-ob.location).to_track_quat('-Z','Y').to_euler()
    scene.render.engine='BLENDER_EEVEE_NEXT';scene.render.resolution_x=1440;scene.render.resolution_y=1080;scene.render.resolution_percentage=100
    scene.render.filepath=str(ROOT.parents[1]/'reports/academy/props-preview.png');bpy.ops.render.render(write_still=True)
