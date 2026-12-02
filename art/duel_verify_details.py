"""Re-import exported duel GLB and measure evaluated geometry in Blender metres."""
import bpy,json
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(ROOT/'assets/models/duel_details.glb'))
deps=bpy.context.evaluated_depsgraph_get();result={}
names=['ObservationBench','AcademyPennant','GreenhouseBay','CultivationTrough','ReviewDrape','AssessorDais','PublicDirectory','PublicArmillary']
for name in names:
    root=bpy.data.objects.get(name)
    assert root is not None,name
    points=[];triangles=0
    for ob in root.children_recursive:
        if ob.type!='MESH':continue
        ev=ob.evaluated_get(deps);mesh=ev.to_mesh();mesh.calc_loop_triangles()
        points.extend(ob.matrix_world@v.co for v in mesh.vertices);triangles+=len(mesh.loop_triangles)
        ev.to_mesh_clear()
    lo=[min(v[i] for v in points) for i in range(3)];hi=[max(v[i] for v in points) for i in range(3)]
    size=[round(hi[i]-lo[i],4) for i in range(3)]
    result[name]={'size_xyz_blender_m':size,'triangles':triangles,'bounds':[lo,hi]}
    print('DUEL_REIMPORT',name,'SIZE',size,'TRIANGLES',triangles)
(ROOT.parents[1]/'reports/academy/duel-asset-verification.json').write_text(json.dumps(result,indent=2),encoding='utf-8')
