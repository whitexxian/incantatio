"""Split the authored entrance arch from fixed piers for localized cutaway occlusion."""
import bpy,json
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
bpy.ops.wm.open_mainfile(filepath=str(ROOT/'art/academy_modules.blend'))
root=bpy.data.objects['Entrance'];keep={root,*root.children_recursive}
for ob in list(bpy.context.scene.objects):
 if ob not in keep:bpy.data.objects.remove(ob,do_unlink=True)
root.location=(0,0,0);root.rotation_euler=(0,0,0);root.scale=(1,1,1)
for ob in root.children_recursive:
 if ob.type in ['MESH','CURVE']:
  ob['entrance_part']='UpperOccluder' if any(x in ob.name for x in ['GreatArch','MasonrySpandrel','Crown']) else 'Floor' if 'Floor' in ob.name else 'FixedPier'
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art/entrance_occlusion.blend'))
bpy.ops.object.select_all(action='DESELECT')
for ob in root.children_recursive:
 if ob.type in ['MESH','CURVE']:ob.select_set(True)
bpy.context.view_layer.objects.active=next(o for o in root.children_recursive if o.type=='MESH')
bpy.ops.object.convert(target='MESH');groups={}
for ob in root.children_recursive:
 if ob.type=='MESH':groups.setdefault((ob['entrance_part'],ob.data.materials[0].name),[]).append(ob)
for (part,mat),objects in groups.items():
 bpy.ops.object.select_all(action='DESELECT')
 for ob in objects:ob.select_set(True)
 bpy.context.view_layer.objects.active=objects[0]
 if len(objects)>1:bpy.ops.object.join()
 bpy.context.object.name='Entrance_'+part+'_'+mat
 bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=str(ROOT/'assets/modules/modules/Entrance.glb'),export_format='GLB',use_selection=True,export_apply=True,export_yup=True)
(ROOT/'art/entrance_occlusion_manifest.json').write_text(json.dumps({'source':'art/academy_modules.blend/Entrance','editable':'art/entrance_occlusion.blend','output':'assets/modules/modules/Entrance.glb','groups':list(part+':'+mat for part,mat in groups),'geometry_change':False},indent=2),encoding='utf-8')
print('ENTRANCE_PARTS_EXPORTED',len(groups))
