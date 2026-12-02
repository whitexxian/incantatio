"""Extract authored sample details as reusable semantic assets, never image plates.
Source props.blend stays editable; module source keeps all selected parts editable.
"""
import bpy,json
from pathlib import Path
from mathutils import Matrix,Vector
ROOT=Path(__file__).resolve().parents[1]
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
with bpy.data.libraries.load(str(ROOT/'art/props.blend'),link=False) as (src,dst):dst.objects=src.objects
source=[o for o in dst.objects if o is not None]
for ob in source:bpy.context.collection.objects.link(ob)
bpy.context.view_layer.update()
manifest={'schema':1,'source':'art/props.blend','method':'semantic extraction; original mesh/material/modifiers retained','modules':{}}
specs=[
 ('Chandelier',(.2,2.1,3.0),lambda n,o:n.startswith('Chandelier')),
 ('ReadingLamp',(-3.85,1.55,0),lambda n,o:n.startswith(('Reading lamp','Lamp turned','Shade ','Lamp finial'))),
 ('WallSconce',(-1.35,3.48,1.75),lambda n,o:n.startswith(('Pier sconce','Lantern ')) and o.matrix_world.translation.x<0),
 ('AlchemyKit',(3.65,2.6,.96),lambda n,o:n.startswith(('Potion ','Retort ','Copper retort'))),
 ('Planter',(-4.15,.1,0),lambda n,o:n.startswith(('Ceramic planter','Planter lip','Plant stem','Botanical leaf'))),
 ('StudyTrinkets',(-3,-1,.85),lambda n,o:n.startswith(('Closed study','Page block','Book upper','Ink pot','Parchment rolled')) and o.matrix_world.translation.x<0),
 ('WovenRug',(0,0,0),lambda n,o:n.startswith(('Woven teal','Rug woven','Woven compass','Rug fringe'))),
]
for name,origin,predicate in specs:
 root=bpy.data.objects.new(name,None);bpy.context.collection.objects.link(root)
 objects=[]
 for ob in source:
  if ob.type not in ['MESH','CURVE'] or not predicate(ob.name,ob):continue
  dup=ob.copy();dup.data=ob.data.copy();bpy.context.collection.objects.link(dup)
  dup.parent=root;dup.matrix_local=Matrix.Translation(-Vector(origin))@ob.matrix_world
  objects.append(dup)
 if not objects:raise RuntimeError('Empty semantic extraction '+name)
 manifest['modules'][name]={'source_objects':[o.name for o in source if o.type in ['MESH','CURVE'] and predicate(o.name,o)],'parts':len(objects),'anchor':origin}
for ob in source:bpy.data.objects.remove(ob,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art/academy_decor.blend'))
bpy.ops.object.select_all(action='SELECT')
bpy.context.view_layer.objects.active=next(o for o in bpy.context.scene.objects if o.type=='MESH')
bpy.ops.object.convert(target='MESH')
groups={}
for ob in list(bpy.context.scene.objects):
 if ob.type=='MESH':groups.setdefault((ob.parent.name,ob.data.materials[0].name),[]).append(ob)
for (name,material),objects in groups.items():
 bpy.ops.object.select_all(action='DESELECT')
 for ob in objects:ob.select_set(True)
 bpy.context.view_layer.objects.active=objects[0]
 if len(objects)>1:bpy.ops.object.join()
 bpy.context.object.name=name+'_'+material
bpy.ops.export_scene.gltf(filepath=str(ROOT/'assets/models/academy_decor.glb'),export_format='GLB',export_yup=True,export_apply=True)
(ROOT/'art/academy_decor_manifest.json').write_text(json.dumps(manifest,indent=2),encoding='utf8')
print('DECOR_MODULES',len(specs),len(groups))
