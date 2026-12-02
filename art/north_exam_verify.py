"""Reimport exported GLBs and verify actual evaluated geometry, not source metadata."""
import sys, math, json
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
import bpy
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[1]
results={}
def load(filename):
    bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
    bpy.ops.import_scene.gltf(filepath=str(ROOT/'assets/models'/filename))
    bpy.context.view_layer.update()
def ray(origin,direction,distance):
    hit,loc,normal,index,ob,matrix=bpy.context.scene.ray_cast(bpy.context.evaluated_depsgraph_get(),Vector(origin),Vector(direction),distance=distance)
    return {'hit':hit,'position':list(loc) if hit else None,'object':ob.name if hit else None}
load('north_exam_wall.glb')
root=bpy.data.objects['NorthExamWall12'];left=bpy.data.objects['DoorLeafL'];right=bpy.data.objects['DoorLeafR']
assert root.location.length<1e-6 and sum(abs(v) for v in root.rotation_euler)<1e-6 and (root.scale-Vector((1,1,1))).length<1e-6
results['wall_root_identity']=True
results['hinges_blender']={ob.name:list(ob.matrix_world.translation) for ob in [left,right]}
closed=ray((10.5,-1,1.4),(0,1,0),2);assert closed['hit'] and 'DoorLeaf' in closed['object'],closed;results['closed_leaf_hit']=closed
left.rotation_mode='XYZ';right.rotation_mode='XYZ'
left.rotation_euler.z=math.radians(110);right.rotation_euler.z=math.radians(-110);bpy.context.view_layer.update()
checks=[]
for x,z in [(9.7,1.0),(10.3125,1.0),(10.9,1.0),(9.7,2.4),(10.3125,3.1),(10.9,2.9)]:
    hit=ray((x,-.8,z),(0,1,0),1.5);assert not hit['hit'],(x,z,hit);checks.append({'x':x,'height':z,**hit})
results['open_aperture_rays']=checks
for key,pos in [('stone_above_arch',(10.3125,-.8,3.38)),('stone_below_threshold',(10.3125,-.8,.3)),('stone_beside_arch',(9.25,-.8,2.1))]:
    hit=ray(pos,(0,1,0),1.5);assert hit['hit'],key;results[key]=hit
load('gallery_ramp.glb');root=bpy.data.objects['GalleryRamp'];assert root.location.length<1e-6
samples=[]
for y in [0.02,.30,.73,1.22,1.48]:
    expected=.5375*(1-y/1.5)
    hit=ray((0,y,2),(0,0,-1),3);assert hit['hit']
    assert abs(hit['position'][2]-expected)<.002,(y,hit,expected)
    samples.append({'blender_y':y,'godot_z':-y,'expected_height':expected,'actual_height':hit['position'][2]})
results['ramp_height_samples']=samples
load('north_exam_stage.glb');root=bpy.data.objects['StageShellL2'];assert root.location.length<1e-6
stage=[]
for x,y,height in [(10,-2,.4975),(8.30,-2,.5405),(10,-4.873076923,.5405)]:
    hit=ray((x,y,2),(0,0,-1),3);assert hit['hit'] and abs(hit['position'][2]-height)<.001,(x,y,height,hit)
    stage.append({'x':x,'blender_y':y,'expected_height':height,'actual_height':hit['position'][2]})
for z in [.14,.37]:
    assert ray((7,-2,z),(1,0,0),2)['hit']
    assert ray((10,-6,z),(0,1,0),2)['hit']
results['stage_height_and_facade_samples']=stage
results['result']='PASS: reimported GLBs, identity root, separate hinges, true open aperture, filled arch shoulders, supported threshold and matched ramp slope.'
(ROOT/'reports/academy/north-exam-validation.json').write_text(json.dumps(results,indent=2),encoding='utf8')
print(json.dumps(results))
