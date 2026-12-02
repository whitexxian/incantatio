"""Reusable academy architecture: editable source, module-local transforms, batched GLB.

Blender 4.5 LTS / metres / Z up. -Y is front. Godot conversion (x,z,-y).
Only this asset family is written; shared materials are linked from the verified room.
"""
import sys,math,json,random
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
import bpy,bmesh
from mathutils import Vector
from common import ROOT,reset,box,cyl,rod,curve,finish

def box(name,loc,size,material='wood',bevel=.025):
    """Direct mesh variant: same geometry/bevel, avoids O(N^2) operator updates."""
    x,y,z=[v/2 for v in size]
    vertices=[(-x,-y,-z),(x,-y,-z),(x,y,-z),(-x,y,-z),(-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z)]
    faces=[(3,2,1,0),(4,5,6,7),(0,1,5,4),(2,3,7,6),(3,0,4,7),(1,2,6,5)]
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(vertices,[],faces);mesh.update()
    uv=mesh.uv_layers.new(name='BoxUV')
    for p in mesh.polygons:
        for index,loop in enumerate(p.loop_indices):uv.data[loop].uv=[(0,0),(1,0),(1,1),(0,1)][index]
    ob=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(ob);ob.location=loc
    return finish(ob,name,material,bevel)

def cyl(name,loc,radius,depth,material='brass',vertices=32,radius2=None):
    radius2=radius if radius2 is None else radius2
    coords=[(r*math.cos(i*math.tau/vertices),r*math.sin(i*math.tau/vertices),z) for r,z in [(radius,-depth/2),(radius2,depth/2)] for i in range(vertices)]
    faces=[tuple(reversed(range(vertices))),tuple(range(vertices,vertices*2))]
    faces += [(i,(i+1)%vertices,(i+1)%vertices+vertices,i+vertices) for i in range(vertices)]
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(coords,[],faces);mesh.update();uv=mesh.uv_layers.new(name='TurnedUV')
    for p in mesh.polygons:
        for loop in p.loop_indices:
            vertex=mesh.loops[loop].vertex_index
            if p.index<2:
                v=mesh.vertices[vertex].co;r=max(radius,radius2,.001)
                uv.data[loop].uv=(v.x/(2*r)+.5,v.y/(2*r)+.5)
            else:uv.data[loop].uv=((vertex%vertices)/vertices,0 if vertex<vertices else 1)
        p.use_smooth=p.index>1
    ob=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(ob);ob.location=loc
    return finish(ob,name,material,.008)

def rod(name,a,b,r=.025,material='brass'):
    a,b=Vector(a),Vector(b);ob=cyl(name,(a+b)/2,r,(b-a).length,material,16)
    ob.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler();return ob

reset()
with bpy.data.libraries.load(str(ROOT/'art/architecture.blend'),link=False) as (src,dst):
    dst.materials=src.materials
MANIFEST={'units':'metres','coordinates':'Blender Z-up, front -Y; Godot (x,z,-y)',
          'source':'art/build_academy_modules.py','modules':{}}
CURRENT=None

def solid(name,loc,size,material='stone',bevel=.025,collision=True):
    o=box(name,loc,size,material,bevel)
    if collision:CURRENT['colliders'].append({'name':name,'center':list(loc),'size':list(size)})
    return o

def prism(name,poly,y,depth,material='stone',bevel=.008):
    n=len(poly);vertices=[(x,y+d,z) for d in [-depth/2,depth/2] for x,z in poly]
    faces=[tuple(reversed(range(n))),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(vertices,[],faces);mesh.update()
    bm=bmesh.new();bm.from_mesh(mesh);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(mesh);bm.free()
    uv=mesh.uv_layers.new(name='ArchitecturalUV')
    for loop in mesh.loops:
        v=mesh.vertices[loop.vertex_index].co;uv.data[loop.index].uv=(v.x*.4,v.z*.4)
    ob=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(ob);finish(ob,name,material,bevel);return ob

def module(name,size,doors,fn):
    global CURRENT
    before=set(bpy.data.objects)
    root=bpy.data.objects.new(name,None);bpy.context.collection.objects.link(root)
    root['module']=name;root['unit']='m'
    CURRENT={'size':size,'doors':doors,'colliders':[],'root':name}
    fn()
    for ob in set(bpy.data.objects)-before:
        if ob!=root and ob.parent is None:ob.parent=root
    MANIFEST['modules'][name]=CURRENT
    return root

def door(name,center,width=1.8,direction='south'):
    return {'name':name,'center':list(center),'width':width,'height':2.55,'direction':direction}

def floor(width,depth,name='Floor'):
    solid(name+'_Foundation',(0,0,-.18),(width+.44,depth+.44,.32),'stone_dark',.035,True)
    rows=max(2,round(depth/.75));step=depth/rows
    for r in range(rows):
        y=-depth/2+(r+.5)*step
        xs=sorted(set([-width/2,width/2]+[max(-width/2,min(width/2,-width/2+i+(.5 if r%2 else 0))) for i in range(math.ceil(width)+1)]))
        for a,b in zip(xs,xs[1:]):
            if b-a>.03:box(name+'_OffsetFlagstone',((a+b)/2,y,-.035),(b-a-.008,step-.008,.07),'stone',.004)
    for x in [-width/2+.16,width/2-.16]:box(name+'_EdgeInlay',(x,0,.005),(.065,max(.1,depth-.24),.01),'stone_light',.003)

def arch(name,cx,y,width=1.8,spring=1.78,depth=.42,side=False):
    before=set(bpy.data.objects)
    radius=width/2
    for sign in [-1,1]:
        for row in range(5):
            box(name+'_Jamb',(cx+sign*(radius+.105),y,(row+.5)*spring/5),(.21,depth,spring/5-.015),'stone_light',.015)
        box(name+'_Base',(cx+sign*(radius+.12),y,.12),(.33,depth+.11,.24),'stone_dark',.025)
        box(name+'_SpringCapital',(cx+sign*(radius+.10),y,spring),(.31,depth+.09,.12),'stone_light',.016)
    for i in range(13):
        a=i*math.pi/13+.012;b=(i+1)*math.pi/13-.012;r1=radius;r2=radius+.22
        p=[(cx+r1*math.cos(a),spring+r1*math.sin(a)),(cx+r2*math.cos(a),spring+r2*math.sin(a)),
           (cx+r2*math.cos(b),spring+r2*math.sin(b)),(cx+r1*math.cos(b),spring+r1*math.sin(b))]
        prism(name+'_ArchVoussoir',p,y,depth,'stone_light',.009)
    box(name+'_Threshold',(cx,y,.012),(width-.025,depth+.18,.025),'stone_light',.007)
    if side:
        # Rotate the actual vertices/object transforms around origin into a YZ arch.
        # Input cx is the side-wall Y coordinate; y is side-wall X coordinate.
        for ob in set(bpy.data.objects)-before:
            x0,y0,z=ob.location;ob.location=(y0,x0,z);ob.rotation_euler.z-=math.pi/2
            # prism vertices use world x/y, so its object origin is zero: its geometry
            # needs the same axis permutation, whereas ordinary boxes already moved.
            if ob.type=='MESH' and ob.name.startswith(name+'_ArchVoussoir'):
                ob.rotation_euler.z=0
                for v in ob.data.vertices:v.co.x,v.co.y=v.co.y,v.co.x
                bm=bmesh.new();bm.from_mesh(ob.data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(ob.data);bm.free()

def portal_spandrel(name,cx,y,width,spring,height,depth=.38,shoulder=0):
    radius=width/2
    for i in range(16):
        a=i*math.pi/16;b=(i+1)*math.pi/16
        xa,xb=cx+radius*math.cos(a),cx+radius*math.cos(b)
        za,zb=spring+radius*math.sin(a),spring+radius*math.sin(b)
        prism(name,[(xa,za),(xb,zb),(xb,height),(xa,height)],y,depth,'stone',.004)
    # Fill the narrow shoulders between the opening radius and adjacent wall.
    # The first structure render exposed slits above the radial frame here.
    if shoulder:
        for side in [-1,1]:box(name+'_Shoulder',(cx+side*(radius+shoulder/2),y,(spring+height)/2),(shoulder,depth,height-spring),'stone',.009)

def panels_north(y,width=10,skip=None):
    intervals=[(-width/2,width/2)] if not skip else [(-width/2,-skip/2),(skip/2,width/2)]
    for a,b in intervals:
        solid('Wainscot_Back',((a+b)/2,y,.49),(b-a,.10,.94),'wood_dark',.01,False)
        count=max(1,round((b-a)/.75));step=(b-a)/count
        for i in range(count):
            x=a+(i+.5)*step
            box('Wainscot_Recess',(x,y-.06,.5),(step-.09,.06,.70),'wood',.012)
            for z in [.15,.85]:box('Wainscot_Rail',(x,y-.10,z),(step-.09,.035,.035),'wood_light',.005)
            for dx in [-step/2+.045,step/2-.045]:box('Wainscot_Stile',(x+dx,y-.10,.5),(.025,.035,.70),'wood_light',.005)
        box('Wainscot_Cap',((a+b)/2,y-.05,1.02),(b-a+.03,.22,.12),'wood_light',.015)

def window(cx,y=4):
    half=.73;bottom=1.28;spring=2.38;top=3.45
    # Continuous true hole: masonry below, piers on sides, radial spandrel above.
    for i in range(16):
        a=i*math.pi/16;b=(i+1)*math.pi/16
        xa,xb=cx+half*math.cos(a),cx+half*math.cos(b)
        za,zb=spring+half*math.sin(a),spring+half*math.sin(b)
        prism('Window_ArchSpandrel',[(xa,za),(xb,zb),(xb,top),(xa,top)],y,.38,'stone',.004)
    poly=[(cx-half,bottom),(cx+half,bottom),(cx+half,spring)]+[(cx+half*math.cos(i*math.pi/24),spring+half*math.sin(i*math.pi/24)) for i in range(1,25)]
    prism('Window_TwilightGlass',poly,y+.08,.018,'academy_glass_twilight',0)
    for s in [-1,1]:
        box('Window_StoneJamb',(cx+s*(half+.09),y-.17,(bottom+spring)/2),(.18,.38,spring-bottom),'stone_light',.018)
    for i in range(11):
        a=i*math.pi/11+.012;b=(i+1)*math.pi/11-.012
        prism('Window_RadialCutStone',[(cx+half*math.cos(a),spring+half*math.sin(a)),(cx+(half+.18)*math.cos(a),spring+(half+.18)*math.sin(a)),
              (cx+(half+.18)*math.cos(b),spring+(half+.18)*math.sin(b)),(cx+half*math.cos(b),spring+half*math.sin(b))],y-.15,.38,'stone_light',.008)
    box('Window_DeepSill',(cx,y-.18,1.24),(1.92,.62,.12),'stone_light',.018)
    for x in [-.42,.42]:rod('Window_LeadMullion',(cx+x,y-.02,bottom),(cx+x,y-.02,2.75),.012,'academy_lead')
    for z in [1.68,2.37]:rod('Window_LeadTransom',(cx-half+.03,y-.02,z),(cx+half-.03,y-.02,z),.012,'academy_lead')
    star=[(cx,2.76),(cx+.09,2.18),(cx+.32,2.04),(cx+.09,1.88),(cx,1.38),(cx-.09,1.88),(cx-.32,2.04),(cx-.09,2.18)]
    prism('Window_QuietStar',star,y-.05,.012,'academy_glass_star',0)
    curve('Window_StarLead',[(x,y-.064,z) for x,z in star],.012,'academy_lead',True)

def room_shell(north_door=False,width=10,south_cutaway=True,depth=8):
    half=width/2;rear=depth/2
    floor(width,depth)
    wins=([-6,-3,0,3,6] if width==16 else ([-2.8,2.8] if north_door else [-2.8,0,2.8]))
    # North wall segments are constructed from openings, not a solid wall behind glass.
    openings=[(x-.73,x+.73,'window') for x in wins]
    if north_door:openings.append((-.9,.9,'door'))
    openings.sort();cursor=-half-.18
    for a,b,kind in openings:
        if a>cursor:solid('North_LoadBearingPier',((cursor+a)/2,rear,1.725),(a-cursor,.38,3.45),'stone',.024)
        if kind=='window':
            solid('North_UnderWindow',((a+b)/2,rear,.62),(b-a,.38,1.24),'stone',.02)
            window((a+b)/2,rear)
        else:
            arch('North_Portal',0,rear,1.8)
            portal_spandrel('North_AbovePortal',0,rear,1.8,1.78,3.45)
        cursor=b
    if cursor<half+.18:solid('North_EndPier',((cursor+half+.18)/2,rear,1.725),(half+.18-cursor,.38,3.45),'stone',.02)
    panels_north(rear-.24,width,1.86 if north_door else None)
    box('North_Cornice',(0,rear,3.5),(width+.52,.57,.16),'stone_light',.025)
    box('North_TimberBeam',(0,rear-.26,3.34),(width+.10,.15,.14),'wood_dark',.018)
    pillars=[-half+.15]+[(a+b)/2 for a,b in zip(wins,wins[1:])]+[half-.15]
    for x in pillars:
        solid('North_StonePilaster',(x,rear-.21,1.68),(.25,.34,3.32),'stone',.012)
        box('Pilaster_Capital',(x,rear-.30,3.32),(.46,.50,.20),'stone_light',.02)
        box('Pilaster_Plinth',(x,rear-.30,.18),(.40,.48,.34),'stone_light',.022)
    for side in [-1,1]:
        # True open side door, full-height rear wall, front cutaway retains a base.
        for a,b,h in [(-rear,-1.02,.65),(1.02,rear,3.45)]:
            solid('Side_Masonry',(side*half,(a+b)/2,h/2),(.38,b-a,h),'stone',.025)
            box('Side_Coping',(side*half,(a+b)/2,h+.04),(.52,b-a+.04,.13),'stone_light',.018)
            if h>1:
                box('Side_WoodBase',(side*(half-.23),(a+b)/2,.5),(.10,b-a,.96),'wood_dark',.012)
                box('Side_WoodCap',(side*(half-.26),(a+b)/2,1.02),(.20,b-a,.10),'wood_light',.014)
        arch('Side_Portal',0,side*half,1.8,side=True)
        # Side jambs correspond to the real opening; upper arch is nonblocking.
        for yy in [-1.02,1.02]:CURRENT['colliders'].append({'name':'SidePortalJamb','center':[side*half,yy,1.1],'size':[.40,.23,2.2]})
    if south_cutaway:
        for a,b in [(-half,-1.02),(1.02,half)]:
            solid('South_CutawayWall',((a+b)/2,-rear,.31),(b-a,.38,.62),'stone',.025)
            box('South_Coping',((a+b)/2,-rear,.66),(b-a+.03,.50,.13),'stone_light',.02)
    # One central southern entrance, consciously cut through its upper arch for view.
        for x in [-1.02,1.02]:
            solid('South_EntranceJamb',(x,-rear,.59),(.28,.48,1.18),'stone_light',.018)
            box('Entrance_CutCapital',(x,-rear,1.16),(.40,.56,.12),'stone_light',.02)
        box('South_Threshold',(0,-rear,.012),(1.80,.54,.025),'stone_light',.007)

def wall_segment(length,height=.62):
    solid('WallSegment_Stone',(0,0,height/2),(length,.38,height),'stone',.025)
    box('WallSegment_Coping',(0,0,height+.035),(length,.50,.13),'stone_light',.018)
    if height>1:
        panels_north(-.20,length)
        box('WallSegment_Timber',(0,-.21,height-.14),(length,.14,.12),'wood_dark',.015)

def corridor():
    floor(8,3,'Corridor')
    for sign in [-1,1]:
        for a,b in [(-4,-1.02),(1.02,4)]:
            h=3.10 if sign>0 else .65
            solid('Corridor_Wall',((a+b)/2,sign*1.5,h/2),(b-a,.32,h),'stone',.02)
            if sign<0:box('Corridor_Coping',((a+b)/2,sign*1.5,h+.04),(b-a+.03,.46,.13),'stone_light',.02)
            if sign>0:
                # Panels and shallow framed recesses articulate a hallway, without
                # pretending a classroom-sized wall is a repeated floor tile.
                for i in range(3):
                    x=a+(i+.5)*(b-a)/3
                    box('Corridor_WoodInset',(x,1.31,.52),((b-a)/3-.12,.055,.77),'wood',.012)
                box('Corridor_WoodCap',((a+b)/2,1.28,1.03),(b-a,.18,.12),'wood_light',.015)
                box('Corridor_UpperFrame',((a+b)/2,1.30,2.22),(b-a-.25,.04,.035),'wood_dark',.005)
        arch('Corridor_ClassroomPortal',0,sign*1.5,1.8)
        if sign>0:
            portal_spandrel('Corridor_AbovePortal',0,sign*1.5,1.8,1.78,3.10,.32,.12)
            box('Corridor_Coping',(0,sign*1.5,3.14),(8.04,.46,.13),'stone_light',.02)
    for x in [-3.78,3.78]:
        for y in [-1.35,1.35]:
            box('Corridor_EndPilaster',(x,y,1.47),(.22,.30,2.94),'stone',.018)
            box('Corridor_EndCapital',(x,y,2.91),(.37,.41,.16),'stone_light',.018)
    # Ceiling beams tie the paired piers together rather than arbitrary columns.
    for x in [-3.78,3.78]:box('Corridor_CrossBeam',(x,0,3.05),(.24,3.0,.20),'wood_dark',.02)

def crossing():
    floor(4,4,'Crossing')
    for x in [-1.74,1.74]:
        for y in [-1.74,1.74]:
            solid('Crossing_Pier',(x,y,1.48),(.38,.38,2.96),'stone',.025)
            box('Crossing_Plinth',(x,y,.16),(.54,.54,.30),'stone_light',.022)
            box('Crossing_Capital',(x,y,2.96),(.60,.60,.20),'stone_light',.025)
    for y in [-1.74,1.74]:box('Crossing_TieBeam',(0,y,3.08),(3.8,.23,.20),'wood_dark',.02)
    for x in [-1.74,1.74]:box('Crossing_TieBeam',(x,0,3.08),(.23,3.8,.20),'wood_dark',.02)
    # A small compass inlay is material geometry, not debug text or a giant rug.
    for i in range(4):
        a=i*math.pi/2
        o=box('Crossing_BrassInlay',(.46*math.cos(a),.46*math.sin(a),.006),(.54,.025,.012),'brass',.004);o.rotation_euler.z=a

def entrance():
    floor(6,4,'Entrance')
    for x in [-2.30,2.30]:
        solid('Entrance_FacadePier',(x,0,1.90),(1.40,.64,3.80),'stone',.035)
        box('Entrance_PierBase',(x,-.06,.18),(1.60,.84,.34),'stone_light',.025)
        box('Entrance_PierCapital',(x,0,3.80),(1.65,.88,.25),'stone_light',.025)
    arch('Entrance_GreatArch',0,0,3.0,spring=2.25,depth=.70)
    portal_spandrel('Entrance_MasonrySpandrel',0,0,3.0,2.25,4.0,.64,.10)
    box('Entrance_Crown',(0,0,4.0),(6.0,.76,.27),'stone_light',.035)
    for x in [-2.3,2.3]:
        box('Entrance_RecessedPanel',(x,-.337,2.05),(.62,.06,1.3),'wood_dark',.025)
        box('Entrance_BrassPlaque',(x,-.378,2.05),(.34,.025,.72),'brass',.035)
    # The arched opening stays fully passable; no free-standing door slab blocks it.
    for s in [-1,1]:
        o=cyl('Entrance_BrassLampCup',(s*1.83,-.65,1.85),.15,.10,'brass',24)
        rod('Entrance_SconceArm',(s*1.83,-.30,1.7),(s*1.83,-.65,1.7),.028,'brass')
        cyl('Entrance_LampCage',(s*1.83,-.65,2.02),.095,.27,'flame',6)
        cyl('Entrance_LampHood',(s*1.83,-.65,2.22),.17,.15,'brass',6,radius2=.025)

def stair_platform():
    # Eight gentle 18.75cm risers, total elevation1.5m. Stair ascends +Y.
    for i in range(8):
        height=(i+1)*.1875;y=-1.5+i*.35
        solid('Stair_SolidTread',(0,y,height/2),(2.0,.35,height),'stone',.012)
        box('Stair_Nosing',(0,y-.14,height+.01),(2.07,.07,.055),'stone_light',.008)
    solid('Raised_WorkPlatform',(0,1.4,.72),(4.0,2.1,1.44),'stone_dark',.03)
    box('Raised_StoneDeck',(0,1.4,1.48),(4.06,2.12,.09),'stone',.014)
    for x in [-1.9,1.9]:
        for y in [.50,1.40,2.30]:
            cyl('Platform_RailPost',(x,y,1.98),.045,.90,'wood',20)
            cyl('Platform_RailCap',(x,y,2.45),.070,.08,'brass',24)
        rod('Platform_HandRail',(x,.43,2.45),(x,2.37,2.45),.035,'wood_light')
    for x in [-.98,.98]:
        rod('Stair_SlopedHandrail',(x,-1.5,1.02),(x,.95,2.35),.035,'wood_light')
        for i in [0,3,6]:
            y=-1.5+i*.35;z=(i+1)*.1875
            rod('Stair_Baluster',(x,y,z),(x,y,z+.88),.022,'wood')

def bridge_span():
    for i in range(12):box('Bridge_StoneStep',(-2+(i+.5)*4/12,0,-.05),(4/12-.008,2.0,.10),'stone',.008)
    solid('Bridge_Bearing',(0,0,-.19),(4.15,2.1,.28),'stone_dark',.025)
    for y in [-.96,.96]:
        for x in [-1.9,-.95,0,.95,1.9]:
            cyl('Bridge_RailPost',(x,y,.48),.045,.95,'wood',20)
            cyl('Bridge_PostFinial',(x,y,.99),.065,.10,'brass',20)
        for z in [.50,1.0]:rod('Bridge_Handrail',(-2,y,z),(2,y,z),.033,'wood_light')

def gap_bay():
    # The centre genuinely has NO mesh/collision floor. Semantic ice/book bridges
    # can be shown in the missing span by the existing magic simulation.
    for side in [-1,1]:
        x=side*2.15
        solid('Gap_Abutment',(x,0,-.30),(1.3,3.0,.60),'stone_dark',.04)
        box('Gap_StoneLedge',(x,0,.01),(1.36,3.04,.09),'stone',.015)
        for y in [-1.36,1.36]:
            box('Gap_EdgePier',(x,y,.40),(.35,.30,.78),'stone_light',.02)
            cyl('Gap_BrassMarker',(x,y,.83),.065,.10,'brass',24)
    for side in [-1,1]:
        for y in [-.9,-.3,.3,.9]:
            box('Gap_WornLip',(side*1.49,y,-.06),(.11,.25,.17),'stone_light',.015)

def doorframe():arch('Reusable_DoorFrame',0,0,1.8)

def floor_tile_half():
    solid('Floor_HalfTileFoundation',(0,0,-.14),(.5,.5,.20),'stone_dark',.005)
    box('Floor_HalfTileStone',(0,0,-.0375),(.493,.493,.075),'stone',.004)

def pit_edge_half():
    # Solid side is +Y; rotate by 90-degree increments around a canonical pit.
    solid('Floor_PitEdgeFace',(0,.125,-.27),(.5,.25,.54),'stone_dark',.01)
    box('Floor_PitEdgeCoping',(0,.045,-.025),(.5,.12,.07),'stone_light',.008)

def finalize_metadata(manifest):
    """Explicit colliders for open frame jambs and protective handrails."""
    for name,entry in manifest['modules'].items():
        if name in ['DoorFrame','Corridor','RoomShellNorthDoor']:
            for opening in entry['doors']:
                if opening['width']>2.1:continue
                if name=='RoomShellNorthDoor' and opening['name']!='north':continue
                x,y,z=opening['center'];w=opening['width'];side=opening['direction'] in ['east','west']
                for sign in [-1,1]:
                    center=[x,y,z+.89];center[1 if side else 0]+=sign*(w/2+.10)
                    entry['colliders'].append({'name':'Portal_Jamb_Explicit','center':center,'size':[.42,.24,1.78] if side else [.24,.42,1.78]})
        if name=='BridgeSpan':
            for y in [-.96,.96]:entry['colliders'].append({'name':'Bridge_Rail_Safety','center':[0,y,.50],'size':[4.05,.13,1.0]})
        if name=='StairPlatform':
            for x in [-1.9,1.9]:entry['colliders'].append({'name':'Platform_Rail_Safety','center':[x,1.4,2.0],'size':[.13,2.0,1.0]})
    return manifest

def render_layer(ob):
    """Keep floors and potential camera occluders independently addressable."""
    name=ob.name
    if any(s in name for s in ['Foundation','Flagstone','Floor_','EdgeInlay','Threshold','StoneDeck','StoneStep','Gap_Abutment','Gap_StoneLedge','Gap_WornLip','Bridge_Bearing','Stair_SolidTread','Stair_Nosing']):return 'Floor'
    if 'TieBeam' in name or 'CrossBeam' in name:return 'Overhead'
    if name.startswith('Side_'):
        # Box origins are meaningful; prism origins are zero with geometric vertices.
        center=ob.matrix_world@(sum((v.co for v in ob.data.vertices),Vector())/len(ob.data.vertices)) if ob.type=='MESH' else ob.location
        return 'EastWall' if center.x>0 else 'WestWall'
    if name.startswith(('South_','Entrance_CutCapital')):return 'Foreground'
    if name.startswith('Corridor_'):
        center=ob.matrix_world@(sum((v.co for v in ob.data.vertices),Vector())/len(ob.data.vertices)) if ob.type=='MESH' else ob.location
        return 'Foreground' if center.y<0 else 'NorthWall'
    if name.startswith(('North_','Window_','Wainscot_','Pilaster_')):return 'NorthWall'
    return 'Architecture'

doors=[door('south',(0,-4,0)),door('west',(-5,0,0),direction='west'),door('east',(5,0,0),direction='east')]
module('RoomShell',[10,8,3.60],doors,lambda:room_shell(False))
module('RoomShellNorthDoor',[10,8,3.60],doors+[door('north',(0,4,0),direction='north')],lambda:room_shell(True))
module('RoomShell16',[16,8,3.60],[door('south_west',(-5.25,-4,0)),door('south_middle',(.25,-4,0)),door('west',(-8,0,0),direction='west'),door('east',(8,0,0),direction='east')],lambda:room_shell(False,16,False))
MANIFEST['modules']['RoomShell16']['south_front_open']=True
MANIFEST['modules']['RoomShell16']['south_wall_assembly']='Use SouthWall2/4 + DoorFrame at the actual course doorway; no invisible wall fills the front.'
module('RoomShell16x65',[16,6.5,3.60],[door('south_west',(-5.25,-3.25,0)),door('south_middle',(.25,-3.25,0)),door('west',(-8,0,0),direction='west'),door('east',(8,0,0),direction='east')],lambda:room_shell(False,16,False,6.5))
MANIFEST['modules']['RoomShell16x65']['south_front_open']=True
MANIFEST['modules']['RoomShell16x65']['south_wall_assembly']='Canonical32x13/80m classroom; north wall Y=3.25, open south Y=-3.25. Assemble SouthWall2/4 and DoorFrame per course.'
for length in [2,4]:
    module('SouthWall'+str(length),[length,.50,.75],[],lambda length=length:wall_segment(length))
    module('FullWall'+str(length),[length,.50,3.2],[],lambda length=length:wall_segment(length,3.1))
module('Corridor',[8,3,3.20],[door('west',(-4,0,0),3,'west'),door('east',(4,0,0),3,'east'),door('north',(0,1.5,0),direction='north'),door('south',(0,-1.5,0))],corridor)
module('Crossing',[4,4,3.20],[door('west',(-2,0,0),3,'west'),door('east',(2,0,0),3,'east'),door('north',(0,2,0),3,'north'),door('south',(0,-2,0),3)],crossing)
module('Entrance',[6,4,4.2],[door('north',(0,2,0),3,'north'),door('south',(0,-2,0),3)],entrance)
module('DoorFrame',[2.3,.6,2.85],[door('opening',(0,0,0))],doorframe)
module('StairPlatform',[4,4,2.55],[door('lower',(0,-1.7,0),2),door('upper',(0,2.45,1.5),2,'north')],stair_platform)
module('BridgeSpan',[4,2,1.1],[door('west',(-2,0,0),2,'west'),door('east',(2,0,0),2,'east')],bridge_span)
module('GapBay',[5.6,3,1],[door('west',(-2.8,0,0),3,'west'),door('east',(2.8,0,0),3,'east')],gap_bay)
module('FloorTileHalf',[.5,.5,.24],[],floor_tile_half)
module('PitEdgeHalf',[.5,.25,.54],[],pit_edge_half)
MANIFEST['modules']['FloorTileHalf']['usage']='Canonical40px/80px per metre floor cell; instance only solid cells, leaving real visual voids.'
MANIFEST['modules']['PitEdgeHalf']['usage']='Optional pit border. Solid floor on local +Y side; void on -Y. Rotate in 90 degree steps.'
finalize_metadata(MANIFEST)

# Shared source keeps every constituent editable. Each semantic module root is at
# the origin, so hide other roots to edit one module in Blender without overlap.
scene=bpy.context.scene;scene.unit_settings.system='METRIC';scene.unit_settings.scale_length=1
scene['editing']='All module roots are local origin. Isolate one semantic root to inspect.'
for ob in scene.objects:
    if ob.type in ['MESH','CURVE']:ob['render_layer']=render_layer(ob)
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art/academy_modules.blend'))

# Convert evaluated geometry, then batch by MODULE AND MATERIAL. Never merge rooms
# into a global mesh: Godot instances select the root needed at a specific door.
bpy.ops.object.select_all(action='DESELECT')
for ob in bpy.context.scene.objects:
    if ob.type in ['MESH','CURVE']:ob.select_set(True)
bpy.context.view_layer.objects.active=next(ob for ob in bpy.context.scene.objects if ob.type=='MESH')
bpy.ops.object.convert(target='MESH')
groups={}
for ob in list(scene.objects):
    if ob.type=='MESH':groups.setdefault((ob.parent.name,ob.get('render_layer','Architecture'),ob.data.materials[0].name),[]).append(ob)
for (module_name,layer,material),objects in groups.items():
    bpy.ops.object.select_all(action='DESELECT')
    for ob in objects:ob.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    if len(objects)>1:bpy.ops.object.join()
    active=bpy.context.object;active.name=module_name+'_'+layer+'_'+material
    # Applying local transforms makes the imported mesh bounds easy to audit.
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)

for name,entry in MANIFEST['modules'].items():
    root=bpy.data.objects[name];objects=[o for o in root.children if o.type=='MESH']
    vertices=[o.matrix_world@v.co for o in objects for v in o.data.vertices]
    entry['bounds']={'min':[min(v[i] for v in vertices) for i in range(3)],'max':[max(v[i] for v in vertices) for i in range(3)]}
    triangles=0
    for ob in objects:ob.data.calc_loop_triangles();triangles+=len(ob.data.loop_triangles)
    entry['mesh_count']=len(objects);entry['triangles']=triangles
    entry['render_layers']=sorted(set(o.get('render_layer','Architecture') for o in objects))
MANIFEST['mesh_count']=len(groups)
MANIFEST['triangle_count']=sum(x['triangles'] for x in MANIFEST['modules'].values())
(ROOT/'art/academy_modules_manifest.json').write_text(json.dumps(MANIFEST,indent=2),encoding='utf8')
bpy.ops.export_scene.gltf(filepath=str(ROOT/'assets/models/academy_modules.glb'),export_format='GLB',export_apply=True,export_yup=True,export_extras=True)
print('ACADEMY_MODULES_EXPORTED',len(MANIFEST['modules']),'modules',len(groups),'meshes',MANIFEST['triangle_count'],'triangles')
