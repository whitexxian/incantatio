"""Read-only GLB reimport scale check for elemental room fixture placement."""
from pathlib import Path
import bpy,json
ROOT=Path(__file__).resolve().parents[1]
report={}
def bounds(objects):
    deps=bpy.context.evaluated_depsgraph_get();pts=[]
    for ob in objects:
        if ob.type!='MESH':continue
        ev=ob.evaluated_get(deps);mesh=ev.to_mesh()
        pts.extend([ob.matrix_world@v.co for v in mesh.vertices]);ev.to_mesh_clear()
    lo=[min(p[i] for p in pts) for i in range(3)];hi=[max(p[i] for p in pts) for i in range(3)]
    return {'min_xyz':lo,'max_xyz':hi,'size_xyz':[hi[i]-lo[i] for i in range(3)]}
for family,names in [('decor',['ReadingLamp','AlchemyKit','StudyTrinkets','WallSconce']),('furniture',['Desk_Study_B','Alchemy_Workbench','Teacher_Lectern'])]:
    for name in names:
        bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
        bpy.ops.import_scene.gltf(filepath=str(ROOT/'assets/modules'/family/(name+'.glb')))
        report[name]=bounds(bpy.context.scene.objects)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(ROOT/'assets/models/elemental_details.glb'))
for name in ['ThermalCabinet','ColdReceiver','CalibrationPanel','SuspensionRig','RopeToolRack','TrenchLiner']:
    root=next(o for o in bpy.context.scene.objects if o.name==name)
    report[name]=bounds(root.children_recursive)
out=ROOT.parents[1]/'reports/academy/elemental-proportions.json'
out.write_text(json.dumps(report,indent=2),encoding='utf8')
for name,data in report.items():print('ELEMENTAL_SCALE',name,','.join(f'{v:.3f}' for v in data['size_xyz']),'m')
