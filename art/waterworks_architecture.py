"""Old waterworks architecture, metres. Godot coordinates authored via (x,-z,y).
No academy stained glass. Real masonry courses, arched clerestory, iron glazing,
retaining buttresses and slated cornices. Original gameplay footprints unchanged.
"""
import bpy,math,json,sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from common import ROOT,reset,box,finish
reset()
with bpy.data.libraries.load(str(ROOT/'art/architecture.blend'),link=False) as (a,b):b.materials=a.materials
for name,color,rough,metal in [('pump_stone',(.23,.28,.29,1),.90,0),('pump_cut',(.37,.43,.43,1),.82,0),('pump_iron',(.075,.105,.12,1),.43,.75),('pump_slate',(.075,.13,.15,1),.85,0),('pump_glass',(.055,.16,.19,1),.28,.12)]:
 m=bpy.data.materials.new(name);m.use_nodes=True;m.diffuse_color=color
 p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=color;p.inputs['Roughness'].default_value=rough;p.inputs['Metallic'].default_value=metal
 if name.startswith('pump_') and name not in ['pump_iron','pump_glass']:
  old=bpy.data.materials.get('stone');images=[n.image for n in old.node_tree.nodes if n.type=='TEX_IMAGE' and n.image and 'normal' in n.image.name] if old else []
  if images:
   t=m.node_tree.nodes.new('ShaderNodeTexImage');t.image=images[0];nm=m.node_tree.nodes.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.35;m.node_tree.links.new(t.outputs['Color'],nm.inputs['Color']);m.node_tree.links.new(nm.outputs['Normal'],p.inputs['Normal'])
roots=[];active=None

def root(name):
 global active
 active=bpy.data.objects.new(name,None);bpy.context.collection.objects.link(active);roots.append(active);return active

def gbox(name,pos,size,mat='pump_stone',bevel=.015):
 o=box(name,(pos[0],-pos[2],pos[1]),(size[0],size[2],size[1]),mat,bevel);o.parent=active
 if active.name=='PumpRoomShell':o['render_layer']='NorthWall' if pos[2]<.5 else 'WestWall' if pos[0]<1 else 'EastWall' if pos[0]>15 else 'RoofRib'
 return o

def span(a,b,y,z,depth=.44):
 if b-a<.025:return
 gbox('Masonry',((a+b)/2,y,z),(b-a-.012,.287,depth))

def arch(cx,spring,r,z=0):
 for i in range(14):
  a=i*math.pi/14+.007;b=(i+1)*math.pi/14-.007;outer=r+.22
  points=[(cx+rad*math.cos(t),spring+rad*math.sin(t)) for rad,t in [(r,a),(outer,a),(outer,b),(r,b)]]
  verts=[(x,-(z+dep),y) for dep in [-.29,.02] for x,y in points];faces=[(3,2,1,0),(4,5,6,7)]+[(j,(j+1)%4,(j+1)%4+4,j+4) for j in range(4)]
  mesh=bpy.data.meshes.new('Voussoir');mesh.from_pydata(verts,[],faces);mesh.update();o=bpy.data.objects.new('ArchStone',mesh);bpy.context.collection.objects.link(o);finish(o,'ArchStone','pump_cut',.008);o.parent=active;o['render_layer']='NorthWall'
 for x in [cx-r-.11,cx+r+.11]:gbox('ArchJamb',(x,(1.65+spring)/2,z-.14),(.22,spring-1.65,.34),'pump_cut')
 gbox('DeepSill',(cx,1.64,z-.20),(r*2+.52,.13,.65),'pump_cut')
 # Opaque dark glazing in an actual opening, not painted-on academy windows.
 gbox('IronGlazing',(cx,2.26,z+.07),(r*2-.04,1.22,.035),'pump_glass',0)
 for x in [cx-r*.56,cx,cx+r*.56]:gbox('Mullion',(x,2.26,z-.05),(.035,1.2,.055),'pump_iron',.004)
 gbox('Transom',(cx,2.20,z-.05),(r*2,.035,.055),'pump_iron',.004)

root('PumpRoomShell')
windows=[3.25,8,12.75]
for row in range(12):
 low=row*.30;hi=low+.30;intervals=[(0,16)]
 if hi>1.65 and low<3.25:
  for cx in windows:
   nxt=[]
   for a,b in intervals:
    if b<=cx-.72 or a>=cx+.72:nxt.append((a,b))
    else:
     if a<cx-.72:nxt.append((a,cx-.72))
     if b>cx+.72:nxt.append((cx+.72,b))
   intervals=nxt
 for a,b in intervals:
  x=a
  while x<b-.02:
   end=min(b,x+(.45 if row%2 and x==a else .9));span(x,end,low+.15,0);x=end
for cx in windows:arch(cx,2.60,.65)
for x in [0,5.5,10.5,16]:
 gbox('PierShaft',(x,1.75,-.14),(.44,3.50,.64))
 gbox('PierFoot',(x,.17,-.17),(.67,.34,.82),'pump_cut')
 gbox('PierCapital',(x,3.47,-.17),(.64,.22,.80),'pump_cut')
for x in [0,16]:
 for row in range(11):
  height=row*.30+.15;z=0.0
  while z<6.5:
   end=min(6.5,z+.9)
   if z<2.7 or row<2:gbox('SideCourses',(x,height,(z+end)/2),(.44,.287,end-z-.012))
   z=end
 for z in [3.0,5.9]:gbox('CutawayCap',(x,.665,z),(.57,.13,2.95),'pump_cut')
gbox('NorthCornice',(8,3.65,0),(16.6,.20,.72),'pump_cut')
gbox('NorthRoofEdge',(8,3.83,.05),(16.8,.19,.94),'pump_slate')
# Open roof trusses carry the masonry bays; no solid roof hides gameplay.
for x in [5.5,10.5]:
 gbox('RoofRib',(x,3.38,1.25),(.15,.20,2.5),'pump_iron')

root('PumpWall4')
for row in range(11):
 x=-2.0
 while x<2-.02:
  end=min(2,x+(.45 if row%2 and x==-2 else .9));span(x,end,row*.3+.15,0);x=end
gbox('Coping',(0,3.36,0),(4.08,.15,.63),'pump_cut')
root('PumpCutWall4')
for row in range(2):
 for i in range(5):span(-2+i*.8,-2+(i+1)*.8,row*.3+.15,0)
gbox('Coping',(0,.665,0),(4.08,.13,.63),'pump_cut')
root('PumpButtress')
gbox('Foundation',(0,.16,0),(.96,.32,1.15),'pump_cut')
gbox('LowerPier',(0,.86,0),(.67,1.40,.91))
gbox('Shoulder',(0,1.62,.10),(.75,.18,.94),'pump_cut')
gbox('UpperPier',(0,2.44,.20),(.46,1.50,.50))
gbox('WeatherCap',(0,3.23,.20),(.64,.15,.72),'pump_slate')
root('PumpEave4')
gbox('Frieze',(0,0,0),(4,.18,.60),'pump_cut')
for i in range(8):
 o=gbox('SlateCourse',(-1.75+i*.5,.16,.10),(.48,.12,1.04),'pump_slate',.008);o.rotation_euler.x=.12
for x in [-1.5,-.5,.5,1.5]:gbox('Corbel',(x,-.22,.03),(.15,.32,.44),'pump_cut')
# Preserve editable individual stones, then batch evaluated meshes by module/material.
scene=bpy.context.scene;scene.unit_settings.system='METRIC';scene.unit_settings.scale_length=1
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art/waterworks_architecture.blend'))
bpy.ops.object.select_all(action='SELECT');bpy.context.view_layer.objects.active=next(o for o in scene.objects if o.type=='MESH');bpy.ops.object.convert(target='MESH')
groups={}
for o in list(scene.objects):
 if o.type=='MESH':groups.setdefault((o.parent.name,o.get('render_layer','Architecture'),o.data.materials[0].name),[]).append(o)
for (name,role,mat),objects in groups.items():
 bpy.ops.object.select_all(action='DESELECT')
 for o in objects:o.select_set(True)
 bpy.context.view_layer.objects.active=objects[0]
 if len(objects)>1:bpy.ops.object.join()
 bpy.context.object.name=name+'_'+role+'_'+mat;bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.export_scene.gltf(filepath=str(ROOT/'assets/models/waterworks_architecture.glb'),export_format='GLB',export_apply=True,export_yup=True)
(ROOT/'art/waterworks_architecture_manifest.json').write_text(json.dumps({'units':'m','source':__file__,'modules':[r.name for r in roots],'materials':'original source normal map + new cool stone/iron/slate PBR; no AI imagery','collision_change':False},indent=2),encoding='utf-8')
print('WATERWORKS_ARCHITECTURE_EXPORTED',len(roots),len(groups))
