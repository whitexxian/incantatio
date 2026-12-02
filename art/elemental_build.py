"""Elemental laboratory fixtures, retained editable bpy source. Units=m, Z up.
Only elemental_* source and assets/models/elemental_details.glb are written.
Run Blender -b --factory-startup --python art/elemental_build.py.
Existing academy materials are linked from retained source, no AI textures.
"""
import sys, math, json, ast
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
import bpy, bmesh
from mathutils import Vector
from common import ROOT, reset, finish, torus, curve

# Use direct, UV-mapped mesh primitives without executing the kit's build body.
kit=ast.parse((ROOT/'art/build_academy_modules.py').read_text(encoding='utf8'))
exec(compile(ast.Module(body=[n for n in kit.body if isinstance(n,ast.FunctionDef) and n.name in {'box','cyl','rod'}],type_ignores=[]),'<academy modeling primitives>','exec'))

def material(name,color,metallic=0,roughness=.7):
    m=bpy.data.materials.new(name);m.use_nodes=True;m.diffuse_color=(*color,1)
    bs=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
    bs.inputs['Base Color'].default_value=(*color,1);bs.inputs['Metallic'].default_value=metallic;bs.inputs['Roughness'].default_value=roughness
    return m

def empty(name):
    ob=bpy.data.objects.new(name,None);bpy.context.collection.objects.link(ob);return ob

def stud(loc):
    return cyl('AntiqueBrass_Stud',loc,.025,.018,'brass',12)

def hoop_vertical(name,loc,radius=.18,tube=.018,material='brass'):
    return torus(name,loc,radius,tube,material,(math.pi/2,0,0))

def instrument_panel():
    box('ThermalShield_StoneBack',(0,.08,.93),(1.52,.20,1.86),'stone_dark',.035)
    box('ThermalShield_Cap',(0,.08,1.9),(1.64,.34,.13),'stone_light',.025)
    box('ThermalShield_Base',(0,0,.13),(1.7,.73,.26),'stone_dark',.04)
    for x in [-.61,.61]:
        box('Recess_Moulding',(x,-.055,.98),(.08,.14,1.51),'brass',.01)
    for z in [.28,1.7]:box('Recess_Moulding',(0,-.06,z),(1.27,.15,.075),'brass',.012)
    # A closed copper heat exchanger; no decorative flame duplicating live lucerna.
    cyl('HeatExchanger_LowerPot',(-.29,-.24,.72),.24,.58,'brass',32)
    cyl('HeatExchanger_Shoulder',(-.29,-.24,1.035),.24,.10,'brass',32,radius2=.08)
    cyl('HeatExchanger_Neck',(-.29,-.24,1.14),.07,.14,'brass_light',24)
    for z in [.49,.73,.97]:torus('HeatExchanger_Seam',(-.29,-.24,z),.245,.015,'brass_light')
    curve('ReturnPipe',[(-.29,-.24,1.21),(-.29,-.24,1.46),(-.12,-.24,1.58),(.42,-.24,1.58),(.54,-.24,1.44),(.54,-.24,.73)],.032,'brass')
    cyl('ReceivingVessel',(.50,-.25,.48),.15,.32,'glass_blue',24)
    cyl('ReceivingVessel_Lip',(.50,-.25,.65),.16,.025,'brass',24)
    hoop_vertical('ThermalDial',(.27,-.09,1.08),.19,.023)
    for i in range(9):
        a=math.pi*.17+i*math.pi*.08
        rod('ThermalDial_Tick',(.27+math.cos(a)*.15,-.105,1.08+math.sin(a)*.15),(.27+math.cos(a)*.175,-.105,1.08+math.sin(a)*.175),.006,'brass_light')
    rod('ThermalDial_Needle',(.27,-.115,1.08),(.39,-.115,1.17),.008,'brass_light')

def cold_receiver():
    box('CoolingCistern_Plinth',(0,0,.1),(1.55,.68,.20),'stone_dark',.035)
    box('CoolingCistern_Body',(0,0,.5),(1.36,.56,.70),'stone',.035)
    box('CoolingCistern_TopRim',(0,0,.87),(1.50,.67,.10),'stone_light',.02)
    box('CoolingCistern_InnerWater',(0,-.01,.925),(1.19,.40,.022),'glass_blue',.006)
    for x in [-.56,.56]:box('CisternRim_End',(x,0,.94),(.13,.55,.11),'stone_light',.012)
    for y in [-.25,.25]:box('CisternRim_FrontBack',(0,y,.94),(1.23,.08,.11),'stone_light',.012)
    rod('ColdTransferPipe',(.48,.04,.95),(.48,.04,1.56),.028,'brass')
    curve('ColdTransferSpout',[(.48,.04,1.56),(.34,.04,1.67),(.05,.04,1.67),(-.05,.04,1.56)],.028,'brass')
    hoop_vertical('ColdValve',(.48,-.12,1.19),.10,.015)

def gauge():
    box('Instrument_WalnutBack',(0,.04,1.08),(1.4,.13,.91),'wood_dark',.02)
    for x in [-.62,.62]:box('Instrument_BrassFrame',(x,-.045,1.08),(.055,.05,.84),'brass',.008)
    for z in [.68,1.48]:box('Instrument_BrassFrame',(0,-.045,z),(1.29,.05,.05),'brass',.008)
    for i in range(16):
        x=-.54+i*.072
        box('Instrument_Graduation',(x,-.08,.87),(.008,.016,.13 if i%5==0 else .07),'brass_light',.002)
    for x in [-.41,.40]:
        hoop_vertical('Instrument_RoundGauge',(x,-.10,1.22),.16,.018)
        rod('Instrument_Indicator',(x,-.13,1.22),(x+.08,-.13,1.31),.009,'brass_light')
    rod('Instrument_Pointer',(-.1,-.15,.95),(.1,-.15,1.40),.012,'brass_light')

def suspension():
    # North-mounted cantilever. Endpoint (0,-3.20,1.72) coincides with rope top.
    # Revision 2 offsets the back anchors onto the masonry pier and slims the
    # diagonal boom, preserving a clear view of the working rope and window.
    back_x=1.10
    for x in [-.31,.31]:
        box('WallAnchor_Walnut',(back_x+x,.06,1.04),(.14,.21,1.76),'wood_dark',.021)
        for z in [.35,1.25,1.86]:
            box('WallAnchor_IronStrap',(back_x+x,-.078,z),(.20,.07,.10),'elemental_iron',.012)
            stud((back_x+x,-.12,z))
    a=Vector((back_x,.12,1.89));b=Vector((0,-3.32,1.89));direction=b-a
    ob=box('Cantilever_Boom',(a+b)/2,(.16,direction.length,.17),'wood',.018)
    ob.rotation_euler.z=-math.atan2(direction.x,direction.y)
    for t in [.08,.36,.65,.95]:
        p=a+direction*t
        ob=box('Boom_IronStrap',p,(.20,.075,.21),'elemental_iron',.008)
        ob.rotation_euler.z=-math.atan2(direction.x,direction.y)
    for x in [-.19,.19]:rod('TriangulatedWallBrace',(back_x+x,-.03,.65),(.58,-1.52,1.79),.051,'wood')
    # Real sheave, oriented in the boom plane; the live semantic rope ends at 1.623m.
    torus('Pulley_Rim',(0,-3.20,1.72),.115,.027,'brass',(0,math.pi/2,0))
    rod('Pulley_Axle',(-.15,-3.20,1.72),(.15,-3.20,1.72),.027,'elemental_iron')
    for x in [-.13,.13]:box('Pulley_Cheek',(x,-3.20,1.76),(.025,.13,.26),'brass',.018)
    # Mechanism conduit is wall-attached and continues toward gate, no floor words.
    rod('GateControl_WallRod',(back_x+.24,-.12,.57),(2.62,-.12,.57),.019,'brass')
    for x in [1.45,1.8,2.48]:box('ControlRod_WallClip',(x,-.055,.57),(.055,.18,.12),'elemental_iron',.006)

def tool_rack():
    box('ToolRack_WalnutBack',(0,.03,1.22),(1.48,.12,.98),'wood_dark',.015)
    for z in [.80,1.65]:rod('ToolRail',(-.65,-.075,z),(.65,-.075,z),.023,'brass')
    for x in [-.49,-.20,.10]:
        rod('Spindle_Axle',(x,-.11,1.19),(x,-.11,1.47),.025,'brass')
        for i in range(10):torus('HempSpindle_Winding',(x,-.11,1.22+i*.02),.075,.012,'wood_light')
    for x in [.38,.57]:
        hoop_vertical('MeasuringTool_Handle',(x,-.11,1.44),.045,.009)
        rod('MeasuringTool_Blade',(x,-.11,1.39),(x-.025,-.11,1.05),.011,'elemental_iron')

def trench_liner():
    # Full 6.77m pit depth in plan; all solids are below walkable floor.
    for x in [0,2.625]:
        for r in range(4):
            z=-.18-r*.34
            for i in range(9):
                y=-i*.752
                box('PitRetaining_Masonry',(x,y,z),(.20,.744,.33),'stone_dark' if r%2 else 'stone',.013)
        # Calibration strip faces inside the well, no rails across the puzzle.
        xi=x+(.12 if x==0 else -.12)
        for y in [-.95,-3.36,-5.81]:
            box('DepthScale_Spine',(xi,y,-.70),(.025,.06,1.35),'brass',.004)
            for i in range(6):box('DepthScale_Tick',(xi,y-.035,-.16-i*.21),(.027,.12 if i%2 else .19,.018),'brass_light',.003)
    for y in [.26,-6.51]:
        for r in range(4):
            for i in range(4):box('PitEnd_Retaining',((i+.5)*2.625/4,y,-.18-r*.34),(.65,.20,.33),'stone_dark',.012)

def build():
    reset();bpy.context.scene.unit_settings.system='METRIC';bpy.context.scene.unit_settings.scale_length=1
    for src in ['architecture.blend','furniture.blend','props.blend']:
        with bpy.data.libraries.load(str(ROOT/'art'/src),link=False) as (a,b):b.materials=a.materials
    material('elemental_iron',(.075,.088,.10),.7,.62)
    specs=[('ThermalCabinet',instrument_panel),('ColdReceiver',cold_receiver),('CalibrationPanel',gauge),('SuspensionRig',suspension),('RopeToolRack',tool_rack),('TrenchLiner',trench_liner)]
    roots=[];manifest={'units':'m','coordinates':'Blender(x,y,z) -> Godot(x,z,-y)','source':'art/elemental_build.py','materials':'Existing academy authored source materials; new elemental_iron is a PBR solid, no AI images','modules':{}}
    for name,fn in specs:
        before=set(bpy.context.scene.objects);root=empty(name);fn();roots.append(root)
        for ob in set(bpy.context.scene.objects)-before:
            if ob!=root:ob.parent=root
        bpy.context.view_layer.update();deps=bpy.context.evaluated_depsgraph_get();pts=[];tris=0
        for ob in root.children_recursive:
            if ob.type not in ['MESH','CURVE']:continue
            ev=ob.evaluated_get(deps);me=ev.to_mesh();me.calc_loop_triangles();tris+=len(me.loop_triangles);pts.extend([ob.matrix_world@v.co for v in me.vertices]);ev.to_mesh_clear()
        manifest['modules'][name]={'editable_parts':len(root.children),'bbox_min':[min(v[i] for v in pts) for i in range(3)],'bbox_max':[max(v[i] for v in pts) for i in range(3)],'triangles':tris}
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art/elemental_details.blend'))
    # Apply modifiers and combine by module/material for modest runtime draw counts.
    bpy.ops.object.select_all(action='SELECT');bpy.context.view_layer.objects.active=next(o for o in bpy.context.scene.objects if o.type=='MESH');bpy.ops.object.convert(target='MESH')
    for root in roots:
        groups={}
        for ob in root.children_recursive:
            if ob.type=='MESH':groups.setdefault(ob.data.materials[0].name,[]).append(ob)
        for name,parts in groups.items():
            bpy.ops.object.select_all(action='DESELECT')
            for ob in parts:ob.select_set(True)
            bpy.context.view_layer.objects.active=parts[0]
            if len(parts)>1:bpy.ops.object.join()
            bpy.context.object.name=root.name+'_'+name
    bpy.ops.object.select_all(action='SELECT')
    out=ROOT/'assets/models/elemental_details.glb'
    bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_apply=True,export_yup=True)
    (ROOT/'art/elemental_manifest.json').write_text(json.dumps(manifest,indent=2),encoding='utf8')
    print('ELEMENTAL_EXPORTED',len(roots),'modules',sum(x['triangles'] for x in manifest['modules'].values()),'triangles')

if __name__=='__main__':build()
