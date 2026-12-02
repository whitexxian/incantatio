"""Authored low coffers, metres/Z-up. Reuses packed sample materials verbatim.

Two identity roots at the ground origin, 0.5 x 0.5 x 0.225m. Editable source
keeps boards/posts/handles/latches separate; runtime joins per root/material.
Run with Blender 4.5: blender -b -P art/coffer_build.py
"""
import bpy, json
from pathlib import Path
from mathutils import Vector

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT.parents[1]/'reports/academy'
COLLECTION='LowCofferSource'
TARGET=(.5,.5,.225)

def box(name,position,size,material,bevel=.003):
    bpy.ops.mesh.primitive_cube_add(size=1,location=position)
    ob=bpy.context.object;ob.name=name;ob.dimensions=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    for old in list(ob.users_collection):old.objects.unlink(ob)
    bpy.data.collections[COLLECTION].objects.link(ob)
    ob.data.materials.append(bpy.data.materials[material])
    if bevel:
        mod=ob.modifiers.new('Crafted edge','BEVEL');mod.width=bevel;mod.segments=2
        ob.modifiers.new('Weighted normals','WEIGHTED_NORMAL')
    return ob

def handle(name,x,material):
    # A real U-shaped forged drop handle, inset into the .5m footprint.
    c=bpy.data.curves.new(name,'CURVE');c.dimensions='3D'
    c.bevel_depth=.005;c.bevel_resolution=2
    s=c.splines.new('POLY');s.points.add(5)
    points=[(x,-.062,.121),(x,-.062,.093),(x,-.048,.082),
            (x,.048,.082),(x,.062,.093),(x,.062,.121)]
    for p,co in zip(s.points,points):p.co=(*co,1)
    ob=bpy.data.objects.new(name,c);bpy.data.collections[COLLECTION].objects.link(ob)
    c.materials.append(bpy.data.materials[material])
    return ob

def measure(root):
    bpy.context.view_layer.update();deps=bpy.context.evaluated_depsgraph_get()
    points=[];triangles=0
    for ob in root.children_recursive:
        if ob.type not in ['MESH','CURVE']:continue
        ev=ob.evaluated_get(deps);mesh=ev.to_mesh();mesh.calc_loop_triangles()
        triangles+=len(mesh.loop_triangles)
        points.extend(ob.matrix_world@v.co for v in mesh.vertices);ev.to_mesh_clear()
    lo=[min(p[i] for p in points) for i in range(3)]
    hi=[max(p[i] for p in points) for i in range(3)]
    size=[hi[i]-lo[i] for i in range(3)]
    assert max(abs(size[i]-TARGET[i]) for i in range(3))<.00001,(root.name,size)
    assert abs(lo[2])<.00001,(root.name,lo)
    assert root.matrix_world==__import__('mathutils').Matrix.Identity(4)
    return {'bbox_min_blender_xyz':lo,'bbox_max_blender_xyz':hi,
            'size_blender_xyz':size,'size_godot_xyz':[size[0],size[2],size[1]],
            'triangles':triangles,'root_identity':True,'floor':0}

def build_coffer(name,iron=False):
    col=bpy.data.collections[COLLECTION];before=set(col.objects)
    body='academy_iron' if iron else 'wood'
    frame='academy_iron' if iron else 'wood_dark'
    top='academy_iron' if iron else 'wood_light'
    metal='academy_iron'
    # Grounded, wide base and recessed main volume. No rescaled tall-crate geometry.
    box('Grounded plinth',(0,0,.0125),(.480,.480,.025),frame,.004)
    box('Recessed solid body',(0,0,.103),(.426,.426,.154),body,.004)
    for side in [-1,1]:
        for z,h in [(.068,.065),(.136,.061)]:
            box('Two tier front back board',(0,side*.224,z),(.414,.026,h),body,.0025)
            box('Two tier side board',(side*.224,0,z),(.026,.414,h),body,.0025)
        # Broad structural corner posts remain readable on a low body.
        for other in [-1,1]:
            box('Thick corner post',(side*.215,other*.215,.104),(.050,.050,.164),top,.004)
        box('Handle mounting plate',(side*.239,0,.121),(.010,.164,.030),metal,.003)
        handle('Forged side carry handle',side*.244,metal)
    # Separate reveal / lifted cover. Three broad top panels and a raised lid frame.
    box('Lid dark reveal',(0,0,.181),(.482,.482,.022),frame,.003)
    if iron:
        box('Single folded iron lid',(0,0,.208),(.424,.424,.022),top,.0025)
        box('Pressed iron lid centre',(0,0,.217),(.302,.302,.009),top,.003)
    else:
        for x in [-.142,0,.142]:
            box('Broad lid plank',(x,0,.208),(.139,.424,.022),top,.0025)
    for side in [-1,1]:
        box('Raised lid side frame',(side*.232,0,.2115),(.036,.500,.027),frame,.004)
        box('Raised lid end frame',(0,side*.232,.2115),(.428,.036,.027),frame,.004)
        # Two substantial but restrained hinges. No dot/noise scatter.
        box('Lid hinge',(side*.143,.240,.180),(.047,.018,.054),metal,.003)
    box('Front hasp plate',(0,-.241,.153),(.053,.014,.066),metal,.003)
    box('Front raised clasp',(0,-.245,.123),(.037,.010,.035),'brass',.003)
    box('Lock key inset',(0,-.250+.002,.123),(.007,.004,.014),frame,.001)
    # Small protective L plates at corners; the wood remains the dominant material.
    for x in [-1,1]:
        for y in [-1,1]:
            box('Corner protector long',(x*.212,y*.238,.043),(.055,.014,.035),metal,.002)
            box('Corner protector short',(x*.238,y*.212,.043),(.014,.055,.035),metal,.002)
    root=bpy.data.objects.new(name,None);col.objects.link(root)
    root['semantic_kind']='arca';root['support_height_px']=18
    root['material_semantics']='ferrum' if iron else 'lignum'
    root['origin_contract']='identity root, floor 0, metres, editable low coffer'
    for ob in list(col.objects):
        if ob not in before and ob!=root:ob.parent=root
    return root

def build():
    # Collection ownership makes repeated build() safe in a live Blender session.
    old=bpy.data.collections.get(COLLECTION)
    if old:
        for ob in list(old.objects):bpy.data.objects.remove(ob,do_unlink=True)
    else:
        old=bpy.data.collections.new(COLLECTION);bpy.context.scene.collection.children.link(old)
    scene=bpy.context.scene;scene.unit_settings.system='METRIC';scene.unit_settings.scale_length=1
    assert scene.unit_settings.scale_length==1
    needed=['academy_iron','wood','wood_dark','wood_light','brass']
    with bpy.data.libraries.load(str(ROOT/'art/academy_props.blend'),link=False) as (src,dst):
        dst.materials=[n for n in needed if n not in bpy.data.materials]
    assert all(n in bpy.data.materials for n in needed)
    iron=bpy.data.materials['academy_iron']
    bsdf=next(n for n in iron.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
    assert bsdf.inputs['Metallic'].default_value>.7
    assert not any(n.type=='TEX_IMAGE' for n in iron.node_tree.nodes),'Iron must not inherit wood grain'
    roots=[build_coffer('WoodCoffer'),build_coffer('IronCoffer',True)]
    manifest={'source':'art/coffer_build.py','blend':'art/coffer_assets.blend',
              'glb':'assets/models/coffer_assets.glb','units':'metres',
              'material_source':'art/academy_props.blend; originals appended unchanged',
              'iron_metallic':float(bsdf.inputs['Metallic'].default_value),
              'iron_roughness':float(bsdf.inputs['Roughness'].default_value),
              'roots':{r.name:measure(r) for r in roots}}
    for root in roots:manifest['roots'][root.name]['editable_parts']=len(root.children)
    # Pack source images to make the editable file independent of machine paths.
    for image in bpy.data.images:
        if image.source=='FILE' and image.has_data and not image.packed_file:image.pack()
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art/coffer_assets.blend'))
    bpy.ops.object.select_all(action='DESELECT')
    objects=[o for r in roots for o in r.children_recursive if o.type in ['MESH','CURVE']]
    for ob in objects:ob.select_set(True)
    bpy.context.view_layer.objects.active=objects[0];bpy.ops.object.convert(target='MESH')
    groups={}
    for r in roots:
        for ob in r.children:groups.setdefault((r.name,ob.data.materials[0].name),[]).append(ob)
    for (owner,mat),objects in groups.items():
        bpy.ops.object.select_all(action='DESELECT')
        for ob in objects:ob.select_set(True)
        bpy.context.view_layer.objects.active=objects[0]
        if len(objects)>1:bpy.ops.object.join()
        bpy.context.object.name=owner+'__'+mat
    bpy.ops.object.select_all(action='DESELECT')
    for r in roots:
        r.select_set(True)
        for ob in r.children_recursive:ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(ROOT/'assets/models/coffer_assets.glb'),
        export_format='GLB',use_selection=True,export_apply=True,export_yup=True,export_extras=True)
    manifest['runtime_material_batches']=len(groups)
    # Round-trip the exported asset: measure actual decoded GLB instead of trusting export.
    bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
    bpy.ops.import_scene.gltf(filepath=str(ROOT/'assets/models/coffer_assets.glb'))
    manifest['roundtrip']={name:measure(bpy.data.objects[name]) for name in ['WoodCoffer','IronCoffer']}
    (ROOT/'art/coffer_manifest.json').write_text(json.dumps(manifest,indent=2),encoding='utf8')
    print('COFFER_ROUNDTRIP',json.dumps(manifest['roundtrip']))

if __name__=='__main__':
    # Fresh standalone invocation only clears default scene; build() remains idempotent.
    bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
    build()
