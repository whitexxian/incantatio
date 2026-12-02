"""Export semantic GLBs from authored Blender sources without an engine-material roundtrip."""
import bpy,json
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sources={'modules':'academy_modules','props':'academy_props','furniture':'furniture','decor':'academy_decor'}
count=0
for bank,source in sources.items():
 bpy.ops.wm.open_mainfile(filepath=str(ROOT/'art'/(source+'.blend')))
 roots=[o for o in bpy.context.scene.objects if o.parent is None and o.type=='EMPTY']
 for root in roots:root.location=(0,0,0);root.rotation_euler=(0,0,0);root.scale=(1,1,1)
 bpy.ops.object.select_all(action='DESELECT')
 for ob in bpy.context.scene.objects:
  if ob.type in ['MESH','CURVE']:ob.select_set(True)
 bpy.context.view_layer.objects.active=next(o for o in bpy.context.scene.objects if o.type=='MESH')
 bpy.ops.object.convert(target='MESH')
 groups={}
 for ob in list(bpy.context.scene.objects):
  if ob.type!='MESH' or ob.parent is None:continue
  role=ob.get('render_layer','') if bank=='modules' else ''
  groups.setdefault((ob.parent.name,role,ob.data.materials[0].name),[]).append(ob)
 for (name,role,material),objects in groups.items():
  bpy.ops.object.select_all(action='DESELECT')
  for ob in objects:ob.select_set(True)
  bpy.context.view_layer.objects.active=objects[0]
  if len(objects)>1:bpy.ops.object.join()
  bpy.context.object.name=name+'_'+(role+'_' if role else '')+material
  bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 out=ROOT/'assets/modules'/bank;out.mkdir(parents=True,exist_ok=True)
 for root in roots:
  bpy.ops.object.select_all(action='DESELECT');root.select_set(True)
  for ob in root.children_recursive:ob.select_set(True)
  bpy.ops.export_scene.gltf(filepath=str(out/(root.name+'.glb')),export_format='GLB',use_selection=True,export_apply=True,export_yup=True)
  count+=1
print('AUTHORED_MODULES_EXPORTED',count)
