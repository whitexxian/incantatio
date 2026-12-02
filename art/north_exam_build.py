"""L2 true north portal and grounded gallery ramp. Metres, Blender Z up.
Owns only north_exam_* sources, two named GLBs and north-exam-* reports.
Run Blender -b --factory-startup --python art/north_exam_build.py.
"""
import sys, math, json, ast
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import bpy, bmesh
from mathutils import Vector
from common import ROOT, reset, finish, curve

# Reuse only declarations: importing the module would rebuild the entire kit.
kit = ast.parse((ROOT/'art/build_academy_modules.py').read_text(encoding='utf8'))
names = {'box','cyl','rod','prism','window','portal_spandrel'}
exec(compile(ast.Module(body=[n for n in kit.body if isinstance(n,ast.FunctionDef) and n.name in names], type_ignores=[]), '<verified architectural helpers>', 'exec'))
_prism_base=prism
def prism(*args,**kwargs):
    ob=_prism_base(*args,**kwargs)
    # Each face needs two independent UV axes. The sample's front projection
    # degenerates on horizontal/side returns, breaking exported normal tangents.
    uv=ob.data.uv_layers.active
    for p in ob.data.polygons:
        axis=max(range(3),key=lambda i:abs(p.normal[i]))
        axes=[i for i in range(3) if i!=axis]
        for index in p.loop_indices:
            v=ob.data.vertices[ob.data.loops[index].vertex_index].co
            uv.data[index].uv=(v[axes[0]]*.4,v[axes[1]]*.4)
    return ob
REPORT=ROOT/'reports/academy'
REPORT.mkdir(parents=True,exist_ok=True)
CX=10.3125; BASE=.5375; SPRING=BASE+1.78; RAD=.9
MANIFEST={'units':'m','coordinates':'Blender(x,y,z) -> Godot(x,z,-y)','sources':['architecture.blend','furniture.blend','props.blend'],'assets':{}}

def empty(name,loc=(0,0,0),parent=None):
    ob=bpy.data.objects.new(name,None);bpy.context.collection.objects.link(ob);ob.location=loc;ob.parent=parent;return ob

def parent_world(ob,parent):
    world=ob.matrix_world.copy();ob.parent=parent;ob.matrix_world=world

def initialize():
    reset()
    with bpy.data.libraries.load(str(ROOT/'art/architecture.blend'),link=False) as (src,dst):dst.materials=src.materials
    scene=bpy.context.scene;scene.unit_settings.system='METRIC';scene.unit_settings.scale_length=1

def panel_span(a,b):
    if b-a<.06:return
    box('Wainscot_Back',((a+b)/2,-.23,.49),(b-a,.10,.94),'wood_dark',.01)
    count=max(1,round((b-a)/.75));step=(b-a)/count
    for i in range(count):
        x=a+(i+.5)*step
        box('Wainscot_Recess',(x,-.29,.5),(step-.09,.06,.70),'wood',.012)
        for z in [.15,.85]:box('Wainscot_Rail',(x,-.33,z),(step-.09,.035,.035),'wood_light',.005)
        for dx in [-step/2+.045,step/2-.045]:box('Wainscot_Stile',(x+dx,-.33,.5),(.025,.035,.70),'wood_light',.005)
    box('Wainscot_Cap',((a+b)/2,-.28,1.02),(b-a,.22,.12),'wood_light',.015)
    box('Wall_Base',((a+b)/2,-.24,.065),(b-a,.30,.13),'stone_dark',.012)

def arch_ring(name,cx,y,r1,r2,spring,depth,material,segments=24):
    for i in range(segments):
        a=i*math.pi/segments+.004;b=(i+1)*math.pi/segments-.004
        prism(name,[(cx+r1*math.cos(a),spring+r1*math.sin(a)),(cx+r2*math.cos(a),spring+r2*math.sin(a)),(cx+r2*math.cos(b),spring+r2*math.sin(b)),(cx+r1*math.cos(b),spring+r1*math.sin(b))],y,depth,material,.006)

def door_leaf(sign,root):
    hinge_x=CX+sign*.880
    hinge=empty('DoorLeafL' if sign<0 else 'DoorLeafR',(hinge_x,.035,BASE),root)
    hinge['role']='door_hinge';hinge['godot_open_rotation_y_degrees']=110 if sign<0 else -110
    before=set(bpy.context.scene.objects)
    # Half disks clipped at center seam, with lower rectangular portions.
    if sign<0:
        poly=[(CX-.878,BASE+.012),(CX-.008,BASE+.012),(CX-.008,SPRING+.878)]+[(CX+.878*math.cos(a),SPRING+.878*math.sin(a)) for a in [math.pi/2+i*math.pi/48 for i in range(1,25)]]
    else:
        poly=[(CX+.008,BASE+.012),(CX+.878,BASE+.012),(CX+.878,SPRING)]+[(CX+.878*math.cos(a),SPRING+.878*math.sin(a)) for a in [i*math.pi/48 for i in range(1,25)]]
    prism('Door_WalnutArchedSlab',poly,.025,.10,'wood_dark',.009)
    mid=CX+sign*.443
    for x in [CX+sign*.045,CX+sign*.837]:box('Door_CarvedStile',(x,-.046,BASE+.91),(.072,.052,1.78),'wood_light',.008)
    for z in [BASE+.095,BASE+.88,SPRING-.045]:box('Door_CrossRail',(mid,-.055,z),(.81,.062,.085),'wood_light',.009)
    for z,h in [(BASE+.47,.59),(BASE+1.29,.64)]:
        box('Door_RecessedWalnutPanel',(mid,-.041,z),(.62,.026,h),'wood',.014)
        for sx in [-1,1]:box('Door_PanelCarvedEdge',(mid+sx*.307,-.064,z),(.026,.022,h),'wood_light',.004)
        for sz in [-1,1]:box('Door_PanelCarvedEdge',(mid,-.064,z+sz*h/2),(.62,.022,.026),'wood_light',.004)
    # Each leaf owns half the arched carved rim.
    start,end=(math.pi/2,math.pi) if sign<0 else (0,math.pi/2)
    for i in range(12):
        a=start+(end-start)*i/12;b=start+(end-start)*(i+1)/12
        prism('Door_CarvedArchRim',[(CX+.775*math.cos(a),SPRING+.775*math.sin(a)),(CX+.858*math.cos(a),SPRING+.858*math.sin(a)),(CX+.858*math.cos(b),SPRING+.858*math.sin(b)),(CX+.775*math.cos(b),SPRING+.775*math.sin(b))],-.045,.044,'wood_light',.004)
    box('Door_CenterStile',(CX+sign*.032,-.065,BASE+1.24),(.045,.04,2.43),'wood_light',.006)
    # A small bronze open-book escutcheon identifies a library entrance.
    for s in [-1,1]:
        ob=box('Door_BookEscutcheon',(mid+s*.088,-.080,BASE+1.42),(.16,.025,.22),'brass',.012);ob.rotation_euler.y=s*.13
    rod('Door_PullHandle',(CX+sign*.14,-.145,BASE+.91),(CX+sign*.14,-.145,BASE+1.15),.022,'brass')
    for z in [BASE+.38,BASE+1.43]:
        box('Door_HingeStrap',(CX+sign*.64,-.081,z),(.38,.035,.065),'brass',.009)
        cyl('Door_HingePin',(hinge_x,-.005,z),.035,.19,'brass',20)
    bpy.context.view_layer.update()
    for ob in set(bpy.context.scene.objects)-before:parent_world(ob,hinge)
    return hinge

def build_wall():
    initialize();root=empty('NorthExamWall12');root['role']='north_wall';root['door_opening_width']=1.8
    openings=[(2.4-.73,2.4+.73,'window'),(5.4-.73,5.4+.73,'window'),(CX-.9,CX+.9,'door')]
    cursor=0
    for a,b,kind in openings:
        box('North_MasonryPier',((cursor+a)/2,0,1.675),(a-cursor,.38,3.35),'stone',.012)
        if kind=='window':
            box('North_UnderWindow',((a+b)/2,0,.62),(b-a,.38,1.24),'stone',.015)
            window((a+b)/2,0)
        else:
            box('Door_SupportBelowThreshold',(CX,0,BASE/2),(1.8,.38,BASE),'stone_dark',.008)
            portal_spandrel('Door_TrueArchSpandrel',CX,0,1.8,SPRING,3.35,.38)
        cursor=b
    box('North_EndPier',((cursor+12)/2,0,1.675),(12-cursor,.38,3.35),'stone',.012)
    for ob in bpy.context.scene.objects:
        if ob.name.startswith('Window_ArchSpandrel'):
            for v in ob.data.vertices:
                if abs(v.co.z-3.45)<.001:v.co.z=3.35
    panel_span(0,CX-RAD-.12);panel_span(CX+RAD+.12,12)
    box('North_Cornice',(6,0,3.40),(12,.53,.10),'stone_light',.018)
    box('North_TimberBeam',(6,-.25,3.29),(12,.13,.12),'wood_dark',.014)
    for x in [.20,3.9,7.22,11.80]:
        box('North_Pilaster',(x,-.20,1.66),(.24,.27,3.32),'stone',.012)
        box('North_PilasterCapital',(x,-.26,3.29),(.38,.37,.18),'stone_light',.014)
        box('North_PilasterBase',(x,-.25,.17),(.34,.38,.34),'stone_light',.012)
    for sign in [-1,1]:
        for row in range(5):
            box('Door_StoneJamb',(CX+sign*1.005,-.12,BASE+(row+.5)*1.78/5),(.21,.49,1.78/5-.012),'stone_light',.012)
        box('Door_JambBase',(CX+sign*1.02,-.13,BASE+.12),(.29,.53,.24),'stone_dark',.015)
        box('Door_SpringCapital',(CX+sign*1.00,-.13,SPRING),(.30,.53,.10),'stone_light',.012)
    arch_ring('Door_RadialCutStone',CX,-.12,.9,1.08,SPRING,.49,'stone_light',17)
    box('Door_Threshold',(CX,-.02,BASE-.035),(1.80,.66,.07),'stone_light',.009)
    box('Door_ThresholdInlay',(CX,-.296,BASE+.001),(1.70,.020,.004),'brass',.002)
    for sign in [-1,1]:box('Door_FrameWalnutLiner',(CX+sign*.908,-.005,BASE+.89),(.032,.27,1.78),'wood',.005)
    left=door_leaf(-1,root);right=door_leaf(1,root)
    bpy.context.view_layer.update()
    for ob in list(bpy.context.scene.objects):
        if ob!=root and ob.parent is None:parent_world(ob,root)
    root['door_threshold_height']=BASE;root['door_center_x']=CX
    return root,left,right

def ramp_wedge(name,a,b,width,material,base=-.12,offset=0):
    # Section in (Y,Z), extruded across X; actual top follows the gameplay plane.
    za=BASE*(1-a/1.5)+offset;zb=BASE*(1-b/1.5)+offset
    poly=[(a,base),(b,base),(b,zb),(a,za)]
    ob=prism(name,poly,0,width,material,.006)
    # prism x->ramp Y, prism y->ramp X.
    for v in ob.data.vertices:v.co.x,v.co.y=v.co.y,v.co.x
    bm=bmesh.new();bm.from_mesh(ob.data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(ob.data);bm.free();return ob

def build_ramp():
    initialize();root=empty('GalleryRamp');root['rise']=BASE;root['run']=1.5;root['width']=1.8
    ramp_wedge('Ramp_SolidMasonry',0,1.5,1.8,'stone')
    for y in [.25,.5,.75,1,1.25]:
        z=BASE*(1-y/1.5)+.001
        rod('Ramp_QuietStoneJoint',(-.79,y,z),(.79,y,z),.003,'stone_dark')
    for x in [-.85,.85]:
        edge=prism('Ramp_StoneCurb',[(0,BASE),(1.5,0),(1.5,.065),(0,BASE+.065)],0,.10,'stone_light',.006)
        for v in edge.data.vertices:v.co.x,v.co.y=v.co.y,v.co.x
        bm=bmesh.new();bm.from_mesh(edge.data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(edge.data);bm.free();edge.location.x=x
        for y in [.12,.76,1.40]:
            z=BASE*(1-y/1.5)
            cyl('Ramp_BronzePost',(x,y,z+.28),.027,.45,'brass',16)
            cyl('Ramp_PostCap',(x,y,z+.52),.040,.035,'brass',16)
        rod('Ramp_LowHandrail',(x,.10,BASE*(1-.1/1.5)+.52),(x,1.42,BASE*(1-1.42/1.5)+.52),.027,'brass')
    bpy.context.view_layer.update()
    for ob in list(bpy.context.scene.objects):
        if ob!=root and ob.parent is None:parent_world(ob,root)
    return root

def build_stage():
    initialize();root=empty('StageShellL2');root['role']='solid_l2_platform';root['floor_height']=BASE
    xa,xb=8.25,12.;front=-4.923076923
    box('Stage_SolidFoundation',((xa+xb+.03)/2,(front+.03)/2,.24875),(xb-xa-.03,-front-.03,.4975),'stone_dark',.015)
    # Two offset large ashlar courses. Thin mortar reveals a coherent grounded
    # facade; no repeating half-metre caps interrupt the platform silhouette.
    for row in range(2):
        z=.125+row*.242
        span=-front;step=span/4
        cuts=[front,0]+[front+i*step+(.5*step if row%2 else 0) for i in range(1,4)]
        cuts=sorted(v for v in cuts if front<=v<=0)
        for a,b in zip(cuts,cuts[1:]):box('Stage_WestAshlar',(xa+.024,(a+b)/2,z),(.048,b-a-.008,.234),'stone',.004)
        step=(xb-xa)/3
        cuts=[xa,xb]+[xa+i*step+(.5*step if row%2 else 0) for i in range(1,3)]
        cuts=sorted(v for v in cuts if xa<=v<=xb)
        for a,b in zip(cuts,cuts[1:]):box('Stage_SouthAshlar',((a+b)/2,front+.024,z),(b-a-.008,.048,.234),'stone',.004)
    # One solid L polygon, not segmented blocks or two overlapping top plates.
    poly=[(xa,front),(xb,front),(xb,front+.10),(xa+.10,front+.10),(xa+.10,0),(xa,0)]
    n=len(poly);verts=[(x,y,z) for z in [.46,.5405] for x,y in poly]
    faces=[tuple(reversed(range(n))),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    mesh=bpy.data.meshes.new('Stage_ContinuousLCoping');mesh.from_pydata(verts,[],faces);mesh.update()
    bm=bmesh.new();bm.from_mesh(mesh);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(mesh);bm.free()
    uv=mesh.uv_layers.new(name='StoneUV')
    for p in mesh.polygons:
        axis=max(range(3),key=lambda i:abs(p.normal[i]));axes=[i for i in range(3) if i!=axis]
        for j in p.loop_indices:
            v=mesh.vertices[mesh.loops[j].vertex_index].co;uv.data[j].uv=(v[axes[0]]*.4,v[axes[1]]*.4)
    ob=bpy.data.objects.new('Stage_ContinuousLCoping',mesh);bpy.context.collection.objects.link(ob);finish(ob,ob.name,'stone_light',.006)
    bpy.context.view_layer.update()
    for ob in list(bpy.context.scene.objects):
        if ob!=root and ob.parent is None:parent_world(ob,root)
    return root

def descendants(root):return [root]+list(root.children_recursive)

def export_asset(root,source,filename):
    bpy.context.view_layer.update()
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art'/source))
    objects=[ob for ob in descendants(root) if ob.type in ['MESH','CURVE']]
    bpy.ops.object.select_all(action='DESELECT')
    for ob in objects:ob.select_set(True)
    bpy.context.view_layer.objects.active=objects[0];bpy.ops.object.convert(target='MESH')
    groups={}
    for ob in descendants(root):
        if ob.type=='MESH':groups.setdefault((ob.parent.name,ob.data.materials[0].name),[]).append(ob)
    for (parent,material),obs in groups.items():
        bpy.ops.object.select_all(action='DESELECT')
        for ob in obs:ob.select_set(True)
        bpy.context.view_layer.objects.active=obs[0]
        if len(obs)>1:bpy.ops.object.join()
        ob=bpy.context.object;ob.name=parent+'_'+material
    bpy.ops.object.select_all(action='DESELECT')
    for ob in descendants(root):ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(ROOT/'assets/models'/filename),export_format='GLB',use_selection=True,export_apply=True,export_yup=True,export_extras=True)
    bpy.context.view_layer.update();vertices=[];triangles=0
    for ob in descendants(root):
        if ob.type!='MESH':continue
        ev=ob.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();vertices += [ob.matrix_world@v.co for v in me.vertices];me.calc_loop_triangles();triangles+=len(me.loop_triangles);ev.to_mesh_clear()
    MANIFEST['assets'][root.name]={'glb':filename,'source':source,'mesh_count':len(groups),'triangles':triangles,'bounds_blender':{'min':[min(v[i] for v in vertices) for i in range(3)],'max':[max(v[i] for v in vertices) for i in range(3)]}}

def render(name,position,target,ortho,res=(1600,700)):
    scene=bpy.context.scene
    for ob in list(scene.objects):
        if ob.type in ['CAMERA','LIGHT']:bpy.data.objects.remove(ob,do_unlink=True)
    cam_data=bpy.data.cameras.new('ReviewCamera');cam=bpy.data.objects.new('ReviewCamera',cam_data);scene.collection.objects.link(cam);cam.location=position;cam.rotation_euler=(Vector(target)-cam.location).to_track_quat('-Z','Y').to_euler();cam_data.type='ORTHO';cam_data.ortho_scale=ortho;scene.camera=cam
    for location,energy,size,color in [((3,-5,8),1800,7,(1,.84,.69)),((11,-2,5),950,5,(.70,.80,1)),((6,4,7),1300,6,(.62,.75,1))]:
        data=bpy.data.lights.new('ReviewArea','AREA');data.energy=energy;data.shape='DISK';data.size=size;data.color=color
        light=bpy.data.objects.new('ReviewArea',data);scene.collection.objects.link(light);light.location=location;light.rotation_euler=(Vector(target)-light.location).to_track_quat('-Z','Y').to_euler()
    scene.render.engine='CYCLES';scene.cycles.samples=24;scene.cycles.use_denoising=True
    scene.world.color=(.13,.13,.13);scene.render.resolution_x,scene.render.resolution_y=res;scene.render.resolution_percentage=100
    scene.view_settings.view_transform='AgX';scene.render.image_settings.file_format='PNG';scene.render.image_settings.color_mode='RGBA';scene.render.film_transparent=True;scene.render.filepath=str(REPORT/name);bpy.ops.render.render(write_still=True)

if __name__=='__main__':
    if '--stage-only' in sys.argv:
        previous=ROOT/'art/north_exam_manifest.json'
        if previous.exists():MANIFEST=json.loads(previous.read_text(encoding='utf8'))
        root=build_stage();export_asset(root,'north_exam_stage.blend','north_exam_stage.glb')
        render('north-exam-stage.png',(3,-11,6),(10,-2.5,.3),7.3,(1200,850))
        MANIFEST['contract']['stage']={'root':'StageShellL2','x':[8.25,12],'godot_z':[0,4.923076923],'base_top':.4975,'coping_top':.5405,'coping_width':.10,'gameplay_height':BASE}
        previous.write_text(json.dumps(MANIFEST,indent=2),encoding='utf8')
        print('NORTH_EXAM_STAGE_COMPLETE')
        sys.exit(0)
    wall,l,r=build_wall();export_asset(wall,'north_exam_wall.blend','north_exam_wall.glb')
    render('north-exam-wall-closed.png',(6,-18,8),(6,0,1.7),13.4)
    l.rotation_euler.z=math.radians(110);r.rotation_euler.z=math.radians(-110)
    render('north-exam-door-open.png',(CX-2,-8,4.5),(CX,0,1.85),4.0,(1000,1000))
    root=build_ramp();export_asset(root,'north_exam_gallery_ramp.blend','gallery_ramp.glb')
    render('north-exam-gallery-ramp.png',(3,-4,3),(0,.7,.3),3.3,(1000,800))
    root=build_stage();export_asset(root,'north_exam_stage.blend','north_exam_stage.glb')
    render('north-exam-stage.png',(3,-11,6),(10,-2.5,.3),7.3,(1200,850))
    MANIFEST['contract']={'wall_width':12,'wall_height':3.45,'door_center_x':CX,'door_clear_width':1.8,'door_threshold':BASE,'door_spring':SPRING,'door_arch_top':SPRING+RAD,'hinges':['DoorLeafL','DoorLeafR'],'ramp_ground_height_godot':'0.5375 * (1 + local_z / 1.5), local_z in [-1.5, 0]','ramp_clear_width':1.6}
    MANIFEST['contract']['stage']={'root':'StageShellL2','x':[8.25,12],'godot_z':[0,4.923076923],'base_top':.4975,'coping_top':.5405,'coping_width':.10,'gameplay_height':BASE}
    (ROOT/'art/north_exam_manifest.json').write_text(json.dumps(MANIFEST,indent=2),encoding='utf8')
    print('NORTH_EXAM_BUILD_COMPLETE',json.dumps(MANIFEST))
