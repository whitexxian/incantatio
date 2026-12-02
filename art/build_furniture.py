"""Regenerable walnut academy furniture. Metres, Blender Z up, front -Y.

Run: blender -b --factory-startup -P art/build_furniture.py
The .blend retains semantic piece groups; GLB exports evaluated bevels and textures.
"""
import sys, math, json, random
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
import bpy
from mathutils import Matrix, Vector
from common import ROOT, PALETTE, reset, mat, box, cyl, sphere, rod, curve, finish, export

COLLIDERS=[]
PALETTE.update({'book_wine':(.19,.035,.045,1),'book_blue':(.035,.075,.15,1),
                'book_moss':(.075,.14,.09,1),'book_ochre':(.32,.18,.055,1),
                'upholstery':(.16,.055,.09,1)})

def marker(): return set(bpy.context.scene.objects)

def piece_group(name,before,loc=(0,0,0),angle=0):
    """Group by material and bake a whole furniture piece transform, not every leg."""
    objects=[o for o in bpy.context.scene.objects if o not in before]
    rot=Matrix.Rotation(angle,4,'Z'); shift=Matrix.Translation(Vector(loc))
    for o in objects:
        o.matrix_world=shift@rot@o.matrix_world
    # Apply evaluation once. Keep one draw surface per material per furniture item.
    bpy.ops.object.select_all(action='DESELECT')
    for o in objects:o.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    bpy.ops.object.convert(target='MESH')
    mats={}
    for o in objects:
        mats.setdefault(o.data.materials[0].name if o.data.materials else 'none',[]).append(o)
    parent=bpy.data.objects.new(name,None);bpy.context.collection.objects.link(parent)
    parent.location=loc;parent['semantic']='furniture';parent['units']='metres'
    for key,parts in mats.items():
        bpy.ops.object.select_all(action='DESELECT')
        for o in parts:o.select_set(True)
        bpy.context.view_layer.objects.active=parts[0];bpy.ops.object.join();o=bpy.context.object
        o.name=f'{name}__{key}';world=o.matrix_world.copy();o.parent=parent;o.matrix_world=world
    return parent

def collider(name,center,size):COLLIDERS.append({'name':name,'center':list(center),'size':list(size)})

def turned_leg(name,x,y,z0=.08,height=.64):
    profile=[(0,.052),(.07,.065),(.12,.04),(.25,.032),(.34,.045),(.42,.047),(.5,.034),(.59,.053),(.64,.06)]
    verts=[];faces=[];n=16
    for z,r in profile:
        for k in range(n):
            a=math.tau*k/n;verts.append((x+r*math.cos(a),y+r*math.sin(a),z0+z*height/.64))
    for j in range(len(profile)-1):
        for k in range(n):faces.append((j*n+k,j*n+(k+1)%n,(j+1)*n+(k+1)%n,(j+1)*n+k))
    faces.extend([tuple(range(n-1,-1,-1)),tuple((len(profile)-1)*n+k for k in range(n))])
    me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update()
    ob=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(ob);finish(ob,name,'wood',.004)
    for p in me.polygons:p.use_smooth=True
    return ob

def frame_panel(name,x,y,z,w,h,material='wood_light'):
    box(name+'_inset',(x,y+.016,z),(w,.035,h),material,.012)
    for xx in [-1,1]:box(name+'_side',(x+xx*(w/2+.025),y-.008,z),(.045,.055,h+.07),'wood',.008)
    for zz in [-1,1]:box(name+'_rail',(x,y-.008,z+zz*(h/2+.025)),(w+.095,.055,.045),'wood',.008)

def book(name,x,y,z,w,h,colour):
    box(name+'_pages',(x,y+.025,z+h/2),(w*.82,.205,h-.022),'paper',.003)
    box(name+'_spine',(x,y-.095,z+h/2),(w,.025,h),colour,.006)
    for side in [-1,1]:box(name+'_board',(x+side*(w/2-.004),y+.015,z+h/2),(.009,.235,h),colour,.003)
    for band in [.18,.78]:box(name+'_goldband',(x,y-.11,z+h*band),(w*.88,.006,.009),'brass',.002)
    box(name+'_label',(x,y-.112,z+h*.52),(w*.54,.008,.045),'paper',.002)

def open_book(name,x,y,z,angle=0):
    start=marker()
    box(name+'_cover',(x,y,z),(.49,.34,.032),'book_wine',.015)
    # Two slightly crowned page blocks, curved page surface profiles avoid a cut-off top.
    for side in [-1,1]:
        verts=[]
        for yy in [-.145,.145]:
            for k in range(9):
                t=k/8;xx=side*(.014+.215*t)
                zz=.025+.035*math.sin(t*math.pi)*.6+.018*(1-t)
                verts.append((x+xx,y+yy,z+zz))
        faces=[(k,k+1,k+10,k+9) if side>0 else (k+9,k+10,k+1,k) for k in range(8)]
        mesh=bpy.data.meshes.new(name+'_page');mesh.from_pydata(verts,[],faces);mesh.update()
        ob=bpy.data.objects.new(name+'_page',mesh);bpy.context.collection.objects.link(ob);finish(ob,name+'_page','paper')
        solid=ob.modifiers.new('Complete page block','SOLIDIFY');solid.thickness=.019
        for i in range(6):
            yy=y-.11+i*.04
            curve(name+'_ink',[(x+side*.04,yy,z+.05),(x+side*.11,yy,z+.045),(x+side*.19,yy,z+.04)],.0016,'ink')
    # Red ribbon extends from complete lower edge.
    box(name+'_ribbon',(x+.035,y-.19,z+.017),(.022,.12,.005),'book_wine',.002)
    if angle:
        T=Matrix.Translation(Vector((x,y,z)));R=Matrix.Rotation(angle,4,'Z')
        for ob in [o for o in bpy.context.scene.objects if o not in start]:ob.matrix_world=T@R@T.inverted()@ob.matrix_world

def bookcase(name,loc,angle):
    start=marker();w=1.72;d=.49
    box(name+'_back',(0,.19,1.27),(w-.10,.075,2.35),'wood_dark',.018)
    box(name+'_plinth',(0,0,.13),(w+.14,d+.14,.20),'wood',.035)
    box(name+'_plinth_bead',(0,-.015,.255),(w+.09,d+.10,.06),'wood_light',.012)
    for xx in [-w/2,w/2]:
        box(name+'_stile',(xx,0,1.4),(.13,d,2.3),'wood',.024)
        box(name+'_pilaster',(xx,-d/2-.025,1.47),(.085,.07,1.92),'wood_light',.012)
        for z in [.54,2.37]:box(name+'_capital',(xx,-.02,z),(.20,d+.10,.085),'wood',.018)
        for dx in [-.023,.023]:rod(name+'_flute',(xx+dx,-d/2-.067,.65),(xx+dx,-d/2-.067,2.26),.006,'wood_dark')
    for xx in [-.405,.405]:
        frame_panel(name+'_door',xx,-.255,.47,.61,.29)
        sphere(name+'_knob',(xx+(.23 if xx<0 else -.23),-.305,.5),(.028,.025,.028),'brass')
    for iz,z in enumerate([.72,1.12,1.52,1.92,2.32]):
        box(name+'_shelf',(0,-.015,z),(w-.10,d,.055),'wood',.01)
        box(name+'_shelf_lip',(0,-.275,z), (w-.1,.065,.038),'wood_light',.008)
        if iz==4:continue
        rng=random.Random(name+str(iz));x=-.72
        while x<.70:
            bw=rng.uniform(.055,.092);h=rng.uniform(.24,.34)
            if x+bw/2>.74:break
            book(name+'_volume',x+bw/2,-.045,z+.035,bw,h,rng.choice(['book_wine','book_moss','book_blue','book_ochre','cloth']))
            x+=bw+rng.uniform(.007,.016)
    # Crown has a real arched outline and carved rosette; no rectangular block facade.
    box(name+'_crown_rail',(0,.0,2.46),(w+.22,d+.17,.13),'wood',.025)
    arch=[(.77*math.cos(a),-.28,2.42+.29*math.sin(a)) for a in [math.pi*k/40 for k in range(41)]]
    curve(name+'_crown_arch',arch,.045,'wood_light')
    curve(name+'_inner_arch',[(x*.90,y-.018,2.42+(z-2.42)*.78) for x,y,z in arch],.013,'brass')
    for s in [-1,1]:
        sphere(name+'_finial',(s*.87,0,2.59),(.065,.065,.12),'wood_light')
    sphere(name+'_rosette',(0,-.3,2.65),(.09,.035,.09),'brass')
    for a in range(8):
        t=math.tau*a/8;rod(name+'_rosette_ray',(math.cos(t)*.035,-.336,2.65+math.sin(t)*.035),(math.cos(t)*.065,-.336,2.65+math.sin(t)*.065),.006,'wood_dark')
    piece_group(name,start,loc,angle)
    # 90-degree rotation swaps footprint axes.
    collider(name,(loc[0],loc[1],1.3),(.66,1.91,2.6))

def chair(name,loc,angle=0):
    start=marker()
    for x in [-.18,.18]:
        for y in [-.17,.17]:turned_leg(name+'_leg',x,y,.035,.39)
    box(name+'_seat_frame',(0,0,.44),(.49,.47,.08),'wood',.025)
    box(name+'_seat_cushion',(0,.015,.50),(.41,.38,.07),'upholstery',.045)
    for x in [-.20,.20]:
        box(name+'_backpost',(x,-.18,.73),(.06,.075,.57),'wood',.014)
        sphere(name+'_post_knob',(x,-.18,1.025),(.038,.038,.045),'wood_light')
    box(name+'_back_panel',(0,-.18,.78),(.33,.065,.33),'upholstery',.045)
    curve(name+'_back_arch',[(.20*math.cos(a),-.18,.94+.09*math.sin(a)) for a in [math.pi*k/24 for k in range(25)]],.032,'wood')
    for x in [-.18,.18]:rod(name+'_side_stretcher',(x,-.17,.22),(x,.17,.22),.022,'wood')
    rod(name+'_cross_stretcher',(-.18,.0,.20),(.18,.0,.20),.022,'wood')
    piece_group(name,start,loc,angle)
    collider(name,(loc[0],loc[1],.47),(.52,.53,.94))

def student_desk(name,loc,angle=0):
    start=marker();w=1.48;d=.76
    for x in [-.62,.62]:
        for y in [-.26,.26]:turned_leg(name+'_leg',x,y,.035,.68)
        box(name+'_side_apron',(x,0,.65),(.08,.59,.19),'wood',.012)
        rod(name+'_stretcher',(x,-.26,.27),(x,.26,.27),.035,'wood')
    box(name+'_front_apron',(0,-.29,.66),(1.28,.075,.19),'wood',.016)
    box(name+'_rear_apron',(0,.29,.66),(1.28,.075,.19),'wood',.016)
    box(name+'_table_edge',(0,0,.77),(w+.04,d+.04,.10),'wood',.025)
    box(name+'_writing_inset',(0,0,.828),(w-.12,d-.12,.022),'wood_light',.018)
    for x in [-1,1]:
        for y in [-1,1]:
            box(name+'_brass_corner',(x*(w/2-.11),y*(d/2-.03),.843),(.16,.034,.008),'brass',.004)
            box(name+'_brass_corner_return',(x*(w/2-.03),y*(d/2-.10),.843),(.034,.16,.008),'brass',.004)
    box(name+'_drawer',(0,-.344,.68),(.61,.022,.12),'wood_light',.01)
    rod(name+'_drawer_handle',(-.09,-.37,.68),(.09,-.37,.68),.013,'brass')
    open_book(name+'_open_grimoire',-.15,.035,.853,-.1)
    # Built-in ink recess / rolled sheet; props team may add other tools.
    cyl(name+'_inkwell',(.5,.18,.88),.046,.06,'ink',24)
    cyl(name+'_inkwell_lip',(.5,.18,.916),.049,.012,'brass',24)
    piece_group(name,start,loc,angle)
    collider(name,(loc[0],loc[1],.44),(1.5,.80,.88))
    # Chairs face desk toward +Y.
    chair(name+'_chair',(loc[0],loc[1]-.78,0),0)

def lectern(name,loc):
    start=marker()
    box(name+'_foot',(0,0,.085),(.76,.59,.16),'wood',.035)
    box(name+'_foot_bead',(0,0,.19),(.69,.52,.055),'wood_light',.012)
    box(name+'_stem',(0,.02,.61),(.44,.36,.80),'wood',.025)
    frame_panel(name+'_front_panel',0,-.18,.64,.28,.56)
    for x in [-.23,.23]:
        box(name+'_edge_post',(x,-.17,.67),(.06,.055,.82),'wood_light',.01)
        cyl(name+'_post_cap',(x,-.17,1.1),.045,.07,'brass',16)
    slope=box(name+'_sloped_reading_surface',(0,0,1.145),(.89,.63,.085),'wood',.025)
    slope.rotation_euler.x=math.radians(14)
    lip=box(name+'_book_lip',(0,-.29,1.10),(.82,.055,.06),'wood_light',.012)
    # Complete draped cloth: top section + front with a V hem rather than a floaty slab.
    vertices=[(-.20,-.30,1.107),(.20,-.30,1.107),(.20,-.315,.60),(0,-.315,.51),(-.20,-.315,.60)]
    me=bpy.data.meshes.new('lectern_velvet');me.from_pydata(vertices,[],[(0,1,2,3,4)]);me.update()
    ob=bpy.data.objects.new(name+'_velvet_drop',me);bpy.context.collection.objects.link(ob);finish(ob,name+'_velvet_drop','cloth')
    sol=ob.modifiers.new('Hem thickness','SOLIDIFY');sol.thickness=.007
    curve(name+'_gold_hem',[(-.20,-.321,.60),(0,-.321,.51),(.20,-.321,.60)],.008,'brass')
    for x in [-.19,.19]:rod(name+'_cloth_edge',(x,-.321,.60),(x,-.321,1.1),.005,'brass')
    # Discrete eight-point brass emblem with a centered common silhouette.
    for a in range(8):
        ang=math.tau*a/8;rod(name+'_sigil',(0,-.325,.85),(.064*math.cos(ang),-.325,.85+.09*math.sin(ang)),.004,'brass')
    pages_before=marker()
    open_book(name+'_teacher_grimoire',0,.015,1.205,.03)
    pivot=Matrix.Translation(Vector((0,0,1.205)))
    slope_rotation=Matrix.Rotation(math.radians(14),4,'X')
    for ob in [o for o in bpy.context.scene.objects if o not in pages_before]:
        ob.matrix_world=pivot@slope_rotation@pivot.inverted()@ob.matrix_world
    piece_group(name,start,loc)
    collider(name,(loc[0],loc[1],.64),(.91,.67,1.28))

def alchemy_bench(name,loc):
    start=marker();w=2.5;d=.74
    box(name+'_toe_plinth',(0,0,.13),(w-.08,d-.08,.20),'wood_dark',.025)
    box(name+'_carcass',(0,.01,.49),(w-.06,d-.08,.66),'wood',.02)
    box(name+'_lower_rail',(0,-.37,.24),(w+.02,.065,.07),'wood_light',.012)
    box(name+'_worktop',(0,0,.895),(w+.14,d+.14,.12),'wood',.025)
    box(name+'_slate_inset',(.30,0,.963),(1.35,.57,.027),'stone_dark',.015)
    for x in [-1.16,0,1.16]:box(name+'_cabinet_stile',(x,-.376,.54),(.065,.075,.63),'wood_light',.009)
    for xx in [-.59,.59]:
        box(name+'_drawer_front',(xx,-.386,.77),(1.05,.035,.14),'wood_light',.012)
        rod(name+'_drawer_pull',(xx-.10,-.427,.77),(xx+.10,-.427,.77),.012,'brass')
        for dx in [-.28,.28]:
            x=xx+dx;frame_panel(name+'_cabinet_door',x,-.39,.48,.40,.34)
            sphere(name+'_door_pull',(x+(.11 if dx<0 else -.11),-.44,.54),(.023,.022,.023),'brass')
    # Small back rail leaves window sill and stained glass unobstructed.
    box(name+'_back_ledge',(0,.39,1.04),(w+.08,.10,.20),'wood',.015)
    box(name+'_back_bead',(0,.39,1.145),(w+.13,.13,.045),'wood_light',.01)
    for x in [-1.18,1.18]:cyl(name+'_end_cap',(x,.39,1.19),.037,.07,'brass',16)
    piece_group(name,start,loc)
    collider(name,(loc[0],loc[1],.54),(2.66,.92,1.08))

def build():
    reset();bpy.context.scene.unit_settings.system='METRIC';bpy.context.scene.unit_settings.scale_length=1
    bookcase('Library_West_North',(-4.57,2.72,0),math.pi/2)
    bookcase('Library_West_South',(-4.57,.74,0),math.pi/2)
    student_desk('Desk_Study_A',(-3.02,-.98,0))
    student_desk('Desk_Study_B',(2.90,-2.10,0))
    lectern('Teacher_Lectern',(-1.60,2.50,0))
    alchemy_bench('Alchemy_Workbench',(3.35,2.91,0))
    (ROOT/'art/furniture_colliders.json').write_text(json.dumps(COLLIDERS,indent=2),encoding='utf8')
    export('furniture')
    deps=bpy.context.evaluated_depsgraph_get();tris=0
    for ob in bpy.context.scene.objects:
        if ob.type=='MESH':
            ev=ob.evaluated_get(deps);me=ev.to_mesh();me.calc_loop_triangles();tris+=len(me.loop_triangles);ev.to_mesh_clear()
    print('FURNITURE_REPORT',json.dumps({'mesh_objects':sum(o.type=='MESH' for o in bpy.context.scene.objects),'triangles':tris,'colliders':len(COLLIDERS),'metres':True}))

if __name__=='__main__':build()
