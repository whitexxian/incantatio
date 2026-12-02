"""Godot exported layout -> editable Blender assembly -> independent geometry render.
Run Blender -b --factory-startup -P art/render_rooms.py -- l1 l2 l3.
"""
import bpy,sys,json,struct
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT.parents[1]/'reports/academy/blender'
OUT.mkdir(parents=True,exist_ok=True)
ids=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else ['l1','l2','l3']
def blender_compatible(path):
 # Godot4.7 writes KHR_node_visibility; Blender4.5 does not implement it.
 # Prune hidden scene branches, preserving all visible geometry/material data.
 raw=path.read_bytes();size=struct.unpack_from('<I',raw,12)[0]
 data=json.loads(raw[20:20+size]);tail=raw[20+size:]
 hidden={i for i,n in enumerate(data['nodes']) if n.get('extensions',{}).get('KHR_node_visibility',{}).get('visible',True) is False}
 for node in data['nodes']:
  if 'children' in node:node['children']=[i for i in node['children'] if i not in hidden]
  node.get('extensions',{}).pop('KHR_node_visibility',None)
 for scene in data['scenes']:scene['nodes']=[i for i in scene['nodes'] if i not in hidden]
 for key in ['extensionsRequired','extensionsUsed']:
  data[key]=[x for x in data.get(key,[]) if x!='KHR_node_visibility']
 js=json.dumps(data,separators=(',',':')).encode();js+=b' '*((-len(js))%4)
 output=path.with_name(path.stem+'-blender.glb')
 output.write_bytes(struct.pack('<4sII',b'glTF',2,20+len(js)+len(tail))+struct.pack('<I4s',len(js),b'JSON')+js+tail)
 return output
for room in ids:
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 bpy.ops.import_scene.gltf(filepath=str(blender_compatible(ROOT/'art/rooms'/f'{room}-layout.glb')))
 scene=bpy.context.scene
 cameras=[o for o in scene.objects if o.type=='CAMERA']
 if not cameras:raise RuntimeError('No exported 55-degree camera '+room)
 scene.camera=cameras[0]
 scene.render.engine='CYCLES';scene.cycles.samples=24
 scene.render.resolution_x=1280;scene.render.resolution_y=720;scene.render.resolution_percentage=100
 world=bpy.data.worlds.new('AcademyAmbient_'+room);world.use_nodes=True
 background=world.node_tree.nodes.get('Background');background.inputs['Color'].default_value=(.12,.15,.22,1);background.inputs['Strength'].default_value=.35;scene.world=world
 scene.view_settings.view_transform='AgX'
 scene.render.image_settings.file_format='PNG';scene.render.filepath=str(OUT/(room+'.png'))
 bpy.ops.file.pack_all()
 bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art/rooms'/(room+'.blend')))
 bpy.ops.render.render(write_still=True)
 print('BLENDER_ROOM_REVIEW',room,'objects',len(scene.objects))
